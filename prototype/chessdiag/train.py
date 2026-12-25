"""python -m chessdiag.train --boards 3000 --epochs 10 --out runs/v1 [--train-families a,b --test-families c]

To add books without losing what a previous model learnt from captures that are no longer available:
    python -m chessdiag.train --init ../models/squares.tflite --anchor 2e-4 --book a/book_cells.npz,b/book_cells.npz
"""
from __future__ import annotations

import argparse
import time
from pathlib import Path

import numpy as np

from .evaluate import evaluate
from .model import export_tflite, finetune, predict_keras, predict_tflite, train
from .synth import make_dataset


def _fam(s: str | None):
    return set(s.split(",")) if s else None


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--boards", type=int, default=3000)
    ap.add_argument("--val-boards", type=int, default=300)
    ap.add_argument("--epochs", type=int, default=10)
    ap.add_argument("--out", default="runs/latest")
    ap.add_argument("--train-families", help="comma list of cburnett,dejavu,freefont,unifont (default all)")
    ap.add_argument("--test-families", help="families for the held-out evaluation (default = train families)")
    ap.add_argument("--eval-boards", type=int, default=300)
    ap.add_argument("--book", help="comma list of book_cells.npz from `python -m chessdiag.book label` / `fen`")
    ap.add_argument("--book-pages", help="comma list of page names whose cells may be used (default all)")
    ap.add_argument("--book-fraction", type=float, default=0.5, help="share of training boards built from the book's cells")
    ap.add_argument("--widths", default="16,32,64", help="conv filters per stage (multiples of 4)")
    ap.add_argument("--eval-pages", help="comma list of real pages (in data dir of the first --book) to evaluate on at several zooms")
    ap.add_argument("--skip-boards", help="hold boards out of the book cells: index of --book (from 0) : board id, e.g. 0:3,0:4,1:0")
    ap.add_argument("--init", type=Path, help="start from the weights of this .tflite instead of from scratch")
    ap.add_argument("--anchor", type=float, default=0.0, help="with --init: penalty on moving away from those weights (L2-SP)")
    ap.add_argument("--lr", type=float, help="initial learning rate (default 2e-3, 5e-4 with --init)")
    a = ap.parse_args()
    out = Path(a.out)
    tf_fams = _fam(a.train_families)

    book = None
    book_files = a.book.split(",") if a.book else []
    if book_files:
        from .book import BookPool

        skip: dict[int, set[int]] = {}
        for item in (a.skip_boards or "").split(","):
            if item:
                i, b = item.split(":")
                skip.setdefault(int(i), set()).add(int(b))
        pools = [BookPool.load(f, _fam(a.book_pages), skip.get(i)) for i, f in enumerate(book_files)]
        book = (pools, a.book_fraction)
        print(f"book pools: {[len(p.cells) for p in pools]} real cells from pages {a.book_pages or 'all'}", flush=True)
    t = time.time()
    X, y = make_dataset(a.boards, seed=1, families=tf_fams, book=book)
    Xv, yv = make_dataset(a.val_boards, seed=2, families=tf_fams, book=book)
    print(f"data: {len(X)} train squares, {len(Xv)} val squares in {time.time() - t:.0f}s", flush=True)
    t = time.time()
    widths = tuple(int(v) for v in a.widths.split(","))
    if a.init:
        model = finetune(a.init, X, y, Xv, yv, a.epochs, a.anchor, a.lr or 5e-4)
    else:
        model = train(X, y, Xv, yv, a.epochs, widths, a.lr or 2e-3)
    print(f"trained in {time.time() - t:.0f}s", flush=True)

    path = export_tflite(model, out, widths, batch_norm=not a.init)
    print(f"exported {path} ({path.stat().st_size / 1024:.0f} KiB)")
    tfl = predict_tflite(path)
    k = predict_keras(model)
    sample = Xv[: 64 * 20].astype(np.float32) / 255.0
    agree = float((tfl(sample).argmax(1) == k(sample).argmax(1)).mean())
    print(f"TFLite vs Keras argmax agreement: {agree:.4f}")

    if book_files and a.eval_pages:
        from .evaluate import evaluate_pages

        d = Path(book_files[0]).parent
        print("real pages", a.eval_pages, evaluate_pages(tfl, d / "pages", d / "labels.json", _fam(a.eval_pages)), flush=True)

    test_fams = _fam(a.test_families) or tf_fams
    for name, fams in (("held-out boards", test_fams),):
        print(name, evaluate(tfl, a.eval_boards, seed=99, families=fams, verbose=True))


if __name__ == "__main__":
    main()
