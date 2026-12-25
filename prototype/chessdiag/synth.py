"""Synthetic training data: random positions rendered as digital diagrams in many styles.

Why synthetic: labelled *digital diagrams* barely exist as a public dataset, but they are
cheap to render. Robustness to unseen piece designs comes from variety (several font
families + an SVG set), stroke/size/slant jitter, hatched/stippled/flat/coloured squares,
page margins with coordinates and captions, down-scaling blur, noise and JPEG artefacts.

Piece "families" (cburnett / svg / book / dejavu / freefont / unifont) exist so experiments can
hold a whole family out and measure how the model copes with a design it never saw.

Optional sources, skipped when missing:
* "svg": the piece sets bundled with the app (app/assets/pieces) plus any folders of CHESSDIAG_PIECES
  (a directory with one sub-folder per set, files wK.svg or wk.svg; e.g. the pychess package);
* "book": the chess diagram fonts of TeX Live (skaknew: SkakNew-Diagram and AlphaDia, package
  texlive-games), which draw squares and hatching like printed books; CHESSDIAG_FONTS overrides
  the directory.
"""
from __future__ import annotations

import io
import os
import random
from concurrent.futures import ProcessPoolExecutor
from dataclasses import dataclass
from pathlib import Path

import chess
import chess.svg
import cv2
import numpy as np
import pymupdf
from PIL import Image, ImageDraw, ImageFont

from . import CLASSES
from .squares import SQUARE, cut_squares

SPRITE = 192  # canvas (px) of the pre-rendered piece sprites
SS = 3  # supersampling used while drawing a board

_DEJAVU = "/usr/share/fonts/truetype/dejavu/"
_FREE = "/usr/share/fonts/truetype/freefont/"
FONTS = {  # name -> (family, path). Missing fonts are skipped.
    "dejavu_sans": ("dejavu", _DEJAVU + "DejaVuSans.ttf"),
    "dejavu_bold": ("dejavu", _DEJAVU + "DejaVuSans-Bold.ttf"),
    "dejavu_mono": ("dejavu", _DEJAVU + "DejaVuSansMono.ttf"),
    "free_serif": ("freefont", _FREE + "FreeSerif.ttf"),
    "free_serif_bold": ("freefont", _FREE + "FreeSerifBold.ttf"),
    "free_mono": ("freefont", _FREE + "FreeMono.ttf"),
    "unifont": ("unifont", "/usr/share/fonts/opentype/unifont/unifont.otf"),
}
_WHITE_CP = {"K": 0x2654, "Q": 0x2655, "R": 0x2656, "B": 0x2657, "N": 0x2658, "P": 0x2659}
_SYMS = "PNBRQKpnbrqk"
_TEXT_FONT = _DEJAVU + "DejaVuSans.ttf"

_APP_PIECES = Path(__file__).resolve().parents[2] / "app" / "assets" / "pieces"
# Sets taken from CHESSDIAG_PIECES (print-like designs; exotic ones and sets that do not render right are left out).
EXTRA_SETS = ("alpha", "leipzig", "maestro", "regular", "chess7", "companion", "cardinal", "california",
              "magnetic", "maya", "kosal", "icpieces", "kilfiger", "freestaunton", "tatiana", "staunty", "gioco")
_BOOK_FONTS = "/usr/share/texlive/texmf-dist/fonts/opentype/public/skaknew"
# glyphs of the diagram fonts: (light square, dark square) for each piece, "." = empty
_BOOK_GLYPHS = {".": "0Z", "K": "KJ", "Q": "QL", "R": "RS", "B": "BA", "N": "NM", "P": "PO",
                "k": "kj", "q": "ql", "r": "rs", "b": "ba", "n": "nm", "p": "po"}
# how often each family is drawn when it is available (printed books are the main use of the app)
FAMILY_WEIGHTS = {"cburnett": 1.0, "svg": 4.0, "book": 2.0, "dejavu": 1.0, "freefont": 1.0, "unifont": 0.7}


@dataclass
class SpriteSet:
    name: str
    family: str
    sprites: dict[str, np.ndarray]  # symbol -> RGBA uint8 (SPRITE, SPRITE, 4)
    tiles: dict[tuple[str, int], np.ndarray] | None = None  # diagram fonts: (symbol, square parity) -> gray square


def _svg_sprite(sym: str) -> np.ndarray:
    svg = chess.svg.piece(chess.Piece.from_symbol(sym), size=SPRITE)
    page = pymupdf.open(stream=svg.encode(), filetype="svg")[0]
    zoom = SPRITE / page.rect.width
    pix = page.get_pixmap(matrix=pymupdf.Matrix(zoom, zoom), alpha=True)
    arr = np.frombuffer(pix.samples, np.uint8).reshape(pix.height, pix.width, pix.n)
    out = np.zeros((SPRITE, SPRITE, 4), np.uint8)
    out[: arr.shape[0], : arr.shape[1]] = arr[:SPRITE, :SPRITE]
    return out


def _svg_file_sprite(path: Path) -> np.ndarray:
    """A piece SVG on the common canvas. cairosvg: PyMuPDF paints several of these sets with the wrong colours."""
    import cairosvg

    size = int(SPRITE * 0.96)
    png = cairosvg.svg2png(url=str(path), output_width=size, output_height=size)
    arr = np.array(Image.open(io.BytesIO(png)).convert("RGBA"))
    out = np.zeros((SPRITE, SPRITE, 4), np.uint8)
    off = (SPRITE - size) // 2
    out[SPRITE - size:, off:off + size] = arr  # feet on the bottom edge, as the other sprites
    return out


def _svg_sets() -> list[SpriteSet]:
    try:
        import cairosvg  # noqa: F401
    except (ImportError, OSError):  # OSError: the cairo library itself is missing
        return []
    folders = [f for f in sorted(_APP_PIECES.glob("*")) if f.is_dir() and f.name != "cburnett"]
    extra = os.environ.get("CHESSDIAG_PIECES")
    if extra:
        folders += [Path(extra) / n for n in EXTRA_SETS if (Path(extra) / n).is_dir()]
    sets = []
    for folder in folders:
        sprites = {}
        for sym in _SYMS:
            color, piece = "w" if sym.isupper() else "b", sym.upper()
            path = next((p for p in (folder / f"{color}{piece}.svg", folder / f"{color}{piece.lower()}.svg")
                         if p.exists()), None)
            if path:
                sprites[sym] = _svg_file_sprite(path)
        if len(sprites) == len(_SYMS):
            sets.append(SpriteSet(folder.name, "svg", sprites))
    return sets


def _book_sets(cell: int = 96) -> list[SpriteSet]:
    """Whole squares typeset with a diagram font: the hatching, and the white halo it leaves around a piece
    on a dark square, are the font's own."""
    folder = Path(os.environ.get("CHESSDIAG_FONTS", _BOOK_FONTS))
    sets = []
    for name, file in (("skaknew", "SkakNew-Diagram.otf"), ("alphadia", "AlphaDia.otf")):
        if not (folder / file).exists():
            continue
        font = ImageFont.truetype(str(folder / file), cell)
        left, top, right, bottom = font.getbbox("z", anchor="ls")  # "z" fills the whole square
        tiles = {}
        for sym, pair in _BOOK_GLYPHS.items():
            for parity, ch in enumerate(pair):
                img = Image.new("L", (right - left, bottom - top), 255)
                ImageDraw.Draw(img).text((-left, -top), ch, font=font, fill=0, anchor="ls")
                tiles[sym, parity] = np.array(img.resize((cell, cell), Image.LANCZOS))
        sets.append(SpriteSet(name, "book", {}, tiles))
    return sets


def _font_sprites(path: str, mode: str) -> dict[str, np.ndarray]:
    """mode: outline = classic Unicode look, stroke = solid silhouettes (white ones with a
    black stroke), engraved = solid silhouettes with the inner detail lines drawn on top."""
    probe = ImageFont.truetype(path, 400)
    extents = [probe.getbbox(chr(_WHITE_CP[s] + 6), anchor="ls") for s in "PNBRQK"]
    biggest = max(max(b[3] - b[1], b[2] - b[0]) for b in extents)
    font = ImageFont.truetype(path, max(8, int(400 * 0.9 * SPRITE / biggest)))
    sprites = {}
    for sym in _SYMS:
        white = sym.isupper()
        solid, line = chr(_WHITE_CP[sym.upper()] + 6), chr(_WHITE_CP[sym.upper()])
        left, _, right, bottom = font.getbbox(solid, anchor="ls")
        origin = (SPRITE / 2 - (left + right) / 2, 0.97 * SPRITE - bottom)
        img = Image.new("RGBA", (SPRITE, SPRITE), (0, 0, 0, 0))
        d = ImageDraw.Draw(img)
        W, B = (255, 255, 255, 255), (0, 0, 0, 255)
        stroke = max(2, SPRITE // 40)
        if mode == "outline":
            if white:
                d.text(origin, solid, font=font, fill=W, anchor="ls")
                d.text(origin, line, font=font, fill=B, anchor="ls")
            else:
                d.text(origin, solid, font=font, fill=B, anchor="ls")
        elif mode == "stroke":
            if white:
                d.text(origin, solid, font=font, fill=W, anchor="ls", stroke_width=stroke, stroke_fill=B)
            else:
                d.text(origin, solid, font=font, fill=B, anchor="ls")
        else:  # engraved
            d.text(origin, solid, font=font, fill=W if white else B, anchor="ls", stroke_width=1, stroke_fill=B)
            d.text(origin, line, font=font, fill=B if white else W, anchor="ls")
        sprites[sym] = np.array(img)
    return sprites


def build_sprite_sets() -> list[SpriteSet]:
    sets = [SpriteSet("cburnett", "cburnett", {s: _svg_sprite(s) for s in _SYMS})]
    for name, (family, path) in FONTS.items():
        if Path(path).exists():
            for mode in ("outline", "stroke", "engraved"):
                sets.append(SpriteSet(f"{name}:{mode}", family, _font_sprites(path, mode)))
    return sets + _svg_sets() + _book_sets()


# ----------------------------------------------------------------------------- positions
def random_grid(rng: random.Random) -> list[int]:
    """Random plausible-looking position (not necessarily reachable): 64 class ids."""
    grid = [0] * 64
    squares = list(range(64))
    rng.shuffle(squares)
    grid[squares.pop()] = CLASSES.index("K")
    grid[squares.pop()] = CLASSES.index("k")
    n = int(min(30, max(0, rng.triangular(2, 30, 14))))
    kinds = ["P"] * 8 + ["N"] * 2 + ["B"] * 2 + ["R"] * 2 + ["Q"] * 1
    count = {"white": 1, "black": 1}  # kings already placed; legal limits: 16 pieces, 8 pawns
    pawns = {"white": 0, "black": 0}
    for sq in squares[:n]:
        side = "white" if rng.random() < 0.5 else "black"
        if count[side] >= 16:
            side = "black" if side == "white" else "white"
        sym = rng.choice(kinds)
        if sym == "P" and (pawns[side] >= 8 or sq < 8 or sq >= 56):
            sym = rng.choice("NBRQ")
        pawns[side] += sym == "P"
        count[side] += 1
        grid[sq] = CLASSES.index(sym if side == "white" else sym.lower())
    return grid


# ----------------------------------------------------------------------------- drawing
def _pattern_tile(c: int, rng: random.Random, base: float, ink: float, kind: str) -> np.ndarray:
    """c x c float tile of one square's background (gray level 0..255)."""
    yy, xx = np.mgrid[0:c, 0:c].astype(np.float32)
    p = SS * rng.uniform(1.6, 4.0)
    thick = rng.uniform(0.25, 0.55)
    if kind == "flat":
        mask = np.zeros((c, c), np.float32)
    elif kind == "dots":
        mask = ((np.sin(2 * np.pi * xx / p) * np.sin(2 * np.pi * yy / p)) > 0.2).astype(np.float32)
    elif kind == "hatch":
        mask = (((xx + (yy if rng.random() < 0.8 else -yy)) % p) < thick * p).astype(np.float32)
    elif kind == "cross":
        mask = ((xx % p < thick * p) | (yy % p < thick * p)).astype(np.float32)
    elif kind == "mesh":  # one-pixel checker at final resolution, like old print screens
        mask = (((xx // SS) + (yy // SS)) % 2).astype(np.float32)
    else:  # speckle
        mask = (np.random.default_rng(rng.getrandbits(32)).random((c, c)) < rng.uniform(0.2, 0.5)).astype(np.float32)
    return base * (1 - mask) + ink * mask


def _prep_sprite(sprite: np.ndarray, c: int, rng: random.Random, bold: int, ax: float, slant: float) -> np.ndarray:
    size = max(4, int(c * rng.uniform(0.86, 1.0)))
    w, h = max(4, int(size * ax)), size
    sp = cv2.resize(sprite, (w, h), interpolation=cv2.INTER_AREA).astype(np.float32)
    if bold > 0:
        k = np.ones((bold, bold), np.uint8)
        sp[..., :3] = cv2.erode(sp[..., :3], k)  # darker ink grows
        sp[..., 3] = cv2.dilate(sp[..., 3], k)
    if abs(slant) > 1e-3:
        m = np.array([[1, slant, -slant * h / 2], [0, 1, 0]], np.float32)
        sp = cv2.warpAffine(sp, m, (w, h), flags=cv2.INTER_LINEAR)
    return sp


def _drawn_board(grid, sset: SpriteSet, c: int, rng: random.Random) -> np.ndarray:
    """(8c, 8c, 3) float board: patterned or coloured squares with sprite pieces on top."""
    # colours / square patterns
    if rng.random() < 0.55:  # black & white print
        paper = rng.uniform(240, 255)
        light_base, dark_base = paper, rng.uniform(150, 235)
        pat = rng.choice(["flat", "dots", "hatch", "cross", "mesh", "speckle"])
        dark_ink = rng.uniform(40, 130) if pat != "flat" else dark_base
        light_pat = rng.choice(["flat"] * 6 + ["dots"])
        tiles = (
            _pattern_tile(c, rng, light_base, 190, light_pat),
            _pattern_tile(c, rng, light_base if pat != "flat" else dark_base, dark_ink, pat),
        )
        tile_rgb = [np.repeat(t[..., None], 3, 2) for t in tiles]
    else:
        palettes = [((240, 217, 181), (181, 136, 99)), ((238, 238, 210), (118, 150, 86)),
                    ((222, 227, 230), (140, 162, 173)), ((234, 233, 210), (75, 115, 153)),
                    ((255, 255, 255), (170, 170, 170))]
        li, da = rng.choice(palettes) if rng.random() < 0.8 else (
            tuple(rng.randrange(150, 256) for _ in range(3)), tuple(rng.randrange(40, 200) for _ in range(3)))
        tile_rgb = [np.ones((c, c, 3), np.float32) * np.array(li, np.float32),
                    np.ones((c, c, 3), np.float32) * np.array(da, np.float32)]

    side = 8 * c
    board = np.zeros((side, side, 3), np.float32)
    for r in range(8):
        for f in range(8):
            t = tile_rgb[(r + f) % 2]  # (r + f) even = light square (a8 is light)
            board[r * c:(r + 1) * c, f * c:(f + 1) * c] = np.roll(t, (rng.randrange(c), rng.randrange(c)), (0, 1))

    # pieces
    bold = rng.choice([0, 0, 1, 2]) * max(1, SS // 2)
    ax, slant = rng.uniform(0.9, 1.1), rng.uniform(-0.05, 0.05)
    prepared = {s: _prep_sprite(sset.sprites[s], c, rng, bold, ax, slant) for s in _SYMS}
    ink_tone = rng.uniform(0.0, 0.35) if rng.random() < 0.3 else 0.0  # greyer print
    for i, k in enumerate(grid):
        if k == 0:
            continue
        sp = prepared[CLASSES[k]]
        h, w = sp.shape[:2]
        r, f = divmod(i, 8)
        x = f * c + (c - w) // 2 + int(rng.uniform(-0.03, 0.03) * c)
        y = r * c + c - h - int(rng.uniform(0, 0.06) * c)
        x, y = min(max(x, 0), side - w), min(max(y, 0), side - h)
        a = sp[..., 3:4] / 255.0
        rgb = sp[..., :3] * (1 - ink_tone) + 255 * ink_tone * (sp[..., :3] < 128)
        board[y:y + h, x:x + w] = board[y:y + h, x:x + w] * (1 - a) + rgb * a
    return board


def _book_board(grid, sset: SpriteSet, c: int, rng: random.Random) -> np.ndarray:
    """(8c, 8c, 3) float board assembled from the squares of a diagram font (black ink, maybe greyed)."""
    size = next(iter(sset.tiles.values())).shape[0]
    board = np.empty((8 * size, 8 * size), np.uint8)
    for i, k in enumerate(grid):
        r, f = divmod(i, 8)
        board[r * size:(r + 1) * size, f * size:(f + 1) * size] = sset.tiles[CLASSES[k] or ".", (r + f) % 2]
    out = cv2.resize(board, (8 * c, 8 * c), interpolation=cv2.INTER_AREA).astype(np.float32)
    weight = rng.choice([0, 0, 1, 2])  # heavier or lighter print
    if weight == 1:
        out = cv2.erode(out, np.ones((2, 2), np.uint8))
    elif weight == 2:
        out = cv2.dilate(out, np.ones((2, 2), np.uint8))
    tone = rng.uniform(0.0, 0.35) if rng.random() < 0.3 else 0.0  # greyer print
    paper = rng.uniform(238, 255)
    out = (out + (255 - out) * tone) * (paper / 255.0)
    return np.repeat(out[..., None], 3, 2)


def render_board(grid, sets: list[SpriteSet], rng: random.Random, set_idx: int | None = None):
    """Draw one diagram. Returns (RGB uint8 image, ground-truth board box, SpriteSet used)."""
    if set_idx is None:  # family first, then a set inside it, so no family dominates by count
        families = sorted({s.family for s in sets})
        family = rng.choices(families, [FAMILY_WEIGHTS.get(f, 1.0) for f in families])[0]
        sset = rng.choice([s for s in sets if s.family == family])
    else:
        sset = sets[set_idx]
    cell = int(np.exp(rng.uniform(np.log(11), np.log(64))))
    c = cell * SS

    board = _book_board(grid, sset, c, rng) if sset.tiles else _drawn_board(grid, sset, c, rng)
    side = 8 * c

    # frame
    frame = max(1, int(round(cell * rng.uniform(0, 0.07)))) * SS if rng.random() < 0.8 else 0
    ml, mr, mt, mb = [int(rng.uniform(0.15, 1.0) * c) if rng.random() < 0.8 else 0 for _ in range(4)]
    tight = rng.random() < 0.12
    if tight:
        ml = mr = mt = mb = 0
    page_bg = np.array([rng.uniform(244, 255)] * 3, np.float32) if rng.random() < 0.88 else np.array(
        [rng.uniform(20, 70)] * 3 if rng.random() < 0.5 else [rng.randrange(120, 250) for _ in range(3)], np.float32)
    H, W = side + mt + mb + 2 * frame, side + ml + mr + 2 * frame
    page = np.ones((H, W, 3), np.float32) * page_bg
    if frame:
        page[mt:H - mb, ml:W - mr] = rng.uniform(0, 60)
    page[mt + frame:mt + frame + side, ml + frame:ml + frame + side] = board
    bx0, by0 = ml + frame, mt + frame

    # coordinates and captions in the margins (never over the board)
    pil = Image.fromarray(np.clip(page, 0, 255).astype(np.uint8))
    d = ImageDraw.Draw(pil)
    txt_col = (0, 0, 0) if page_bg.mean() > 128 else (230, 230, 230)
    font = ImageFont.truetype(_TEXT_FONT, max(6, int(c * rng.uniform(0.28, 0.45))))
    if mb > c * 0.4 and rng.random() < 0.6:
        for f in range(8):
            d.text((bx0 + f * c + c // 2, by0 + side + frame + mb // 2), "abcdefgh"[f], font=font, fill=txt_col, anchor="mm")
    if ml > c * 0.4 and rng.random() < 0.6:
        for r in range(8):
            d.text((ml // 2, by0 + r * c + c // 2), str(8 - r), font=font, fill=txt_col, anchor="mm")
    if mt > c * 0.4 and rng.random() < 0.3:
        d.text((bx0, mt // 2), f"{rng.randrange(1, 400)}", font=font, fill=txt_col, anchor="lm")
    page = np.array(pil).astype(np.float32)

    # down-scale (with slight non-uniform stretch), blur, noise, JPEG, tone
    sx, sy = rng.uniform(0.92, 1.08), rng.uniform(0.92, 1.08)
    fw, fh = max(16, round(W / SS * sx)), max(16, round(H / SS * sy))
    img = cv2.resize(page, (fw, fh), interpolation=cv2.INTER_AREA)
    if rng.random() < 0.7:
        img = cv2.GaussianBlur(img, (0, 0), rng.uniform(0.3, 0.9))
    img += np.random.default_rng(rng.getrandbits(32)).normal(0, rng.uniform(0, 4), img.shape)
    img = (img - 128) * rng.uniform(0.75, 1.1) + 128 + rng.uniform(-18, 18)
    img = np.clip(img, 0, 255).astype(np.uint8)
    if rng.random() < 0.7:
        ok, buf = cv2.imencode(".jpg", img[..., ::-1], [cv2.IMWRITE_JPEG_QUALITY, rng.randrange(35, 96)])
        img = cv2.imdecode(buf, cv2.IMREAD_COLOR)[..., ::-1]
    kx, ky = fw / W, fh / H
    box = (bx0 * kx, by0 * ky, (bx0 + side) * kx, (by0 + side) * ky)
    return np.ascontiguousarray(img), box, sset


def jitter_box(box, rng: random.Random, amount: float = 0.10):
    x0, y0, x1, y1 = box
    cw, ch = (x1 - x0) / 8, (y1 - y0) / 8
    j = lambda: rng.uniform(-amount, amount)
    return (x0 + j() * cw, y0 + j() * ch, x1 + j() * cw, y1 + j() * ch)


# ----------------------------------------------------------------------------- datasets
def _worker(args):
    seed, n_boards, allow_families, book = args  # book: ([BookPool, ...], fraction of boards) or None
    rng = random.Random(seed)
    sets = [s for s in build_sprite_sets() if allow_families is None or s.family in allow_families]
    xs, ys = [], []
    for _ in range(n_boards):
        grid = random_grid(rng)
        if book and rng.random() < book[1]:
            from .book import render_book_board

            img, box = render_book_board(grid, rng.choice(book[0]), rng)
        else:
            img, box, _ = render_board(grid, sets, rng)
        cells = cut_squares(img, jitter_box(box, rng), SQUARE)
        xs.append((cells * 255).round().astype(np.uint8))
        ys.append(np.asarray(grid, np.int8))
    return np.concatenate(xs), np.concatenate(ys)


def make_dataset(n_boards: int, seed: int, families: set[str] | None = None, workers: int = 4, book=None):
    """(X uint8 (n*64, 32, 32), y int8 (n*64,)) rendered from `families` (None = all).

    book = ([BookPool, ...], fraction): that fraction of the boards is assembled from real cells of one book.
    """
    chunks = max(workers * 4, 1)
    per = max(1, n_boards // chunks)
    jobs = [(seed * 100003 + i, per, families, book) for i in range(chunks)]
    with ProcessPoolExecutor(workers) as ex:
        parts = list(ex.map(_worker, jobs))
    return np.concatenate([p[0] for p in parts]), np.concatenate([p[1] for p in parts])
