# Hotaru as a complete look: implementation plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Picking hotaru gives icons, pointer, sounds, motion and lock screen with no manual step, through parts the other five looks reuse.

**Architecture:** New header lines read by `lib/looks.sh`, which writes them into each compositor's look file and into `31-look-front.toml`. Generators in `extras/hotaru/` make the icons and the pointer on the user's PC; sounds ship as small files.

**Tech Stack:** Bash, Python 3 (numpy, Pillow, cairo, Rsvg), Noctalia 5.8 TOML, Umbriel, Hyprland (Lua), niri (KDL).

**Spec:** `docs/superpowers/specs/2026-12-25-six-complete-looks-design.md`

## Global constraints

- Fedora 45+; Umbriel, Hyprland and niri only. 17 presets stay.
- Safe to run again; the user's own config wins; next to another desktop only when `look_shared`.
- A failed build or download warns and falls back; it never stops the installer.
- shellcheck clean, info notes included. Comments say why, in plain words.
- No wallpaper, cutout or crop of hotaru's key art in the repository.
- Commit only when the owner asks; the "commit" steps are left out for that reason.

## Review focus

1. The icon build fails or its Python packages are missing: the look shows Colloid and says so. (Task 1)
2. The user has a pointer of their own: leaving hotaru brings it back, not Classic Pointer. (Task 2)
3. A repo update changes the icon or pointer generator: they are rebuilt once, not on every switch. (Tasks 1, 2)
4. Noctalia saved the lock screen's hat pieces itself: the next look still shows its own lock screen. (Task 4)
5. A monitor is added or the PC is undocked: the pieces fit the screens at the next login, and widgets the user placed stay. (Task 5)

---

### Task 1: The icons build themselves

**Files:** `bin/hotaru-icons`, `lib/looks.sh`, `lib/user.sh`, `lib/packages.sh`; tests `tests/test_presets.sh`

**Produces:** `hotaru-icons make` (builds when missing, or when `~/.local/share/icons/Hotaru/.generator` isn't the checksum of `extras/hotaru/build.py` and `lib.py`); `build_look_icons PRESET_FILE` calls it for a look with these icons; `update_look_icons PRESET_FILE` calls `hotaru-icons update` (squares for new apps).

- [x] Tests with a fake `hotaru-icons` (`LOOK_ICON_BUILDER`): picking hotaru → called with `make`, which builds once, and again when the checksum differs; a look with other icons → not called; a failing builder → Colloid-Dark is set and the message names `bin/hotaru-icons on`.
- [x] Run `bash tests/test_presets.sh`; the new ones fail.
- [x] Add python3-numpy, python3-pillow, python3-gobject, python3-cairo, librsvg2, gobject-introspection to `DNF_DESKTOP`. `hotaru-icons` uses the system's Python, an old environment only if that lacks numpy, and writes the stamp.
- [x] `apply_look_desktop` calls `build_look_icons` first; `setup_user` calls `update_look_icons` for the active look.
- [x] Tests pass. Build into a throwaway home and time it.

### Task 2: The pointer

**Files:** create `extras/hotaru/pointer.py`; `lib/looks.sh`, `config/umbriel/defaults.toml`, `config/noctalia/presets/hotaru.toml`; tests `tests/test_presets.sh`, `tests/test_pointer.sh`

**Produces:** `# cursor = Hotaru-pointer`; `look_cursor FILE|""` (plain: `Classic-pointer`; also when the theme isn't installed); `build_look_cursor FILE`; `look_cursor_change FILE|"" STATE_DIR` (the pointer to set, or nothing). `look_umbriel`, `look_niri` and `look_hypr` get the cursor as their last argument.

- [x] `test_pointer.sh`: every name Classic Pointer has exists; each file starts with `Xcur`; sizes 24, 32, 48, 64, 96; hot spots inside the picture; `wait` has more than one frame. Skipped where cairo is missing (CI's Ubuntu).
- [x] `test_presets.sh`: each compositor's look file names the cursor; leaving hotaru restores the cursor saved before it; a cursor picked while hotaru was on stays.
- [x] Implement. Umbriel's `[input.cursor] theme` moves from `defaults.toml` into the look file, because `defaults.toml` would win over it. Hyprland: `hyprctl setcursor` on a switch and at start.
- [x] Tests pass; look at a sheet of all pointers.

### Task 3: Motion and sounds

**Files:** create `extras/hotaru/sounds.py`, `config/noctalia/sounds/Hotaru/{index.theme,stereo/*.oga}`; `lib/looks.sh`, `lib/user.sh`, `bin/noctalia-preset`, `config/noctalia/presets/hotaru.toml`; test `tests/test_presets.sh`

**Produces:** `# motion = popin 92 220` (style popin, slide or fade; scale 10-100; 50-1000 ms), `look_motion FILE|""` (empty without a valid line); `link_sounds DATA_DIR`, used wherever `link_palettes` is.

- [x] Tests: the motion in each compositor's terms; no line, nothing written; an invalid line is ignored; a look's `sound_theme` ships with the five events Noctalia plays (`message-new-instant`, `audio-volume-change`, `power-plug`, `power-unplug`, `screen-capture`); links are made, and one of the user's own folders is left alone.
- [x] Implement; the sounds peak at or below -6 dBFS and last under 1.5 s (volume under 0.12 s).
- [x] Tests pass; `umbriel config validate` accepts the look file.

### Task 4: The lock screen

**Files:** `lib/looks.sh`, `config/noctalia/presets/hotaru.toml`; test `tests/test_presets.sh`

**Produces:** `# front-lock = hotaru_lock_time`, `# login = pill`; `look_lock_toml PRESET_FILE CUTOUT|"" < look_outputs`, added to `31-look-front.toml` by `write_look_front`. Widget ids `look_lock_behind_OUT`, `look_lock_front_OUT`, `lockscreen-login-box@OUTPUT`.

- [x] Tests: per screen the order clock, cutout, login box; the clock's settings come from the preset; the pill sits in the bottom tenth; without a cutout the preset's clock stays and only the pill is written; saved `look_lock_*` widgets are forgotten and not reported as the user's changes.
- [x] Implement; `[lockscreen] tint_intensity = 0.0` in hotaru.
- [x] Tests pass; look at desktop and lock screen on 1800x1200, 2560x1440 and 1440x2560.

### Task 5: Right at the first login

**Files:** `bin/noctalia-preset`, `lib/looks.sh`; test `tests/test_presets.sh`

**Produces:** `noctalia-preset screens`: rewrites `31-look-front.toml` when it lacks a screen that is on; screens seen before keep their parts. `look-screens.service` runs it at login, written like the wallpaper timer. `show_look_widgets`: found while testing, Noctalia saves the plain widgets as soon as a look is linked, so the per-screen file is written first and what was saved is forgotten last, checked for 1.5 s.

- [x] Tests: no file and a screen → written; same screens → untouched; another screen or size → rewritten; a look without these lines → nothing; widgets the user placed → settings.toml untouched.
- [x] Implement; it waits up to a minute for Noctalia, as `tick` does.
- [x] Tests pass; in a throwaway home, start with only the installer's files and check that the hat pieces appear.

### Task 6: Docs and whole check

**Files:** `docs/looks.md`, `docs/development.md`, `docs/credits.md`, `docs/software.md`, `README.md`

- [x] Describe the new lines, the automatic build, `noctalia-preset screens`; drop "Looks leave your cursor alone", "It isn't part of the installer" and "run `noctalia-preset hotaru` once more".
- [x] `bash tests/run.sh`, shellcheck, `tests/compositors.sh` in a Fedora container.
- [x] Switch glass → hotaru → glass in a throwaway home: everything comes and goes.
- [x] An independent review of the whole branch. It found seven defects, all fixed with tests: Hyprland's pointer stays the
  user's unless the look has its own; an update brings a look already in use the new parts (`refresh_look`, once per
  change); an update leaves GTK's settings.ini alone; at login, widgets the user changed stay (`lib/look_widgets.py`); a
  pointer comes back whatever its name; no false warning without a session bus; the user's own sound link stays.
