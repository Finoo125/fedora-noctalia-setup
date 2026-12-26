#!/usr/bin/env python3
"""Synthesises the looks' sounds: a small wind bell and struck wood for Hotaru, plucked strings and water drops for
Hanami, a soft electric piano and a coffee cup for Mocha.
sounds.py NAME OUT_DIR writes the five events Noctalia plays. The results are in config/noctalia/sounds/NAME; run this only
to change them (needs numpy and ffmpeg)."""
import os
import subprocess
import sys

import numpy as np

RATE = 48000


def strike(freq, partials, attack=0.002):
    """One struck body: PARTIALS are (frequency ratio, loudness, seconds until it has faded to a third)."""
    length = max(p[2] for p in partials) * 6
    t = np.arange(int(length * RATE)) / RATE
    out = sum(a * np.exp(-t / d) * np.sin(2 * np.pi * freq * r * t) for r, a, d in partials if freq * r < RATE / 2.2)
    return out * np.minimum(1, t / attack)


def mix(seconds, *parts):
    """PARTS are (start in seconds, loudness, sound); the end is faded out so it never clicks."""
    out = np.zeros(int(seconds * RATE))
    for start, loud, sound in parts:
        i = int(start * RATE)
        n = min(len(sound), len(out) - i)
        out[i:i + n] += loud * sound[:n]
    fade = min(len(out) // 4, int(0.12 * RATE))
    out[-fade:] *= np.linspace(1, 0, fade) ** 2
    return out


def bell(f):  # glass: long, clear, two close partials that beat a little
    return strike(f, ((1, 1, .30), (1.004, .5, .30), (2.76, .28, .10), (5.4, .08, .035)), .003)


def bar(f):  # a wooden bar, like a marimba
    return strike(f, ((1, 1, .13), (3.93, .22, .035), (9.2, .05, .010)), .003)


def clap(f):  # two pieces of hardwood
    return strike(f, ((1, 1, .014), (1.53, .7, .010), (2.61, .5, .006), (4.3, .25, .003)), .0006)


def pluck(f):  # a string plucked near its end, like a small koto: high partials fade first
    return strike(f, [(h * (1 + .0003 * h * h), abs(np.sin(np.pi * h * .22)) / h ** 1.3, .34 / h ** .8) for h in range(1, 12)], .002)


def drop(f, seconds=.07):  # a drop of water: a short tone that rises as it closes
    t = np.arange(int(seconds * 5 * RATE)) / RATE
    return np.sin(2 * np.pi * np.cumsum(f * (1 + 1.1 * (1 - np.exp(-t / seconds)))) / RATE) * np.exp(-t / (seconds * .45)) * np.minimum(1, t / .002)


def keys(f):  # an electric piano, played softly: a round tone whose bright edge is gone at once
    t = np.arange(int(2.4 * RATE)) / RATE
    edge = 1.1 * np.exp(-t / .09) * np.sin(2 * np.pi * f * t) + .10 * np.exp(-t / .03) * np.sin(2 * np.pi * f * 14 * t)
    return np.sin(2 * np.pi * f * t + edge) * np.exp(-t / .34) * np.minimum(1, t / .004)


def cup(f):  # a spoon touching a coffee cup: short, high, its partials far apart
    return strike(f, ((1, 1, .030), (2.32, .55, .018), (4.25, .25, .009), (6.63, .10, .005)), .0008)


# theme: event: (peak in dBFS, sound)
SOUNDS = {"Hotaru": {
    "message-new-instant": (-17, mix(1.4, (0, 1, bell(1174.7)), (.17, .6, bell(1568.0)))),
    "audio-volume-change": (-15, mix(.09, (0, 1, clap(720)))),
    "power-plug": (-16, mix(.9, (0, .8, bar(392.0)), (.13, 1, bar(587.3)))),
    "power-unplug": (-16, mix(.9, (0, .8, bar(587.3)), (.13, 1, bar(392.0)))),
    "screen-capture": (-10, mix(.3, (0, .55, clap(980)), (.075, 1, clap(1120)))),
}, "Hanami": {
    "message-new-instant": (-15, mix(1.4, (0, .8, pluck(587.3)), (.12, .9, pluck(880.0)), (.24, 1, pluck(987.8)))),
    "audio-volume-change": (-16, mix(.16, (0, 1, drop(620, .05)))),
    "power-plug": (-15, mix(1.1, (0, .8, pluck(440.0)), (.14, 1, pluck(659.3)))),
    "power-unplug": (-15, mix(1.1, (0, .8, pluck(659.3)), (.14, 1, pluck(440.0)))),
    "screen-capture": (-12, mix(.4, (0, .7, drop(820, .045)), (.09, 1, drop(1180, .05)))),
}, "Mocha": {
    "message-new-instant": (-16, mix(1.5, (0, .8, keys(523.3)), (.11, .8, keys(659.3)), (.22, 1, keys(987.8)))),
    "audio-volume-change": (-18, mix(.14, (0, 1, cup(1320)))),
    "power-plug": (-16, mix(1.2, (0, .8, keys(392.0)), (.13, 1, keys(587.3)))),
    "power-unplug": (-16, mix(1.2, (0, .8, keys(587.3)), (.13, 1, keys(392.0)))),
    "screen-capture": (-12, mix(.35, (0, .6, cup(1480)), (.08, 1, cup(1865)))),
}}


def main(theme, out):
    os.makedirs(out, exist_ok=True)
    for name, (peak, sound) in SOUNDS[theme].items():
        pcm = (sound / np.abs(sound).max() * 10 ** (peak / 20) * 32767).astype("<i2").tobytes()
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "s16le", "-ar", str(RATE), "-ac", "1", "-i", "-", "-map_metadata", "-1",
                        "-fflags", "+bitexact", "-flags:a", "+bitexact", "-c:a", "libvorbis", "-q:a", "5", os.path.join(out, name + ".oga")], input=pcm, check=True)


if __name__ == "__main__":
    if len(sys.argv) != 3 or sys.argv[1] not in SOUNDS:
        sys.exit(f"usage: sounds.py {'|'.join(SOUNDS)} OUT_DIR")
    main(*sys.argv[1:])
