# Six complete looks: where it stands, and how the next one is made

**Spec:** `docs/superpowers/specs/2026-12-25-six-complete-looks-design.md`

| Look | State |
|---|---|
| hotaru | done ([plan](2026-12-25-hotaru-complete-look.md)) |
| hanami | done ([plan](2026-12-26-hanami-complete-look.md)) |
| mocha | done ([plan](2026-12-26-mocha-complete-look.md)) |
| hearth | done ([plan](2026-12-26-last-three-looks.md)) |
| golden-hour | done ([plan](2026-12-26-last-three-looks.md)) |
| glass | done ([plan](2026-12-26-last-three-looks.md)), the default |
| graphite | done ([plan](2026-12-26-last-three-looks.md)), the seventh: macOS in dark mode |

**Next:**

- [ ] Remove the other ten looks. Each moves to the nearest of the seven in `LOOK_RENAMED` (`lib/looks.sh`).
- [ ] README, `docs/looks.md`, previews and tests for seven looks then.
- [x] A new `docs/screenshots/looks.webp`, and the finished looks in the README's first table.
- [x] Merged into `main` on 2026-12-26.

## One look, step by step

1. **The mockup** is approved for all six. Try what is unsure in a real Noctalia first. What it can't do is replaced by the
   closest thing that works, and named in the report.
2. **Icons:** `extras/icons/NAME.py`, a style file next to `hanami.py`. Normal shapes and the apps' real logos, nothing exotic.
   Add the set to `LOOK_OWN_ICONS` with its fallback.
3. **Pointer and sounds:** an entry in `extras/looks/pointer.py` (and `LOOK_OWN_CURSORS`) and in `extras/looks/sounds.py`. The owner
   listens to the sounds before they are pushed.
4. **Preset:** `# icons`, `# cursor`, `# font`, `# motion`, `# login`, `# fit = screen`; dock, widgets, lock screen, sound theme.
   Every widget gets `placement_width` and `placement_height`. `# colors` has the palette's colors.
5. **The old widgets:** what release 1.0 had goes to `config/noctalia/presets-before/NAME.toml`:
   `git show v1.0:config/noctalia/presets/NAME.toml | sed -n '/^\[desktop_widgets\]/,$p'`. For a look without widgets (mocha) check in
   a real session what Noctalia saves, and whether the file is needed with only its comment.
6. **Sessions** with the real Noctalia: 1920x1080, 2560x1440, portrait, scaled; a new install, and an update from release 1.0.
7. **Pictures:** `docs/screenshots/looks/NAME.jpg` (1280x720), then `tests/look_previews.sh`; no names of people, PCs or networks.
8. **Checks:** `tests/run.sh`, `tests/compositors.sh` (add the look), the tests and shellcheck in Ubuntu 26.04 as on GitHub; an
   independent review; docs. Then ask before committing.

## Learned on the way

- Noctalia saves widgets by itself, with the size of the screen, and what it saved wins over the look. For a look without lock screen
  widgets it saves `enabled = false`. A made-up `settings.toml` in a test misses such things.
- The color of focus frames is the palette's `secondary`; a built-in palette can't be changed, so mocha has its own.
- `# login = pill CX,CY WxH` puts the password field on a card (mocha); glass needs that too.
- Widgets that touch stay together on every screen; let the boxes of a clock in two parts overlap.
- `background_radius` must be a whole number up to 32. `~` in a sticker's path doesn't work. Fonts are read at Noctalia's start.
- A test must not need what only one PC has: GitHub has no Papirus, Colloid or python3-cairo.
- In headless sessions the bar's workspaces sometimes go blank until the bar is drawn again. Older looks do it too, so it looks like a
  fault in Noctalia 5.8. Reloading the config after a switch didn't cure it. Not checked on a real desktop.
