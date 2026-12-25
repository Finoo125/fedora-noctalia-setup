#!/usr/bin/env python3
"""look_widgets.py PRESET FRONT SETTINGS: exit 0 when the widgets Noctalia saved in SETTINGS are still as the look placed
them (PRESET, and FRONT for the parts made for each screen), so they may be replaced. Anything moved, restyled, removed,
switched off or added by the user, or a file that can't be read, gives 1. Used at login (lib/looks.sh)."""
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
    if saved.get("enabled") is False or abs(saved.get("rotation", 0)) > 0.01 or saved.get("type") != made.get("type"):
        return False
    if any(not same(x, y, 0.002) for x, y in zip(place(saved), place(made))):
        return False
    if any(k in made and k in saved and not same(saved[k], made[k], 1) for k in ("box_width", "box_height")):
        return False
    return all(same(saved.get("settings", {}).get(k, v), v, 0.001) for k, v in made.get("settings", {}).items())


def main(preset, front, settings):
    preset, front, settings = load(preset), load(front), load(settings)
    for table in ("desktop_widgets", "lockscreen_widgets"):
        saved = settings.get(table, {})
        if saved.get("enabled") is False and preset.get(table, {}).get("enabled") is not False:
            return False
        widgets = saved.get("widget", {})
        if not widgets:
            continue
        own, parts = preset.get(table, {}).get("widget", {}), front.get(table, {})
        made = own | parts.get("widget", {})
        for name, w in widgets.items():
            box = name.startswith("lockscreen-login-box@")
            if name not in made and not box:
                return False
            if name in made and not untouched(w, made[name]):
                return False
        shown = parts.get("widget_order") or preset.get(table, {}).get("widget_order") or list(own)
        if any(name not in widgets and not name.startswith("lockscreen-login-box@") for name in shown):
            return False
    return True


try:
    sys.exit(0 if main(*sys.argv[1:4]) else 1)
except (OSError, ValueError, TypeError, AttributeError):
    sys.exit(1)
