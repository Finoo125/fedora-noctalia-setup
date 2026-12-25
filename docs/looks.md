# Looks

A look styles the whole desktop: the palette (bar, panels, terminals, GTK and KDE apps, Luciole, Firefox), the font,
the corners and depth of the shell, the bar and its widgets, the panels, the desktop widgets, the lock screen, the
window style of your compositor (corners, borders, gaps, shadow, blur) and the icon theme.

```bash
noctalia-preset            # list the looks; * marks the active one
noctalia-preset hanami     # use one (its wallpaper is downloaded the first time)
noctalia-preset off        # back to plain Ayu and the wallpaper you had before
```

| Look | Style | Mode | Font | Bar | Wallpaper |
|---|---|---|---|---|---|
| `studio` | quiet minimal, close to macOS | dark | Inter | floating glass bar, a dock | alpine lake with a chalet below snowy peaks |
| `daylight` | bright and calm | light | IBM Plex Sans, Source Serif clock | full-width light bar, control center as a sheet | Mount Fuji at sunrise |
| `material` | Material You, colors from any wallpaper | dark | Roboto | solid bottom bar of pills | anime meadow under summer clouds |
| `glass` | frosted glass; the default look | dark | Red Hat Display and Text | floating glass bar | forest gorge with waterfalls |
| `terminal` | sharp mono, pure black, square | dark | JetBrains Mono | plain text bar | flat-art ridges with a red sun |
| `neon` | retro synthwave with a pink glow | dark | Overpass | vertical neon capsules on the left | neon mountains and a glowing waterfall |
| `orchard` | the macOS layout | light | Inter | translucent top bar: workspaces, clock centered; a frosted dock | layered teal and orange waves |
| `orchard-deepsea` | orchard after dark, deep teal glass | dark | Inter | translucent top bar: workspaces, clock centered; a frosted dock | orchard's waves as a teal duotone |
| `graphite` | macOS dark mode: graphite greys, the system blue | dark | Inter | translucent top bar: workspaces, clock centered; a frosted dock | snowy anime forest at night |
| `golden-hour` | macOS at sunset: warm darks, sky blue | dark | Inter | frosted top bar: workspaces, clock centered; a dock that hides like macOS's once windows are open; a big thin clock on the lock screen | anime landscapes that follow the time of day: morning, day, sunset, night |
| `comet` | a comet over a summer night: navy, ice cyan, violet | dark | Inter | golden-hour's: frosted top bar, a dock that hides like macOS's, a big thin clock on the lock screen | anime night sky with a comet |
| `penguin` | GNOME | dark | Adwaita Sans | dark top bar, workspace pills, clock centered | GNOME's own "Adwaita" (dark) |
| `mocha` | r/unixporn, Catppuccin Mocha | dark | Fira Code | floating islands, each module its own color | painted boat under pink clouds |
| `hearth` | r/unixporn, Gruvbox | dark | IBM Plex Mono | bottom bar of colored blocks | orange pixel-art city |
| `hanami` | pastel anime by day | light | Comfortaa | short pill bar in the middle | village under cherry blossoms |
| `yoru` | anime at night | dark | Noto Serif CJK JP clock | see-through bottom bar; night light on | Tokyo under the Milky Way |

Screenshots of every look, from a real install: [README](../README.md#sixteen-looks), full size in
[screenshots/looks](screenshots/looks).

`material` is the one look that takes its colors from the wallpaper (Material's Tonal Spot stays readable with any
picture). `mocha` and `hearth` use Noctalia's built-in Catppuccin and Gruvbox palettes; the others have their own
hand-made palette in `config/noctalia/palettes`. A light look also switches GTK apps to the light theme.

Only glass's wallpaper is downloaded during the install; every other look fetches its wallpaper into
`~/Pictures/Wallpapers` the first time you pick it. The wallpapers belong to their artists and photographers; penguin's
is GNOME's, hearth's comes from the Gruvbox wallpaper collection.

The widget positions are made for a 1920x1080 screen; move them with Noctalia's Settings → Desktop → Toggle Editor.

**Your changes in Noctalia's Settings window win over every look.** They are saved in
`~/.local/state/noctalia/settings.toml`; when they hide part of a look (for example your own bar layout or desktop
widgets), `noctalia-preset` says which parts. Reset them in Settings, or remove them from that file, to see the look as
it was made.

## How a look is made

A look is a Noctalia config file in `config/noctalia/presets/NAME.toml` with a few header lines:

```toml
# Preset "studio": quiet and minimal, close to macOS. ...
# wallpaper = ~/Pictures/Wallpapers/wallhaven-1qqwq3.jpg
# source = https://w.wallhaven.cc/full/1q/wallhaven-1qqwq3.jpg
# icons = Papirus-Dark
# windows = corners=12 border=1 outer=0 gaps=12 shadow=on blur=on
[theme]
mode           = "dark"
source         = "custom"
custom_palette = "Studio"            # config/noctalia/palettes/Studio.json
...
```

- `# source` is downloaded the first time; `fedora-night` (or `fedora-day`) makes the wallpaper from the installed
  Fedora release's own one (needs the `fNN-backgrounds-base` package).
- `# tone = #02080b #4fb0bd` (optional) turns the wallpaper into a duotone from the dark to the light color after
  it is downloaded, so one picture can serve two looks (`orchard-deepsea` uses orchard's). Needs ImageMagick.
- `# icons` is the icon theme of GTK and KDE apps: Papirus (from Fedora) or Colloid (golden-hour's: rounded app icons
  and sky-blue folders). The installer gets Colloid from its GitHub repository at a pinned tag and builds it into
  `~/.local/share/icons` with Colloid's own script (no root). If a look's icon theme isn't installed, it shows
  Papirus-Dark.
- `# folders = orange` (optional, Papirus only) gives the folders one of Papirus' colors instead of blue, to match the
  look's accent. It makes a small icon theme of your own, `~/.local/share/icons/Papirus-Dark-orange`, that links to
  Papirus' orange folders and takes everything else from Papirus-Dark, so the system theme stays as it is (no root,
  unlike `papirus-folders`). The colors: adwaita, black, blue, bluegrey, breeze, brown, carmine, cyan, darkcyan,
  deeporange, green, grey, indigo, magenta, nordic, orange, palebrown, paleorange, pink, red, teal, violet, white,
  yaru, yellow. Flatpak apps can't see your own icon themes and keep their default icons.
- `# font = Inter 11` (optional) is the font of GTK and KDE apps; without it they use Noto Sans 11.
- `# wallpaper-at = 06:00 ~/Pictures/Wallpapers/morning.jpg https://...` (optional, one line per time) gives the look a
  wallpaper for each time of day, like macOS's dynamic wallpapers. All of them are downloaded with the look, the one
  for the time is set, and a systemd user timer (`~/.config/systemd/user/look-wallpaper.timer`) runs
  `noctalia-preset tick` at each time and at login. It only switches while one of the look's wallpapers shows, so a
  wallpaper you pick yourself stays. Another look removes the timer.
- `# windows` is the window style. It is written for every compositor you have, into a file its defaults include:
  `~/.config/umbriel/look.toml`, `~/.config/niri/look.kdl`, `~/.config/mango/look.conf` and `~/.config/hypr/look.lua`.
  What you set in your own compositor config still wins.

The active look is linked as `~/.config/noctalia/30-preset.toml`, so it updates with `update`; a look that was renamed
moves to its successor. The palettes are linked into `~/.config/noctalia/palettes`, next to any you save yourself.
Your own looks go in `~/.config/noctalia-presets/NAME.toml` and win over a repo look of the same name. Looks leave your
cursor alone.

## Hotaru icons and dock

An icon set of its own, for any look: every app sits on the same rounded square, folders are yellow with an anthracite
back. It isn't part of the installer; turn it on yourself from the repository:

```bash
bin/hotaru-icons on                 # build and use it; `off` brings your old icons back
bin/hotaru-icons style cream        # colour (default), cream or anthracite squares
bin/hotaru-icons update             # squares for apps you installed since
```

- **colour:** the app's own color fills the square, with a big logo. **cream** and **anthracite:** the same square for
  every app, logos in their own colors.
- It is built on your PC from Colloid, Papirus and the apps' own icons, so it needs both icon themes (Colloid comes with
  the looks golden-hour and comet). The first build also puts numpy into `~/.local/share/hotaru-icons/venv`. The result
  is about 240 MB in `~/.local/share/icons/Hotaru`.
- `extras/hotaru/noctalia.toml` has the matching warm anthracite colors and the flared dock; its first lines say where
  to copy it.
- `extras/hotaru/build.py` is GPL-3.0-or-later, not MIT, because it contains Colloid's folder outline.
