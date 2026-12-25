# hanami as a complete look

**Goal:** the second of six complete looks, as in the approved mockup: round app icons and pink folders, a pink pointer,
blossoms for the workspaces, a blossom lock screen, a card, a dock and its own sounds.

**Spec:** `docs/superpowers/specs/2026-12-25-six-complete-looks-design.md`

What hotaru needed only for itself becomes shared here, so the next looks are mostly one style file each.

- [x] Try the unsure parts in a real Noctalia first: a widget can have its own font (so workspaces can be blossoms, on every
  compositor, still clickable), stickers show on the lock screen, `~` in a sticker's path doesn't work, widget boxes don't
  grow with the screen.
- [x] `extras/icons`: the icon builder split into a core and one style file per look. Hotaru's 51,197 files stay identical.
  `bin/look-icons NAME ...`; `bin/hotaru-icons` stays as its old name.
- [x] `extras/looks/{pointer,sounds,fonts}.py`: one script each for all looks. Hotaru's pointer and sounds stay identical.
- [x] `# fit = screen`: a look's widgets made for each screen, from the preset's 1920x1080 places.
- [x] `config/noctalia/art/NAME`: pictures and small fonts of a look, linked for the user.
- [x] The preset: card, dock, blossom workspaces, lock screen, `# cursor`, `# motion`, `# font`, sounds.
- [x] Tests, docs, a real screenshot.
- [x] An independent review: eight findings, all fixed. The serious ones: on a fresh install and after an update from release
  1.0 the card and the lock screen's blossom never came. Both were replayed with the real Noctalia. When a look's widgets
  change, its old ones go to `config/noctalia/presets-before/NAME.toml`, so an update can tell them from your changes.

Not possible in Noctalia, so left out of the mockup: the petals that fly around the windows' edges.
