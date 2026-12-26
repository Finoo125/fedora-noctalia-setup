# noctalia (standard): Noctalia as it comes

**Why:** some people want Noctalia itself, not one of our restyled desktops. The installer's last row, "none, plain Ayu",
was meant for them but reads like "nothing", has no preview and isn't Noctalia's own look either (Ayu colours, a
full-width bar, our wallpaper).

**What:** a preset `noctalia`, shown as "noctalia (standard)", in the place of that row.

- Noctalia's own palette, its bar (gaps at the ends, round corners) and its wallpaper from the installed package. No dock,
  no desktop widgets, no icons, pointer, sounds or motion of its own.
- Apps still get Noctalia's colours; lock times, plugins and shortcuts are those of every look.
- `glass` stays the default. The texts say "seven looks, or plain Noctalia": it isn't counted as an eighth finished look.

**Not:** changing what `noctalia-preset off` does, or anybody's desktop on an update.

**Approaches:** a preset of its own (picked), or giving "none" Noctalia's look. The second would change the desktop of
everyone who uses "none" with their next update.

**Calls made while building**

- The command is `noctalia-preset noctalia`: brackets don't work in a shell. The new header `# label = TEXT` is the name
  the installer shows.
- Whoever has no look today still finds "none, plain Ayu" in the installer, picked. New installs don't see it.

## Steps

- [x] Tests, then `config/noctalia/presets/noctalia.toml`
- [x] Installer: label on the Look and Welcome pages (the narrow Review and sidebar say `noctalia`); "none" only for those who have it
- [x] Real session: picture, installer preview, switching from glass and back, `off`
- [x] README, `docs/looks.md`, `docs/installer.md`, `docs/README.md`
- [x] All tests, shellcheck
