# hearth, golden-hour and glass as complete looks

**Spec:** `docs/superpowers/specs/2026-12-25-six-complete-looks-design.md`. Built like mocha, see `2026-12-26-six-looks-next.md`.

- [x] Icon sets `Hearth`, `GoldenHour`, `Glass`; what the styles share (taking a logo off its tile) is in `extras/icons/lib.py`
- [x] Pointers (hearth's in real pixels), sounds, palettes, presets, lock screens, 1.0's widgets in `presets-before`
- [x] Real sessions: 1920x1080, 1800x1200 or 2560x1440, portrait, new install, update from release 1.0
- [x] Pictures, previews, docs, tests

- [x] graphite, the macOS dark mode look, made complete the same way (asked for on 2026-12-26; it has no mockup)

Different from the mockups:

- hearth's dock stands on the bar, not in it, and slides away for windows: Noctalia keeps the two apart. The gauges are Noctalia's,
  side by side, with the temperature for the battery, which it has no desktop gauge for. The lock screen's card has no power buttons.
- golden-hour's weather card is Noctalia's own (no sunset time).
- glass' cards are see-through but not blurred: Noctalia can't blur behind desktop widgets and pictures.

Learned: Noctalia draws clocks in bold and thickens a font that has none, so Jersey 15 has a file named Bold. Widgets less than 20
pixels apart now keep together, and a group that would run into another on a portrait screen goes below it.
