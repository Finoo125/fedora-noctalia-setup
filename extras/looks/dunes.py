#!/usr/bin/env python3
"""Draws graphite's wallpaper: a sand dune under a thin moon, in greys. `dunes.py OUT.jpg [WIDTH HEIGHT]`; needs numpy and Pillow.
A height field seen by a camera: every pixel walks along its ray until it is under the sand, then gets the moon's light."""
import sys
from concurrent.futures import ThreadPoolExecutor
import numpy as np
from PIL import Image

F = np.float32
MOON = np.array([-.80, .36, .30], F); MOON /= np.linalg.norm(MOON)
CAMERA = np.array([0, 7.0, 0], F)


def bump(x, a, b):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def dune(x, z, crest, top, back, slip):
    """a crest line; the wind's side (left) rises gently to it, the other falls at the angle loose sand keeps"""
    d = x - crest
    left = top * np.exp(-(np.minimum(d, 0) / back) ** 2 * .9) - np.maximum(0, -d) * .012 * top / 10
    right = top - slip * np.maximum(d, 0)
    foot = top * .10 * np.exp(-np.maximum(d, 0) / (top * 2.2))
    s = np.where(d < 0, left, np.maximum(right, foot) + .25 * np.exp(-((right - foot) / .5) ** 2) * (d > 0))
    return s


def height(x, z):
    # the big one: its crest winds from the lower right to the peak and goes on behind it
    c = 1.5 + 13 * np.sin(z / 25 + .1) * bump(z, 0, 45) + 5 * np.sin(z / 11.5) * bump(z, 20, 60) * (1 - bump(z, 70, 110)) - .05 * z
    t = 1.2 + 23 * np.exp(-((z - 92) / 40) ** 2) + 2.0 * np.exp(-((z - 30) / 18) ** 2)
    h = dune(x, z, c, t, 34 + .25 * z, .60)
    # lower ones far behind it
    c2 = -95 + 40 * np.sin(z / 60) + 18 * np.sin(z / 23)
    h2 = dune(x, z, c2, 20 * np.exp(-((z - 235) / 60) ** 2), 90, .5)
    c3 = 130 + 42 * np.sin(z / 70 + 1)
    h3 = dune(x, z, c3, 25 * np.exp(-((z - 290) / 70) ** 2), 120, .45)
    h4 = 10 * np.exp(-((z - 420) / 60) ** 2) * (1 + .5 * np.sin(x / 61) + .3 * np.sin(x / 27 + 2))
    swell = .5 * np.sin(x / 19 + z / 31) + .35 * np.sin(x / 9.5 - z / 17)
    return np.maximum.reduce([h, h2, h3, h4]) + swell * .6


def rows(job):
    y0, y1, w, h = job
    ys, xs = np.mgrid[y0:y1, 0:w].astype(F)
    u, v = (xs + .5 - w / 2) / h, (h * .485 - ys - .5) / h        # the horizon a little above the middle
    d = np.stack([u * 1.02, v * 1.02, np.ones_like(u)], -1); d /= np.linalg.norm(d, axis=-1, keepdims=True)
    t = np.full(u.shape, 3, F); last = t.copy(); hit = np.zeros(u.shape, bool); far = 620
    for _ in range(420):
        live = ~hit & (t < far)
        if not live.any(): break
        p = CAMERA + d[live] * t[live][:, None]
        gap = p[:, 1] - height(p[:, 0], p[:, 2])
        tl = t[live]; under = gap < 0
        ll = last[live]; ll[~under] = tl[~under]; last[live] = ll
        n = tl.copy(); n[~under] += np.maximum(gap[~under] * .42, .012 + tl[~under] * .0022); t[live] = n
        q = hit[live]; q |= under; hit[live] = q
    a, b = last[hit], t[hit]; dh = d[hit]
    for _ in range(14):
        m = (a + b) / 2; p = CAMERA + dh * m[:, None]; under = p[:, 1] < height(p[:, 0], p[:, 2])
        b = np.where(under, m, b); a = np.where(under, a, m)
    # the sky: dark above, a pale band over the sand
    e = np.clip(v / .485, 0, 1)
    sky = np.array([.150, .158, .182], F) + np.array([.335, .350, .385], F) * np.exp(-e * 2.6)[..., None]
    out = sky.copy()
    if hit.any():
        t0 = (a + b) / 2; p = CAMERA + dh * t0[:, None]; x, z = p[:, 0], p[:, 2]
        k = .02 + t0 * .0014
        hx = (height(x + k, z) - height(x - k, z)) / (2 * k); hz = (height(x, z + k) - height(x, z - k)) / (2 * k)
        # ripples the wind leaves, only on its side and only close enough to be seen
        lee = bump(hx, -.10, -.40)
        ph = x * 11.5 + z * 3.1 + 2.1 * np.sin(z / 3.1 + x / 7) + 1.2 * np.sin(z / 1.3 - x / 2.3) + .8 * np.sin(x * 1.9 + z * .7)
        r = (.060 + .035 * np.sin(x / 5 + z / 8)) * np.exp(-t0 / 26) * (1 - lee) * np.cos(ph)
        n = np.stack([-hx - r, np.ones_like(x), -hz - r * .3], -1); n /= np.linalg.norm(n, axis=-1, keepdims=True)
        light = np.clip(n @ MOON, 0, 1)
        shade = np.ones_like(x); s = .35 + t0 * .004          # what stands between the sand and the moon
        for _ in range(120):
            q = p + MOON * s[:, None]; shade = np.minimum(shade, np.clip(.5 + 9 * (q[:, 1] - height(q[:, 0], q[:, 2])) / s, 0, 1)); s = s * 1.038 + .05
        up = n[:, 1] * .5 + .5
        c = np.array([.052, .056, .070], F) * (up ** 2)[:, None] * 1.5 + np.array([.50, .515, .56], F) * (light * shade)[:, None] ** 1.15
        haze = 1 - np.exp(-(t0 / 330) ** 1.5)
        out[hit] = c * (1 - haze[:, None]) + sky[hit] * .0 + np.array([.36, .378, .42], F) * haze[:, None]
    return out, hit


def main():
    out = sys.argv[1]; w, h = (int(v) for v in sys.argv[2:4]) if len(sys.argv) > 3 else (3840, 2400)
    step = max(1, min(60, h // 16)); jobs = [(y, min(h, y + step), w, h) for y in range(0, h, step)]
    with ThreadPoolExecutor(8) as pool: parts = list(pool.map(rows, jobs))
    im, sand = np.concatenate([p[0] for p in parts]), np.concatenate([p[1] for p in parts])
    rng = np.random.default_rng(7); Y, X = np.mgrid[0:h, 0:w].astype(F)
    stars = np.zeros((h, w), F)
    for _ in range(520):
        x, y = rng.random() * w, rng.random() ** 1.5 * h * .46; size = h / 2400 * rng.choice([1.1, 1.5, 2.2], p=[.7, .25, .05]); b = rng.uniform(.10, .55) * (1 - y / (h * .5))
        r = int(size * 4) + 2; ys, xs = slice(max(0, int(y) - r), int(y) + r), slice(max(0, int(x) - r), int(x) + r)
        stars[ys, xs] += b * np.exp(-((X[ys, xs] - x) ** 2 + (Y[ys, xs] - y) ** 2) / (2 * size ** 2))
    # the moon: a thin crescent, lit from below left, with a faint halo
    mx, my, mr = w / 2 - h * .47, h * .235, h * .030
    disc = np.clip((mr - np.hypot(X - mx, Y - my)) / (h / 2400) + .5, 0, 1); bite = np.clip((np.hypot(X - mx - mr * .42, Y - my + mr * .26) - mr * .98) / (h / 2400 * 9) + .5, 0, 1)
    halo = .10 * np.exp(-np.hypot(X - mx, Y - my) / (h * .06))
    air = ~sand; im[air] += (stars * (1 - disc))[air][:, None] + (halo[..., None] * np.array([.9, .95, 1.05], F))[air] + ((disc * bite)[..., None] * np.array([.44, .455, .49], F))[air]
    im += rng.normal(0, .0065, (h, w, 1)).astype(F)              # a little grain, so the sky has no bands
    Image.fromarray((np.clip(im, 0, 1) * 255 + .5).astype(np.uint8)).save(out, quality=90, subsampling=0)


if __name__ == "__main__":
    main()
