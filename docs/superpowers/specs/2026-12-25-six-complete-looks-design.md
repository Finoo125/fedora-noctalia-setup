# Six complete looks

Status: approved 2026-12-25 (design and mockups). Order: hotaru first, as the model for the other five.

## Why

The 17 looks differ mostly in colours and wallpaper: 13 of them share the Papirus icons, five share one layout, none
sets a pointer, sounds or window motion. Fewer looks that each change everything feel like themes of their own.

## Goals

- Six looks: **hotaru**, **hanami**, **mocha** (Catppuccin), **hearth** (Gruvbox), **golden-hour** (macOS-like, the
  wallpaper follows the time of day) and **glass** (the default).
- Each has its own icon set, folders, pointer, lock screen, sounds, window motion and terminal colours.
- `noctalia-preset NAME`, or the installer's Look page, switches all of it. Nothing to build by hand.
- Icon sets stay calm: the apps' real logos on a shape and in colours that suit the look.
- An active look that is removed moves to the closest of the six (`LOOK_RENAMED`).

## Not goals

- No desktops other than Umbriel, Hyprland and niri, no Fedora before 45.
- No new exotic looks; neon and terminal were turned down.
- Window effects need not be equal everywhere: Umbriel gets the full motion, Hyprland and niri what they can do.

## Constraints

- Every function is safe to run again; what the user changed is not overwritten. A compositor setting in the user's own
  config wins over the look.
- Next to another desktop, icons, pointer and GTK settings only change when the look is shared (`look_shared`).
- A failed download or build only warns, and the look shows the next best thing (Colloid, Papirus, Classic Pointer,
  the standard sounds).
- hotaru's wallpaper and anything cut from it never enter the repository.
- The other looks keep working unchanged until they are replaced; the count stays 17 until then.

## Approaches

1. **Header lines plus generators on the user's PC (chosen).** A look names its icons, pointer and motion on `# key =`
   lines, as it does today; scripts in `extras/` make what no package has. Extends what exists, and icons cover the apps
   each user really has. Costs about half a minute and 240 MB per icon set.
2. Ready-made packs, downloaded. Faster to install, but fixed to the apps someone drew, hundreds of MB to host, and the
   trademark and licence questions of redistributing logos.
3. Existing third-party themes (Tela, Bibata...). Least work, but the looks would again be made of the same parts as
   everyone else's.

## What a complete look sets

| Part | Where | New? |
|---|---|---|
| palette, bar, dock, panels, widgets, terminal colours | the preset and its palette | no |
| icons and folders | `# icons = NAME`; built on the PC when the installer or `noctalia-preset` first needs them, squares for new apps on `update` | built automatically |
| pointer | `# cursor = NAME`; without it Classic Pointer | yes |
| sounds | `sound_theme` in the preset; themes ship in `config/noctalia/sounds`, linked like the palettes | yes |
| window motion | `# motion = STYLE SCALE MS` | yes |
| lock screen | the preset; `# front-lock` puts its clock behind the wallpaper's figure too, `# login = pill` slims the login box | yes |

## hotaru

- **Icons:** the Hotaru set, unchanged, but built for the user. Needs numpy, Pillow, GObject and cairo from Fedora
  instead of a pip environment.
- **Pointer:** firefly yellow `#f7d775` with an anthracite `#1e1d1b` outline; the text pointer yellow; busy is a ring,
  `#57534a` with a yellow quarter that turns.
- **Lock screen:** clock behind the hat as on the desktop, date above, a slim login pill at the bottom, no tint (a tint
  colours the wallpaper but not the cutout).
- **Sounds:** short and soft: a small wind bell for notifications, a wooden tick for the volume, two rising or falling
  notes for the charger, a wooden clap for screenshots. Synthesised by us, so no licence questions.
- **Motion:** windows grow in from 92 % in 220 ms.
- **First login:** the installer runs before any screen is known, so the hat pieces are made at the first login and
  again when the screens differ, without running a command.

## Left to the builder

Exact pointer shapes beyond the three in the mockup, the sound design, file formats, how the parts are tested.
