#!/usr/bin/env python3
"""Makes hanami's two small fonts: fonts.py OUT_DIR writes HanamiBlossom.ttf, whose numbers are all the same cherry blossom
(the bar's workspaces), and HanamiWeek.ttf, whose 1 to 7 are a row of seven petals with that many filled (the weekday on
the lock screen). The results are in config/noctalia/art/hanami; run this only to change them (needs fonttools)."""
import math
import os
import sys

from fontTools.feaLib.builder import addOpenTypeFeaturesFromString
from fontTools.fontBuilder import FontBuilder
from fontTools.pens.cu2quPen import Cu2QuPen
from fontTools.pens.reverseContourPen import ReverseContourPen
from fontTools.pens.transformPen import TransformPen
from fontTools.pens.ttGlyphPen import TTGlyphPen

EM, ASCENT, DESCENT = 1000, 880, -220
MIDDLE = 350  # the middle of a capital letter, so marks line up with text next to them
DIGITS = "zero one two three four five six seven eight nine".split()


def petal(pen):
    """One petal with its notch up, its tip at 0,0 and 100 units high."""
    pen.moveTo((0, 0))
    pen.curveTo((-44, 32), (-44, 79), (-16, 100))
    pen.lineTo((0, 84))
    pen.lineTo((16, 100))
    pen.curveTo((44, 79), (44, 32), (0, 0))
    pen.closePath()


def glyph(draw):
    pen = TTGlyphPen(None)
    draw(Cu2QuPen(pen, 1.0, reverse_direction=False))
    return pen.glyph()


def blossom(pen):
    for i in range(5):
        a = math.radians(-72 * i)
        k, c, s = 3.9, math.cos(a), math.sin(a)
        petal(TransformPen(pen, (k * c, k * s, -k * s, k * c, 500 - s * 62, MIDDLE + c * 62)))


def week(filled):
    def draw(pen):
        for i in range(7):
            x, k = 250 + i * 500, 4.4
            petal(TransformPen(pen, (k, 0, 0, k, x, MIDDLE - 220)))
            if i >= filled:  # the days to come are only an outline
                petal(ReverseContourPen(TransformPen(pen, (k * .78, 0, 0, k * .78, x, MIDDLE - 220 + 58))))
    return draw


def font(path, family, glyphs, width, features=""):
    """GLYPHS: name -> drawing function. A space and a blank .notdef come with every font."""
    fb = FontBuilder(EM, isTTF=True)
    fb.setupGlyphOrder([".notdef", "space", *glyphs])
    fb.setupCharacterMap({32: "space"} | {48 + DIGITS.index(n): n for n in glyphs if n in DIGITS})
    fb.setupGlyf({".notdef": TTGlyphPen(None).glyph(), "space": TTGlyphPen(None).glyph()} | {n: glyph(d) for n, d in glyphs.items()})
    table = fb.font["glyf"]
    fb.setupHorizontalMetrics({n: (300 if n in (".notdef", "space") else width, getattr(table[n], "xMin", 0)) for n in fb.font.getGlyphOrder()})
    fb.setupHorizontalHeader(ascent=ASCENT, descent=DESCENT)
    fb.setupNameTable({"familyName": family, "styleName": "Regular", "psName": family.replace(" ", "") + "-Regular",
                       "copyright": "Made for fedora-noctalia-setup, MIT", "licenseDescription": "MIT"})
    fb.setupOS2(sTypoAscender=ASCENT, sTypoDescender=DESCENT, usWinAscent=ASCENT, usWinDescent=-DESCENT, sCapHeight=700, sxHeight=500)
    fb.setupPost()
    if features:
        addOpenTypeFeaturesFromString(fb.font, features)
    fb.font["head"].created = fb.font["head"].modified = 3849984000  # 2026-01-01, so the same script makes the same file
    fb.font.recalcTimestamp = False
    fb.save(path)


def main(out):
    os.makedirs(out, exist_ok=True)
    marks = {n: blossom for n in DIGITS} | {"tens": blossom}
    font(os.path.join(out, "HanamiBlossom.ttf"), "Hanami Blossom", marks, EM,
         "feature liga { " + " ".join(f"sub {a} {b} by tens;" for a in DIGITS for b in DIGITS) + " } liga;")
    font(os.path.join(out, "HanamiWeek.ttf"), "Hanami Week", {DIGITS[i]: week(i) for i in range(1, 8)}, 3500)


if __name__ == "__main__":
    if len(sys.argv) != 2:
        sys.exit("usage: fonts.py OUT_DIR")
    main(sys.argv[1])
