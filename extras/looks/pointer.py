#!/usr/bin/env python3
"""Draws the looks' pointers. pointer.py NAME ICONS_DIR makes ICONS_DIR/NAME, an XCursor theme with every name a desktop asks
for; NAME is one of THEMES. lib/looks.sh runs it for looks with "# cursor = NAME".
The shapes are drawn here on a 64x64 field, so they stay sharp at every size."""
import math
import os
import shutil
import struct
import sys

import cairo

# name: (color (two: from top to bottom), outline, the busy ring's track, the busy sign (and its color), comment)
THEMES = {
    "Hotaru-pointer": ("#f7d775", "#1e1d1b", "#57534a", "ring", "Firefly yellow with an anthracite outline"),
    "Hanami-pointer": ("#e0568a", "#ffffff", "#fbd9e4", "blossom", "Cherry pink with a white outline"),
    "Mocha-pointer": ("#cba6f7", "#1e1e2e", "#45475a", "ring", "Catppuccin mauve with a dark outline"),
    "GoldenHour-pointer": ("#1d1715", "#ffffff", "#6b5a52", "ring #8fbcf0", "Black with a white outline"),
    "Graphite-pointer": ("#000000", "#ffffff", "#48484a", "ring #0a84ff", "Black with a white outline, the busy ring in blue"),
    "Glass-pointer": ("#d5faf8 #3dbdbd", "#ffffff", "#5fa9ad", "ring #ffffff", "Teal glass with a white outline"),
    "Hearth-pointer": ("#fbf1c7", "#1d2021", "#fe8019", "hourglass", "Cream pixels with a dark outline"),
}
HALO = {"Glass-pointer": "#08282e"}  # a thin dark edge around a light pointer, or white pages swallow it
PIXELS = {"Hearth-pointer": 24}  # drawn on so few pixels a side and enlarged without smoothing
FILL, EDGE, TRACK, BUSY, COMMENT = THEMES["Hotaru-pointer"]
GRID = 0
SIZES = (24, 32, 48, 64, 96)
PIXEL_SIZES = (24, 48, 72, 96)
FRAMES, FRAME_MS = 24, 40
FIELD = 64
ARROW = ((6, 4), (6, 46), (16.5, 36.5), (23.5, 52), (31.5, 48.4), (24.5, 33.2), (39, 32))

# shape: (hot spot, names it answers to besides its own). The names are the freedesktop ones, X11's old ones and the
# checksums toolkits still ask for.
SHAPES = {
    "default": ((6, 4), "arrow left-arrow left_ptr top_left_arrow"),
    "context-menu": ((6, 4), ""),
    "help": ((6, 4), "5c6cd98b3f3ebcb1f9c7f1c204630408 d9ce0ab605698f320427677b458ad60b left_ptr_help question_arrow whats_this"),
    "progress": ((6, 4), "00000000000000020006000e7e9ffc3f 08e8e1c95fe2fc01f976f1e063a24ccd 3ecb610c1bf2410f44200f48c40d3599 half-busy left_ptr_watch"),
    "alias": ((6, 4), "0876e1c15ff2fc01f906f1c363074c0f 3085a0e285430894940527032f8b26df 640fb0e74195791501fd1ed57b41487f a2a266d0498c3104214a47bd64ab0fc8 dnd-link link"),
    "copy": ((6, 4), "08ffe1cb5fe6fc01f906f1c063814ccf 1081e37283d90000800003c07f3ef6bf 6407b0e94181790501fd1e167b474872 dnd-copy"),
    "wait": ((32, 32), "watch"),
    "pointer": ((25, 7), "9141b49c8149039304290b508d208c40 9d800788f1b08800ae810202380a0822 e29285e634086352946a0e7090d73106 hand hand1 hand2 pointing_hand"),
    "grab": ((32, 30), "openhand"),
    "grabbing": ((32, 30), "closedhand dnd-none fcf21c00b30f7e3f83fe0dfd12e71cff"),
    "text": ((32, 32), "ibeam xterm"),
    "vertical-text": ((32, 32), "048008013003cff3c00c801001200000"),
    "crosshair": ((32, 32), "cross tcross"),
    "cell": ((32, 32), "plus"),
    "move": ((32, 32), "4498f0e0c1937ffe01fd06f973665830 9081237383d90e509aa00f00170e968f all-scroll dnd-move fleur size_all"),
    "not-allowed": ((32, 32), "03b6e0fcb3499374a867c041f52298f0 circle crossed_circle dnd-no-drop forbidden no-drop"),
    "ew-resize": ((32, 32), "028006030e0e7ebffc7f7070c0600140 14fef782d02440884392942c11205230 col-resize e-resize h_double_arrow left_side right_side sb_h_double_arrow size_hor split_h w-resize"),
    "ns-resize": ((32, 32), "00008160000006810000408080010102 2870a09082c103050810ffdffffe0204 bottom_side double_arrow n-resize row-resize s-resize sb_v_double_arrow size_ver split_v top_side v_double_arrow"),
    "nwse-resize": ((32, 32), "bd_double_arrow bottom_right_corner c7088f0f3e6c8088236ef8e1e3e70000 nw-resize se-resize size_fdiag top_left_corner"),
    "nesw-resize": ((32, 32), "bottom_left_corner fcf1c3c7cd4491d801f1e1c78f100000 fd_double_arrow ne-resize size_bdiag sw-resize top_right_corner"),
    "up-arrow": ((32, 8), "center_ptr sb_up_arrow"),
    "zoom-in": ((27, 27), ""),
    "zoom-out": ((27, 27), ""),
    "pencil": ((9, 55), "draft"),
    "color-picker": ((9, 55), ""),
}


def rgb(h):
    return [int(h[i:i + 2], 16) / 255 for i in (1, 3, 5)]


def color(c, h):
    top, _, bottom = h.partition(" ")
    if not bottom:
        c.set_source_rgb(*rgb(top))
        return
    fade = cairo.LinearGradient(0, 6, 0, 56)
    fade.add_color_stop_rgb(0, *rgb(top))
    fade.add_color_stop_rgb(1, *rgb(bottom))
    c.set_source(fade)


def poly(c, points, close=True):
    c.new_path()
    for p in points:
        c.line_to(*p)
    if close:
        c.close_path()


def filled(c, width=3.2):
    """The current path in the pointer's color, the outline around it."""
    color(c, EDGE)
    c.set_line_width(width * 2)
    c.stroke_preserve()
    color(c, FILL)
    c.fill()


def lines(c, width=3.4, edge=2.6):
    """The current path as a line in the pointer's color with an outline."""
    color(c, EDGE)
    c.set_line_width(width + edge * 2)
    c.stroke_preserve()
    color(c, FILL)
    c.set_line_width(width)
    c.stroke()


def arrow(c):
    poly(c, ARROW)
    filled(c)


def ring(c, x, y, r, width, turn):
    c.new_path()
    c.arc(x, y, r, 0, 2 * math.pi)
    color(c, EDGE)
    c.set_line_width(width + 4)
    c.stroke_preserve()
    color(c, TRACK)
    c.set_line_width(width)
    c.stroke()
    start = turn * 2 * math.pi - math.pi / 2
    c.arc(x, y, r, start, start + math.pi / 2)
    color(c, BUSY.partition(" ")[2] or FILL)
    c.stroke()


def blossom(c, x, y, r, turn):
    """A cherry blossom of five petals; the darkest one travels around it."""
    c.save()
    c.translate(x, y)
    c.scale(r / 21, r / 21)
    for edge in (True, False):
        for i in range(5):
            c.save()
            c.rotate(math.radians(72 * i))
            c.move_to(0, -2)
            c.curve_to(-8, -8, -8, -17, -3, -21)
            c.line_to(0, -18)
            c.line_to(3, -21)
            c.curve_to(8, -17, 8, -8, 0, -2)
            c.close_path()
            if edge:
                color(c, EDGE)
                c.set_line_width(6)
                c.stroke()
            else:
                k = ((turn * 5 - i) % 5) / 5
                k = 1 - k if k < .8 else (k - .8) * 4 + .2  # fades behind, rises quickly in front
                a, b = ([int(h[j:j + 2], 16) / 255 for j in (1, 3, 5)] for h in (FILL, TRACK))
                c.set_source_rgb(*(q + (p - q) * k for p, q in zip(a, b)))
                c.fill()
            c.restore()
    c.new_path()
    c.arc(0, 0, 3.6, 0, 2 * math.pi)
    color(c, "#f5c542")
    c.fill()
    c.restore()


def hourglass(c, x, y, r, turn):
    """Sand runs from the upper half into the lower one."""
    c.save()
    c.translate(x, y)
    c.scale(r / 21, r / 21)
    glass = ((-13, -20), (13, -20), (13, -14), (3, 0), (13, 14), (13, 20), (-13, 20), (-13, 14), (-3, 0), (-13, -14))
    poly(c, glass)
    filled(c, 5)
    color(c, TRACK)
    for top, full in ((-15, 1 - turn), (15, turn)):  # each half's sand is a triangle that shrinks or grows
        w = 10 * full
        poly(c, ((-w, top if top > 0 else -14 * full - 1), (w, top if top > 0 else -14 * full - 1), (0, 15 - 14 * full if top > 0 else -1)))
        c.fill()
    c.restore()


def busy(c, x, y, r, width, turn):
    if BUSY == "hourglass":
        hourglass(c, x, y, r + width / 2 + 2, turn)
    elif BUSY == "blossom":
        blossom(c, x, y, r + width / 2 + 2, turn)
    else:
        ring(c, x, y, r, width, turn)


def badge(c, draw):
    """A small disc at the lower right of the arrow with a sign in it."""
    c.new_path()
    c.arc(46, 48, 11, 0, 2 * math.pi)
    filled(c, 2.4)
    c.new_path()
    draw(c)
    color(c, EDGE)
    c.set_line_width(3.2)
    c.stroke()


def two_heads(c, angle):
    c.save()
    c.translate(32, 32)
    c.rotate(math.radians(angle))
    poly(c, ((-25, 0), (-13, -11), (-13, -3.5), (13, -3.5), (13, -11), (25, 0), (13, 11), (13, 3.5), (-13, 3.5), (-13, 11)))
    filled(c, 2.6)
    c.restore()


def rounded(c, x, y, w, h, r):
    c.new_sub_path()
    for cx, cy, a in ((x + w - r, y + r, -90), (x + w - r, y + h - r, 0), (x + r, y + h - r, 90), (x + r, y + r, 180)):
        c.arc(cx, cy, r, math.radians(a), math.radians(a + 90))
    c.close_path()


def hand(c, fingers):
    """A hand from round bars: FINGERS are the (x, top) of the four fingers; the first stroke pass makes one outline."""
    parts = [lambda x=x, top=top: rounded(c, x, top, 8.4, 46 - top, 4.2) for x, top in fingers]
    parts.append(lambda: rounded(c, fingers[0][0], 32, fingers[-1][0] + 8.4 - fingers[0][0], 25, 9))

    def thumb():
        c.save()
        c.translate(fingers[0][0] + 4, 45)
        c.rotate(math.radians(-42))
        rounded(c, -5, -17, 8.8, 24, 4.4)
        c.restore()
    parts.append(thumb)
    for width, tint in ((6.4, EDGE), (0, FILL)):
        for part in parts:
            c.new_path()
            part()
            color(c, tint)
            if width:
                c.set_line_width(width)
                c.stroke_preserve()
            c.fill()
    color(c, EDGE)
    c.set_line_width(1.8)
    for x, top in fingers[1:]:
        c.move_to(x, max(top + 6, 30))
        c.line_to(x, 41)
        c.stroke()


def lens(c, plus):
    c.new_path()
    c.move_to(38, 38)
    c.line_to(54, 54)
    lines(c, 6)
    c.new_path()
    c.arc(27, 27, 16, 0, 2 * math.pi)
    lines(c, 4.4)
    c.new_path()
    c.move_to(20, 27)
    c.line_to(34, 27)
    if plus:
        c.move_to(27, 20)
        c.line_to(27, 34)
    lines(c, 3.2, 2)


def draw(c, shape, turn=0.0):
    c.set_line_join(cairo.LINE_JOIN_ROUND)
    c.set_line_cap(cairo.LINE_CAP_ROUND)
    if shape in ("default", "context-menu", "help", "progress", "alias", "copy"):
        arrow(c)
    if shape == "context-menu":
        def menu(c):
            for y in (44, 48, 52):
                c.move_to(41, y)
                c.line_to(51, y)
        badge(c, menu)
    elif shape == "help":
        def question(c):
            c.arc(46, 45, 3.6, math.radians(180), math.radians(400))
            c.line_to(46, 50)
            c.move_to(46, 54)
            c.line_to(46, 54.1)
        badge(c, question)
    elif shape == "progress":
        busy(c, 46, 48, 9, 4.4, turn)
    elif shape == "alias":
        def bent(c):
            c.move_to(41, 53)
            c.line_to(50, 44)
            c.move_to(44, 43.5)
            c.line_to(50.5, 43.5)
            c.line_to(50.5, 50)
        badge(c, bent)
    elif shape == "copy":
        def plus(c):
            c.move_to(40.5, 48)
            c.line_to(51.5, 48)
            c.move_to(46, 42.5)
            c.line_to(46, 53.5)
        badge(c, plus)
    elif shape == "cell":
        poly(c, ((27, 12), (37, 12), (37, 27), (52, 27), (52, 37), (37, 37), (37, 52), (27, 52), (27, 37), (12, 37), (12, 27), (27, 27)))
        filled(c)
    elif shape == "wait":
        busy(c, 32, 32, 19, 7, turn)
    elif shape == "pointer":
        hand(c, ((21, 6), (29.6, 24), (38.2, 26), (46.8, 29)))
    elif shape == "grab":
        hand(c, ((16, 13), (24.6, 8), (33.2, 9), (41.8, 14)))
    elif shape == "grabbing":
        hand(c, ((16, 26), (24.6, 23), (33.2, 23), (41.8, 26)))
    elif shape in ("text", "vertical-text"):
        if shape == "vertical-text":
            c.translate(64, 0)
            c.rotate(math.pi / 2)
        for side in (-1, 1):
            c.move_to(32 + 9 * side, 9)
            c.curve_to(32 + 3 * side, 9, 32, 11, 32, 16)
            c.line_to(32, 48)
            c.curve_to(32, 53, 32 + 3 * side, 55, 32 + 9 * side, 55)
        lines(c)
    elif shape == "crosshair":
        for a, b in (((32, 8), (32, 26)), ((32, 38), (32, 56)), ((8, 32), (26, 32)), ((38, 32), (56, 32)), ((32, 32), (32, 32.1))):
            c.move_to(*a)
            c.line_to(*b)
        lines(c)
    elif shape == "move":
        head = ((0, -26), (9, -15), (3.5, -15), (3.5, -3.5))
        points = []
        for turn_ in range(4):
            a = math.radians(90 * turn_)
            for x, y in ((-3.5, -3.5), (-3.5, -15), (-9, -15)) + head:
                points.append((32 + x * math.cos(a) - y * math.sin(a), 32 + x * math.sin(a) + y * math.cos(a)))
        poly(c, points)
        filled(c, 2.6)
    elif shape == "not-allowed":
        c.arc(32, 32, 18, 0, 2 * math.pi)
        c.move_to(19.3, 19.3)
        c.line_to(44.7, 44.7)
        lines(c, 6)
    elif shape in ("ew-resize", "ns-resize", "nwse-resize", "nesw-resize"):
        two_heads(c, {"ew-resize": 0, "ns-resize": 90, "nwse-resize": 45, "nesw-resize": -45}[shape])
    elif shape == "up-arrow":
        poly(c, ((32, 8), (47, 27), (36.5, 27), (36.5, 55), (27.5, 55), (27.5, 27), (17, 27)))
        filled(c)
    elif shape in ("zoom-in", "zoom-out"):
        lens(c, shape == "zoom-in")
    elif shape == "pencil":
        poly(c, ((9, 55), (13, 41), (43, 11), (53, 21), (23, 51)))
        filled(c)
        c.move_to(13, 41)
        c.line_to(23, 51)
        color(c, EDGE)
        c.set_line_width(2.4)
        c.stroke()
    elif shape == "color-picker":
        poly(c, ((9, 55), (11, 46), (32, 25), (39, 32), (18, 53)))
        filled(c)
        poly(c, ((28, 21), (33, 16), (36, 19), (43, 11), (53, 21), (45, 28), (48, 31), (43, 36)))
        filled(c)


def picture(shape, size, turn=0.0, halo=None):
    """-> the ARGB pixels (premultiplied, little endian) XCursor files hold, which are cairo's own."""
    side = GRID or size
    s = cairo.ImageSurface(cairo.FORMAT_ARGB32, side, side)
    c = cairo.Context(s)
    if GRID:
        c.set_antialias(cairo.ANTIALIAS_NONE)
    c.scale(side / FIELD, side / FIELD)
    draw(c, shape, turn)
    s.flush()
    if halo:
        below = cairo.ImageSurface(cairo.FORMAT_ARGB32, side, side)
        b = cairo.Context(below)
        b.set_source_rgba(*rgb(halo), .3)
        for i in range(8):
            b.mask_surface(s, *(1.5 * side / FIELD * f(math.radians(45 * i)) for f in (math.cos, math.sin)))
        b.set_source_surface(s, 0, 0)
        b.paint()
        s = below
        s.flush()
    data = bytes(s.get_data())
    if side == size:
        return data
    k = size // side
    rows = (b"".join(data[i:i + 4] * k for i in range(y * side * 4, (y + 1) * side * 4, 4)) for y in range(side))
    return b"".join(row * k for row in rows)


def xcursor(shape, hot, halo=None):
    moving = shape in ("wait", "progress")
    images = [(size, picture(shape, size, f / FRAMES, halo)) for size in (PIXEL_SIZES if GRID else SIZES) for f in range(FRAMES if moving else 1)]
    head = struct.pack("<4s3I", b"Xcur", 16, 0x10000, len(images))
    at, toc, body = 16 + 12 * len(images), b"", b""
    for size, pixels in images:
        toc += struct.pack("<3I", 0xFFFD0002, size, at + len(body))
        x, y = (min(size - 1, round(v * size / FIELD)) for v in hot)
        body += struct.pack("<9I", 36, 0xFFFD0002, size, 1, size, size, x, y, FRAME_MS if moving else 0) + pixels
    return head + toc + body


def main(name, icons):
    global FILL, EDGE, TRACK, BUSY, COMMENT, GRID
    FILL, EDGE, TRACK, BUSY, COMMENT = THEMES[name]
    GRID = PIXELS.get(name, 0)
    out, tmp = os.path.join(icons, name), os.path.join(icons, f".{name}-new")
    shutil.rmtree(tmp, ignore_errors=True)
    os.makedirs(os.path.join(tmp, "cursors"))
    for shape, (hot, names) in SHAPES.items():
        with open(os.path.join(tmp, "cursors", shape), "wb") as f:
            f.write(xcursor(shape, hot, HALO.get(name)))
        for other in names.split():
            os.symlink(shape, os.path.join(tmp, "cursors", other))
    with open(os.path.join(tmp, "index.theme"), "w") as f:
        f.write(f"[Icon Theme]\nName={name.replace('-', ' ')}\nComment={COMMENT}\nInherits=Adwaita\n")
    shutil.rmtree(out, ignore_errors=True)
    os.rename(tmp, out)


if __name__ == "__main__":
    if len(sys.argv) != 3 or sys.argv[1] not in THEMES:
        sys.exit(f"usage: pointer.py {'|'.join(THEMES)} ICONS_DIR")
    main(*sys.argv[1:])
