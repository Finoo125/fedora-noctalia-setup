# mocha as a complete look

**Goal:** the third of six complete looks, as in the approved mockup: Catppuccin logos on dark tiles, mauve folders, a mauve
pointer, islands, a dock, a big two-line clock, a lock screen card with the password field in it, and its own sounds.

**Spec:** `docs/superpowers/specs/2026-12-25-six-complete-looks-design.md`

- [x] `extras/icons/mocha.py`; what hanami's style file had that others need too goes to `lib.py`.
- [x] Pointer and sounds.
- [x] `# login = pill CX,CY WxH`: the login field at a place of the look's 1920x1080 screen, so it can lie on a card.
- [x] Font Nunito, from Fedora (`vernnobile-nunito-fonts`).
- [x] The preset, the card's picture, `presets-before/mocha.toml`.
- [x] Real sessions: 1920x1080, 2560x1440, portrait, scaled; a new install, an update from release 1.0.
- [x] Tests, docs, a real screenshot, an independent review.

The review found four faults, all fixed: a second screen or a later update never reached mocha's lock screen (Noctalia saves its
compact login box 70 high, whatever the look asks); after an update the colors were missing when you had a widget of your own; a
login box you had moved or restyled was thrown away; a look's own widget named `login` broke the file.

Different from the mockup: focus frames are lavender, and the password field is slimmer (Noctalia sets its height).
