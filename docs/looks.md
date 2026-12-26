# Looks

A look styles the whole desktop: the palette (bar, panels, terminals, GTK and KDE apps, Luciole, Firefox), the font,
the corners and depth of the shell, the bar and its widgets, the panels, the desktop widgets, the lock screen, the
window style of your compositor (corners, borders, gaps, shadow, blur) and the icon theme. A look can also bring its own
icons, pointer, sounds, window motion and lock screen; `hotaru`, `hanami`, `mocha`, `hearth`, `golden-hour`,
`glass` and `graphite` do.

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
| `glass` | frosted glass; the default look | dark | Red Hat Display and Text | floating glass bar and dock; a big clock, glass cards with the month and the music; a glass card on the lock screen | forest gorge with waterfalls |
| `terminal` | sharp mono, pure black, square | dark | JetBrains Mono | plain text bar | flat-art ridges with a red sun |
| `neon` | retro synthwave with a pink glow | dark | Overpass | vertical neon capsules on the left | neon mountains and a glowing waterfall |
| `orchard` | the macOS layout | light | Inter | translucent top bar: workspaces, clock centered; a frosted dock | layered teal and orange waves |
| `orchard-deepsea` | orchard after dark, deep teal glass | dark | Inter | translucent top bar: workspaces, clock centered; a frosted dock | orchard's waves as a teal duotone |
| `graphite` | macOS dark mode: graphite greys, the system blue | dark | Inter | translucent menu bar: workspaces and the window's title on the left, date and time on the right; a frosted dock that slides away for windows; a column of cards with a clock with hands, the weather, the month and the music; a big clock on the lock screen | a grey sand dune under a thin moon |
| `golden-hour` | macOS at sunset: warm darks, sky blue | dark | Inter | frosted top bar: workspaces, clock centered; a dock that hides like macOS's once windows are open; cards with a clock with hands, the weather and the music; a big thin clock on the lock screen | anime landscapes that follow the time of day: morning, day, sunset, night |
| `comet` | a comet over a summer night: navy, ice cyan, violet | dark | Inter | golden-hour's: frosted top bar, a dock that hides like macOS's, a big thin clock on the lock screen | anime night sky with a comet |
| `hotaru` | fireflies: warm anthracite, yellow accent | dark | Alegreya Sans, Marcellus clock | solid top bar, date and time in the middle; a dock that curves out of the screen edge; a big clock behind the samurai's hat | key art of the game Beast of Reincarnation |
| `penguin` | GNOME | dark | Adwaita Sans | dark top bar, workspace pills, clock centered | GNOME's own "Adwaita" (dark) |
| `mocha` | Catppuccin Mocha: mauve, pink, dark blue | dark | Nunito | floating islands, each module its own color, and a dock; the hours over the minutes in mauve and pink; a card on the lock screen | painted boat under pink clouds |
| `hearth` | a pixel-art game in Gruvbox | dark | Jersey 15 | bottom bar of colored blocks with a dock on it; framed cards with the time, gauges for processor, memory and temperature, and the music; "> Continue" on the lock screen | orange pixel-art city |
| `hanami` | soft pastel anime under cherry blossoms | light | Comfortaa | short pill bar with a blossom for each workspace, a round dock; one card with a greeting, the time and the weather; the lock screen is a big blossom | village under cherry trees |
| `yoru` | anime at night | dark | Noto Serif CJK JP clock | see-through bottom bar; night light on | Tokyo under the Milky Way |

Screenshots of every look, from a real install: [README](../README.md#looks), full size in
[screenshots/looks](screenshots/looks).

With windows open:

<table>
<tr>
<td width="50%"><img src="screenshots/mocha-in-use.jpg" alt="The mocha look with a folder and the launcher open"><br><sub><code>mocha</code>: its folders, app icons and the launcher</sub></td>
<td width="50%"><img src="screenshots/glass-in-use.jpg" alt="The glass look with a folder and the launcher open"><br><sub><code>glass</code>: its folders, app icons and the launcher</sub></td>
</tr>
<tr>
<td width="50%"><img src="screenshots/hanami-in-use.jpg" alt="The hanami look with a folder and the launcher open"><br><sub><code>hanami</code>: its folders, app icons and the launcher</sub></td>
<td width="50%"><img src="screenshots/terminal-in-use.jpg" alt="The terminal look with btop and fastfetch"><br><sub><code>terminal</code> with btop and fastfetch</sub></td>
</tr>
</table>

The looks' weather widgets (graphite, golden-hour, hanami and others) need to know where you are: set your town in Noctalia's settings
under Location. Until then they say "No location", cut short on the small cards.

`material` is the one look that takes its colors from the wallpaper (Material's Tonal Spot stays readable with any
picture). The others have their own hand-made palette in `config/noctalia/palettes`, mocha's with Catppuccin's official
colors, hearth's with Gruvbox'. A light look also switches GTK apps to the light theme.

Only glass's wallpaper is downloaded during the install; graphite's is in the repo, every other look fetches its wallpaper into
`~/Pictures/Wallpapers` the first time you pick it. The wallpapers belong to their artists and photographers; penguin's
is GNOME's, hearth's comes from the Gruvbox wallpaper collection.

hotaru's wallpaper is key art from *Beast of Reincarnation*, ©2026 GAME FREAK inc. All rights reserved. Published by
Fictions, Inc. It isn't in this repository: your PC downloads it from the PlayStation Store's server. The hat in front of
the clock is cut out of it on your PC too, on the desktop and the lock screen, for every screen: when you pick the look,
and at login for monitors that are new since. For one you plug in while logged in, `noctalia-preset screens` does it at
once. If you moved or changed the look's widgets, they stay as you left them; `noctalia-preset hotaru` starts over, with
every screen. The screenshot shows a stand-in picture.

hanami's blossoms are two tiny fonts of our own: in one every number is the same flower (the bar's workspaces), in the other
1 to 7 are seven petals, one filled for each day of the week so far (the lock screen). Noctalia reads fonts at its start, so
after an update they show from the next login on, and so do mocha's Nunito and
hearth's Jersey 15.

The widget positions are made for a 1920x1080 screen; move them with Noctalia's Settings → Desktop → Toggle Editor.
Those of hanami, mocha, hearth, golden-hour, glass and graphite grow and shrink with the screen.

When an update changes a look's widgets, you get the new ones at the next login, as long as you left the old ones as they were.
If you changed some, all of yours stay; `noctalia-preset NAME` brings the look's own.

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

- `# source` is downloaded the first time; `art/LOOK/FILE` is a picture of the repo's own, from `config/noctalia`;
  `fedora-night` (or `fedora-day`) makes the wallpaper from the installed
  Fedora release's own one (needs the `fNN-backgrounds-base` package).
- `# tone = #02080b #4fb0bd` (optional) turns the wallpaper into a duotone from the dark to the light color after
  it is downloaded, so one picture can serve two looks (`orchard-deepsea` uses orchard's). Needs ImageMagick.
- `# icons` is the icon theme of GTK and KDE apps: Papirus (from Fedora) or Colloid (comet's: rounded app icons
  and sky-blue folders). The installer gets Colloid from its GitHub repository at a pinned tag and builds it into
  `~/.local/share/icons` with Colloid's own script (no root). If a look's icon theme isn't installed, it shows
  Papirus-Dark. `Hotaru`, `Hanami`, `Mocha`, `Hearth`, `GoldenHour`, `Glass` and `Graphite` are the sets below, made on your PC when a look first needs them.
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
- `# credit = TEXT` (optional) names the owner of the wallpaper; it is shown when the picture is downloaded.
- `# front = WIDGET 3840x2160 LEFT,TOP,WIDTH,HEIGHT X,Y X,Y...` (optional) puts the desktop clock WIDGET behind something
  in the wallpaper. In pixels of the wallpaper: its size, where the clock goes, then the outline of what stands in front.
  `noctalia-preset` cuts it out (needs ImageMagick) and writes both for each screen into
  `~/.config/noctalia/31-look-front.toml`. The clock in the preset is the one for when that isn't possible.
- `# front-lock = WIDGET` (optional) puts the lock screen's clock WIDGET behind the same outline, and `# login = pill` makes
  the login box one slim field at the bottom of each lock screen. They are in the same file. `# login = pill 960,599 484x72`
  puts its middle at that place of a 1920x1080 screen, in that size and without a background, for a card the look draws. Set the lock screen's
  `tint_intensity` to 0 with it: a tint colors the wallpaper but not the cutout.
- `# fit = screen` (optional) makes the look's desktop and lock screen widgets for every screen, bigger or smaller with it.
  They keep their distance to the side they are near, and a widget that touches one before it, or is less than 20 pixels
  away, moves with that one, so a card, a clock in two parts or a row of cards stays together. One that would run into another
  on a narrow screen goes below it. Place them for 1920x1080. A sticker's picture goes in
  `config/noctalia/art/NAME`, which is linked as `~/.config/noctalia/art/NAME`; small fonts (`.ttf`) there are linked too.
- `# cursor = Hotaru-pointer` (optional) is the pointer, for the compositors and for GTK and KDE apps. Without it a look
  shows Classic Pointer in Umbriel and niri (what your own config sets wins) and leaves Hyprland's and your apps' pointer
  alone; the one you had before a look with its own comes back with the next look. Any pointer theme installed in
  `~/.local/share/icons` works.
- `# motion = popin 92 220` (optional) is how windows open and close: `popin`, `slide` or `fade`, from 92 % of their size,
  in 220 ms (closing takes two thirds of that). niri uses the time only. Without it the compositor's own motion stays.
- `sound_theme` in the look's `[audio]` table names its sounds. The themes are in `config/noctalia/sounds`, linked into
  `~/.local/share/sounds`; Noctalia plays five: a notification, the volume, plugging in and out, a screenshot.
- `# windows` is the window style. It is written for every compositor you have, into a file its defaults include:
  `~/.config/umbriel/look.toml`, `~/.config/niri/look.kdl` and `~/.config/hypr/look.lua`.
  What you set in your own compositor config still wins.

The active look is linked as `~/.config/noctalia/30-preset.toml`, so it updates with `update`; a look that was renamed
moves to its successor. The palettes are linked into `~/.config/noctalia/palettes`, next to any you save yourself.
Your own looks go in `~/.config/noctalia-presets/NAME.toml` and win over a repo look of the same name.

## The looks' own icons

`Hotaru`, `Hanami`, `Mocha`, `Hearth`, `GoldenHour`, `Glass` and `Graphite` are icon sets of our own. Picking the look makes them on your PC, once, in about half a minute;
`update` adds icons for apps you installed since.

- **Hotaru:** every app on the same rounded square in the app's own color with a big logo, yellow folders with an anthracite
  back. It has two more styles, **cream** and **anthracite**: the same square for every app, logos in their own colors.
- **Hanami:** the apps' logos on round white-pink tiles, pink folders with a cherry blossom.
- **Mocha:** the apps' logos in Catppuccin's colors on dark rounded tiles, mauve folders.
- **Hearth:** cream logos on tiles in Gruvbox' colors, yellow folders.
- **GoldenHour:** the apps' logos in their real colors on warm white tiles, sky-blue folders.
- **Graphite:** the apps' logos in their real colors on near-black tiles, blue folders.
- **Glass:** white logos on see-through tiles in each app's color, folders of glass.

They go with any other look too:

```bash
bin/look-icons Hanami on              # use them with the look you have; `off` brings your old icons back
bin/look-icons Hanami update          # icons for new apps right away
bin/look-icons Hotaru style cream     # colour (default), cream or anthracite squares
```

- They are made from Colloid, Papirus and the apps' own icons; the installer gets both icon themes and the Python packages
  for it. Each takes 100 to 250 MB in `~/.local/share/icons`. If that fails, the look shows Colloid.
- `extras/icons` is GPL-3.0-or-later, not MIT, because it contains Colloid's folder outline. A new set is one more file
  there, next to `mocha.py`.

The looks' pointers (`extras/looks/pointer.py`) are drawn on your PC as well, in a moment. The sounds are small files made
with `extras/looks/sounds.py`: a wind bell and struck wood for hotaru, plucked strings and water drops for hanami, a soft electric
piano and a coffee cup for mocha, an old handheld game for hearth, a thumb piano for golden-hour, wine glasses for glass, a steel tongue drum for graphite. The
blossom fonts come from `extras/looks/fonts.py`. All of these are MIT like the rest.
