#!/usr/bin/env python3
"""look_widgets.py PRESET FRONT SETTINGS [OLDER...]: exit 0 when the widgets Noctalia saved in SETTINGS are still as the
look placed them (PRESET, and FRONT for the parts made for each screen; or an OLDER version of the preset, which an update
replaced), so they may be replaced. Anything moved, restyled, removed, switched off or added by the user, or a file that
can't be read, gives 1. Used at login (lib/looks.sh)."""
import os
import sys
import tomllib


def load(path):
    if not os.path.exists(path):
        return {}
    with open(path, "rb") as f:
        return tomllib.load(f)


def same(a, b, slack=0.0):
    if isinstance(a, bool) or isinstance(b, bool) or not isinstance(a, (int, float)) or not isinstance(b, (int, float)):
        return a == b
    return abs(a - b) <= slack


def place(w):  # Noctalia fits a widget without a screen of its own to the real one, so compare shares of the screen
    return [w.get("cx", 0) / (w.get("placement_width") or 1), w.get("cy", 0) / (w.get("placement_height") or 1)]


def untouched(saved, made):
    if "placement_width" not in made:  # Noctalia adds the screen it first showed it on, and keeps the place
        made = made | {k: saved[k] for k in ("placement_width", "placement_height") if k in saved}
    if saved.get("enabled") is False or abs(saved.get("rotation", 0)) > 0.01 or saved.get("type") != made.get("type"):
        return False
    if any(not same(x, y, 0.002) for x, y in zip(place(saved), place(made))):
        return False
    sizes = ("box_width",) if made.get("type") == "login_box" else ("box_width", "box_height")  # its height is Noctalia's
    if any(k in made and k in saved and not same(saved[k], made[k], 1) for k in sizes):
        return False
    return all(same(saved.get("settings", {}).get(k, v), v, 0.001) for k, v in made.get("settings", {}).items())


def stock_login_box(w):
    """The login box as Noctalia itself places it on every screen: in the middle near the bottom, with everything on."""
    x, y = place(w)
    settings = w.get("settings", {})
    placed = "placement_width" not in w or (same(x, 0.5, 0.002) and y > 0.6)
    return placed and settings.get("layout", "regular") == "regular" and not any(k.startswith("show_") and v is False for k, v in settings.items())


def as_made(table, preset, front, settings):
    saved = settings.get(table, {})
    # Off is your choice only when the look had them on: for a look without any, Noctalia itself saves "off".
    if saved.get("enabled") is False and preset.get(table, {}).get("enabled", table in front):
        return False
    widgets = saved.get("widget", {})
    if not widgets:
        return True
    own, parts = preset.get(table, {}).get("widget", {}), front.get(table, {})
    made = own | parts.get("widget", {})
    for name, w in widgets.items():
        box = name.startswith("lockscreen-login-box@")
        if name not in made and not box:
            return False
        if not (untouched(w, made[name]) if name in made else stock_login_box(w)):
            return False
    shown = parts.get("widget_order") or preset.get(table, {}).get("widget_order") or list(own)
    return all(name in widgets or name.startswith("lockscreen-login-box@") for name in shown)


def main(preset, front, settings, *older):
    front, settings = load(front), load(settings)
    # Each version with the parts made for the screens and without: Noctalia may have saved its widgets before those came.
    versions = [(load(p), f) for p in (preset, *older) if os.path.exists(p) for f in (front, {})]
    return all(any(as_made(t, p, f, settings) for p, f in versions) for t in ("desktop_widgets", "lockscreen_widgets"))


try:
    sys.exit(0 if main(*sys.argv[1:]) else 1)
except (OSError, ValueError, TypeError, AttributeError):
    sys.exit(1)
