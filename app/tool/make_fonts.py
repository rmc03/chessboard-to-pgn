#!/usr/bin/env python3
"""Build the bundled UI fonts: static, subset instances of Literata, Schibsted Grotesk, Sofia Sans Condensed
and JetBrains Mono.

Usage (from app/):  python tool/make_fonts.py        (needs: pip install fonttools)

Downloads the variable fonts and their OFL.txt from the Google Fonts repository (all four OFL 1.1, no
Reserved Font Name declared), instantiates the weights the app uses with fontTools.varLib.instancer, subsets
them to Latin and a few symbols (keeping kern, tnum, lnum, liga and calt) and checks that the sample strings
are covered.
"""
import io
import sys
import urllib.request
from pathlib import Path

from fontTools import subset
from fontTools.ttLib import TTFont
from fontTools.varLib import instancer

RAW = "https://raw.githubusercontent.com/google/fonts/main/ofl"
OUT = Path(__file__).resolve().parent.parent / "assets" / "fonts"

# family directory -> (variable file, licence file name, {output name: axis values})
FAMILIES = {
    "literata": (
        "Literata%5Bopsz%2Cwght%5D.ttf",
        "OFL-Literata.txt",
        {f"Literata-{s}": {"opsz": 24, "wght": w} for s, w in (("SemiBold", 600), ("Bold", 700))},
    ),
    "schibstedgrotesk": (
        "SchibstedGrotesk%5Bwght%5D.ttf",
        "OFL-SchibstedGrotesk.txt",
        {
            f"SchibstedGrotesk-{s}": {"wght": w}
            for s, w in (("Regular", 400), ("Medium", 500), ("SemiBold", 600), ("Bold", 700))
        },
    ),
    "sofiasanscondensed": (
        "SofiaSansCondensed%5Bwght%5D.ttf",
        "OFL-SofiaSansCondensed.txt",
        {f"SofiaSansCondensed-{s}": {"wght": w} for s, w in (("SemiBold", 600), ("Bold", 700))},
    ),
    "jetbrainsmono": (
        "JetBrainsMono%5Bwght%5D.ttf",
        "OFL-JetBrainsMono.txt",
        {f"JetBrainsMono-{s}": {"wght": w} for s, w in (("Regular", 400), ("Medium", 500))},
    ),
}

# Latin and Latin Extended-A (names of players and places in a book's text), general punctuation, the arrows,
# the squares and circles that stand for the two sides and the check marks.
UNICODES = (
    "U+0000-00FF,U+0100-017F,U+02BB-02BC,U+02C6,U+02DA,U+02DC,U+2000-206F,U+2074,U+20AC,U+2122,"
    "U+2190-2193,U+2212,U+2215,U+25A0-25A1,U+25CB,U+25CF,U+2713-2714,U+FEFF,U+FFFD"
)
FEATURES = ["kern", "liga", "calt", "ccmp", "locl", "mark", "mkmk", "tnum", "lnum", "case", "frac", "numr", "dnom"]
SAMPLES = ["Diagrama 12 · Mueven blancas ñ á ü ¿? ½ 0123456789", "Šahovski Łukasz Čiburdanidze",
           "rnbqkbnr/pppppppp/8/8/4P3 w KQkq - 0 1"]


def fetch(url):
    with urllib.request.urlopen(url, timeout=60) as r:
        return r.read()


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for directory, (variable, licence, instances) in FAMILIES.items():
        source = fetch(f"{RAW}/{directory}/{variable}")
        (OUT / licence).write_bytes(fetch(f"{RAW}/{directory}/OFL.txt"))
        for name, axes in instances.items():
            font = instancer.instantiateVariableFont(TTFont(io.BytesIO(source)), axes, updateFontNames=False)
            options = subset.Options()
            options.layout_features = FEATURES
            options.name_IDs = ["*"]
            options.name_legacy = True
            options.name_languages = ["*"]
            options.notdef_outline = True
            options.hinting = False
            subsetter = subset.Subsetter(options)
            subsetter.populate(unicodes=subset.parse_unicodes(UNICODES))
            subsetter.subset(font)
            font["OS/2"].usWeightClass = axes["wght"]
            cmap = font.getBestCmap()
            missing = {c for s in SAMPLES for c in s if ord(c) not in cmap}
            assert not missing, f"{name}: missing glyphs {missing}"
            path = OUT / f"{name}.ttf"
            font.save(path)
            print(f"{path.name}: {path.stat().st_size} bytes")


if __name__ == "__main__":
    sys.exit(main())
