# Development

Plain bash, so it runs on a fresh Minimal Install with nothing extra. Every function is safe to run again; the
installer is re-run by `update`, so it must never overwrite what the user changed.

## Layout

```
get.sh                  the one-line install: checks the system, downloads the project, starts install.sh
install.sh              entry point: the full-screen installer, --plain, --dry-run, --scan
bin/
  update                one command for all updates
  keybinds              list and change keybindings
  noctalia-preset       switch looks, fetch their wallpapers
  monitors              arrange monitors (the installer's Monitors page on its own)
  open-default          start the default browser, file manager or editor (installed to /usr/local/bin)
  dock-watch            laptop panel off while docked, when chosen (installed to /usr/local/bin)
  look-icons            the looks' own icon sets: make, update, on, off (hotaru-icons is its old name)
lib/
  common.sh             logging, ask/ask_once, copy_once/write_once/write_root, choices, state migration
  catalog.sh            the menus: every app, its source, packages and default; vendor repos
  drivers.sh            the driver scanner (reads /sys) and the driver rows
  keybinds.sh           the keybindings table and its translation into each compositor
  monitors.sh           monitors from /sys and their EDID, the layout, and its translation into each compositor
  looks.sh              a look's window style, motion and pointer in each compositor, its icons, its parts for each
                        screen, the palette, sound and picture links, renamed looks
  look_widgets.py       are the widgets Noctalia saved still as the look made them?
  host.sh               installing next to another desktop: what is found, remembered and left alone
  packages.sh           repositories, the base package lists, the dnf transactions, Flatpaks
  apps.sh               apps that install themselves (JetBrains Toolbox, Claude Code, ArtCraft, npm/PyPI tools)
  user.sh               per-user config: compositor stubs, looks, default apps, migration
  system.sh             login screen, snapshots, power, services
  locale.sh, nvidia.sh  language and keyboard; the NVIDIA driver
  tui.sh                the full-screen installer
config/
  keybinds.tsv          the standard keybindings
  umbriel/ hypr/ niri/  compositor defaults (included by the user's own config)
  noctalia/             Noctalia defaults, the looks (presets/), their palettes (palettes/), sounds (sounds/),
                        pictures and fonts (art/) and previews (previews/)
  xdg-desktop-portal/   portal settings per compositor
  ...                   terminals, GTK, MIME defaults, wallpapers, snapper
extras/icons/           what makes the looks' own icon sets, one style file for each
extras/looks/           what makes their pointers, sounds and small fonts
tests/                  unit tests (test_*.sh) and CI-only container checks
docs/                   these guides; superpowers/ has the designs and plans of larger changes
```

## Conventions

- `copy_once`/`write_once` for files that become the user's; `write_root` for system files the installer owns;
  `ask_once` for questions, so a "no" is remembered. A one-time migration writes a marker in the state folder.
- The user's config files only include the repo defaults, so defaults can change without touching them.
- Nothing is removed that the user may have added: `remove_replaced_apps` skips when dnf would remove anything else,
  and unticking an app never uninstalls it.
- Stable before nightly: Fedora and RPM Fusion, then Terra (restricted with `includepkgs`), then vendor repos, COPR
  only for Hyprland, Flathub only without an RPM.
- Comments say why, in plain words, for someone reading the file later.

## Adding things

| To add | Where |
|---|---|
| An app | one line in `CATALOG` in `lib/catalog.sh` (see [Software](software.md)) |
| A "recommended" label | the app's id and the reason in `RECOMMENDED` in `lib/catalog.sh`; keep it to what really fits Noctalia better |
| A menu | `CATEGORIES` in `lib/catalog.sh`; the installer builds its pages from it |
| A driver | a row in `DRIVERS` and a match in `hw_scan` (`lib/drivers.sh`) |
| A keybinding | a row in `config/keybinds.tsv`; a new window action needs a case in each `kb_*_action` |
| A look | `config/noctalia/presets/NAME.toml` with `# wallpaper =`, `# source =`, `# icons =`, `# windows =` and `# colors =` lines (more in [Looks](looks.md#how-a-look-is-made)); its own palette in `config/noctalia/palettes/`; a screenshot in `docs/screenshots/looks/NAME.jpg`, then `tests/look_previews.sh` for the installer's preview |
| A compositor | a `desktop` row in the catalog, defaults in `config/NAME/`, a stub and portal file in `setup_compositors`, generators in `lib/keybinds.sh`, `lib/monitors.sh` and `lib/looks.sh`, its session in `session_name`, its panel command in `bin/dock-watch` |

## Tests and CI

```bash
bash tests/run.sh                                     # every unit test
shellcheck get.sh install.sh bin/* lib/*.sh tests/*.sh tests/vm/*.sh config/umbriel/scripts/*   # lint, as CI does
./install.sh --dry-run                                # what an install would do
```

The unit tests run without a Fedora machine: the TUI is rendered into a buffer at a fixed size, the driver scanner
runs on made-up hardware, package lists and generators are checked against the catalog.

CI (GitHub Actions) runs three jobs:

| Job | Checks |
|---|---|
| lint-and-test | shellcheck and every unit test |
| packages | in a Fedora 45 container with the real repos: every package of every menu and driver exists, every Flatpak, npm and PyPI package exists; the default install pulls in no other desktop, the fallbacks no other login manager |
| compositors | installs Umbriel, Hyprland and niri and has each validate the config, keybindings and monitor layout the installer writes |

GitHub's lint-and-test machine is Ubuntu 26.04, without Papirus, Colloid or python3-cairo. Its shellcheck is stricter than some, and any
note fails the job.

To run a container check locally: `podman run --rm -v "$PWD":/repo:ro,Z fedora:45 bash -c 'cp -r /repo /work && cd /work && bash tests/compositors.sh'`.

## Testing in a virtual machine

`tests/vm/vm.sh` makes a Fedora 45 Minimal Install to try the installer for real; `tests/vm/vm.sh deps` prints what it needs,
the top of the file lists its commands. `reset` goes back to the clean system in a moment. Before a release:

| Test | What to look at |
|---|---|
| `update` from the last release | the look, its wallpaper, your keybindings, the monitor layout and the chosen apps stay |
| New on the Minimal Install | login screen, desktop, lock and unlock, `systemctl --failed` is empty |
| New next to GNOME, and next to KDE Plasma | their settings are the same before and after; both desktops can be picked at login |
| Every look, once each | icons, pointer, font, wallpaper, sounds |
| A driver built on the PC, with Secure Boot (on in this VM) | `modprobe` works after the key is confirmed on the blue screen |

For GNOME and KDE, copy the clean disk as an overlay and add the desktop with `dnf group install`. Two things that are the
VM's and not ours:

- Its 3D graphics sometimes scramble the wallpaper right after a look change.
- Started as a systemd service, the installer reports "Stopped at line" without a reason. Run it in a terminal or tmux.

NVIDIA can only be tested on a PC with such a card.

## Names that stay

The project was called fedora-noctalia-setup before 1.2. These keep that name, or existing installs lose something:

- the folders in `~/.config`, `~/.local/state`, `~/.cache` and `~/.local/share/fonts`, and the files the installer writes in
  `/etc`; `tests/test_docs.sh` checks that the old name is nowhere else;
- the lines that recognize files written before the rename (`grep` for "Written by" in `lib/looks.sh`);
- `OLD_TARGET` in `get.sh` and `new_address` in `lib/common.sh`, which look after older downloads.

A look that goes gets a line in `LOOK_RENAMED` (`lib/looks.sh`), its wallpaper in `LOOK_OLD_WALLPAPERS` and its widgets in
`LOOK_OLD_WIDGETS`, so whoever uses it moves to another look.

Don't rewrite the history of `main`: `update` only fast-forwards, so every install would need the install command again. It
happened once, on 26 December 2026; `new_history` in `get.sh` is there for downloads from before.

## Making a release

`main` is what everyone gets, with the install command and with `update`; a release marks a tested state of it.

1. Test as above, push to `main` and wait for CI.
2. Is something shown in a picture different now? `docs/screenshots/`, and `.github/social-preview.jpg`, which is uploaded by
   hand under Settings > General.
3. Write the notes for users: the install command, what changed, what they have to do, what isn't tested.
4. `gh release create v1.3 --target main --title "..." --notes-file notes.md`
