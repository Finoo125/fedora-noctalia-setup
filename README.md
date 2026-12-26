<div align="center">

# fedora-noctalia-setup

### A beautiful tiling desktop for Fedora, with one command.

A friendly installer and 17 looks, for a fresh Fedora or next to your GNOME or KDE.

[![CI](https://github.com/Finoo125/fedora-noctalia-setup/actions/workflows/ci.yml/badge.svg)](https://github.com/Finoo125/fedora-noctalia-setup/actions/workflows/ci.yml)
![Fedora 45](https://img.shields.io/badge/Fedora-45-51a2da?logo=fedora&logoColor=white)
![Wayland](https://img.shields.io/badge/Wayland-Umbriel%20·%20Hyprland%20·%20niri-8a6dd6)
![License: MIT](https://img.shields.io/badge/license-MIT-e6b450)

**[Install](#install)** · **[Looks](#looks)** · **[First steps](#first-steps)** · **[Questions](#questions)** · **[Docs](docs/README.md)**

<img src="docs/screenshots/looks.webp" alt="The same desktop in eight of its looks, one after the other: mocha, graphite, hanami, hearth, golden-hour, glass, comet and terminal" width="100%">

</div>

## Install

You need **Fedora 45** and an internet connection. Open a terminal and run this as your normal user:

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/Finoo125/fedora-noctalia-setup/main/get.sh)
```

It downloads the project (and git, if you don't have it) and opens the installer. **Nothing else changes until you press
_Install now_**, and before that you see everything it will add, set up and remove.

| Where you start | What to do | What you get |
|---|---|---|
| **You use GNOME or KDE** and want to try tiling | Run the command, choose **Quick install** | A second desktop to pick on the login screen. Yours keeps its login screen, look and apps. |
| **A fresh, minimal Fedora** | [Install Fedora's minimal system](docs/installer.md#before-you-start), then run the command | The complete desktop: apps, drivers, login screen and snapshots. |

<details>
<summary><b>Rather look first, or do it by hand?</b></summary>

<br>

Read [`get.sh`](get.sh), or download the project yourself:

```bash
sudo dnf install -y git
git clone https://github.com/Finoo125/fedora-noctalia-setup ~/.local/share/fedora-noctalia-setup
~/.local/share/fedora-noctalia-setup/install.sh --dry-run   # shows what it would do
~/.local/share/fedora-noctalia-setup/install.sh             # opens the installer
```

</details>

<table>
<tr>
<td width="50%"><img src="docs/screenshots/installer-menus.jpg" alt="The installer's browser menu: a list to tick, where each app comes from, and the default"></td>
<td width="50%"><img src="docs/screenshots/installer-looks.jpg" alt="The installer's Look page: a list of looks with their colors, and a preview drawn in the terminal"></td>
</tr>
<tr>
<td align="center"><sub>Tick the apps you want, with the keyboard or the mouse</sub></td>
<td align="center"><sub>See a look before you choose it</sub></td>
</tr>
</table>

## Why you might like it

- **Windows arrange themselves.** Open an app and it takes its place; move around with the keyboard or the mouse.
  Choose [Umbriel, Hyprland or niri](docs/compositors.md), all with the same shortcuts.
- **Everything matches.** A [look](docs/looks.md) changes the bar, launcher, lock screen, wallpaper, windows and
  icons together, and your terminal and apps follow its colors.
- **It is still plain Fedora.** [Apps](docs/software.md) come as normal packages from Fedora, RPM Fusion and Terra. A
  hardware scan offers the [drivers](docs/drivers.md) your PC needs.
- **You can go back.** Btrfs [snapshots](docs/everyday.md#snapshots-and-backups) before and after every update, and one
  command, `update`, for everything.

The desktop itself is [Noctalia](https://github.com/noctalia-dev): bar, launcher, control center, notifications and lock
screen in one. This project installs it and sets it up.

## Looks

Pick one in the installer and switch any time, for example `noctalia-preset hanami`.

<table>
<tr>
<td width="33%" align="center"><a href="docs/screenshots/looks/glass.jpg"><img src="docs/screenshots/looks/glass.jpg" alt="glass look"></a><br><b><code>glass</code></b> (default)<br><sub>frosted glass over a waterfall</sub></td>
<td width="33%" align="center"><a href="docs/screenshots/looks/mocha.jpg"><img src="docs/screenshots/looks/mocha.jpg" alt="mocha look"></a><br><b><code>mocha</code></b><br><sub>Catppuccin, with its own icons, pointer and sounds</sub></td>
<td width="33%" align="center"><a href="docs/screenshots/looks/graphite.jpg"><img src="docs/screenshots/looks/graphite.jpg" alt="graphite look"></a><br><b><code>graphite</code></b><br><sub>macOS in dark mode: dark app icons, a column of widgets</sub></td>
</tr>
<tr>
<td width="33%" align="center"><a href="docs/screenshots/looks/golden-hour.jpg"><img src="docs/screenshots/looks/golden-hour.jpg" alt="golden-hour look"></a><br><b><code>golden-hour</code></b><br><sub>macOS at sunset; the wallpaper follows the day</sub></td>
<td width="33%" align="center"><a href="docs/screenshots/looks/hanami.jpg"><img src="docs/screenshots/looks/hanami.jpg" alt="hanami look"></a><br><b><code>hanami</code></b><br><sub>cherry blossoms, with its own icons, pointer and sounds</sub></td>
<td width="33%" align="center"><a href="docs/screenshots/looks/hearth.jpg"><img src="docs/screenshots/looks/hearth.jpg" alt="hearth look"></a><br><b><code>hearth</code></b><br><sub>Gruvbox as a pixel-art game, with its own icons and pointer</sub></td>
</tr>
</table>

<details>
<summary><b>Show the other eleven looks</b>: macOS by day, retro neon, GNOME, Material You, anime nights and more</summary>

<br>

<table>
<tr>
<td width="33%" align="center"><a href="docs/screenshots/looks/studio.jpg"><img src="docs/screenshots/looks/studio.jpg" alt="studio look"></a><br><b><code>studio</code></b><br><sub>quiet minimal, close to macOS</sub></td>
<td width="33%" align="center"><a href="docs/screenshots/looks/material.jpg"><img src="docs/screenshots/looks/material.jpg" alt="material look"></a><br><b><code>material</code></b><br><sub>Material You, colors from any wallpaper</sub></td>
<td width="33%" align="center"><a href="docs/screenshots/looks/terminal.jpg"><img src="docs/screenshots/looks/terminal.jpg" alt="terminal look"></a><br><b><code>terminal</code></b><br><sub>sharp mono, pure black, one red accent</sub></td>
</tr>
<tr>
<td width="33%" align="center"><a href="docs/screenshots/looks/orchard.jpg"><img src="docs/screenshots/looks/orchard.jpg" alt="orchard look"></a><br><b><code>orchard</code></b><br><sub>the macOS layout: menu bar, dock, widgets</sub></td>
<td width="33%" align="center"><a href="docs/screenshots/looks/penguin.jpg"><img src="docs/screenshots/looks/penguin.jpg" alt="penguin look"></a><br><b><code>penguin</code></b><br><sub>GNOME, with GNOME's own wallpaper</sub></td>
<td width="33%" align="center"><a href="docs/screenshots/looks/yoru.jpg"><img src="docs/screenshots/looks/yoru.jpg" alt="yoru look"></a><br><b><code>yoru</code></b><br><sub>anime night over Tokyo</sub></td>
</tr>
<tr>
<td width="33%" align="center"><a href="docs/screenshots/looks/orchard-deepsea.jpg"><img src="docs/screenshots/looks/orchard-deepsea.jpg" alt="orchard-deepsea look"></a><br><b><code>orchard-deepsea</code></b><br><sub>orchard after dark, in deep teal glass</sub></td>
<td width="33%" align="center"><a href="docs/screenshots/looks/neon.jpg"><img src="docs/screenshots/looks/neon.jpg" alt="neon look"></a><br><b><code>neon</code></b><br><sub>retro synthwave, vertical neon bar</sub></td>
<td width="33%" align="center"><a href="docs/screenshots/looks/daylight.jpg"><img src="docs/screenshots/looks/daylight.jpg" alt="daylight look"></a><br><b><code>daylight</code></b><br><sub>bright, a serif clock on Mount Fuji</sub></td>
</tr>
<tr>
<td width="33%" align="center"><a href="docs/screenshots/looks/comet.jpg"><img src="docs/screenshots/looks/comet.jpg" alt="comet look"></a><br><b><code>comet</code></b><br><sub>a comet at night: navy, ice cyan, violet</sub></td>
<td width="33%" align="center"><a href="docs/screenshots/looks/hotaru.jpg"><img src="docs/screenshots/looks/hotaru.jpg" alt="hotaru look"></a><br><b><code>hotaru</code></b><br><sub>warm anthracite, firefly yellow, a clock behind a samurai's hat (the picture is a stand-in)</sub></td>
</tr>
</table>

</details>

## First steps

Umbriel shows all shortcuts at your first login. These are enough to start:

| Keys | What they do |
|---|---|
| **Super + Space** | Launcher: apps, files, emoji, sums |
| **Super + Return** | Terminal |
| **Super + E** / **Super + W** | Files / browser |
| **Super + arrow keys** | Go to the window on that side; with **Shift**, move the window there |
| **Super + 1** … **5** | Switch desks; with **Shift**, take the window along |
| **Super + X** | Wi-Fi, Bluetooth, sound, night light |
| **Super + Q** | Close the window |

And in a terminal:

| Command | What it does |
|---|---|
| `update` | Updates packages, Flatpaks, firmware, drivers and this setup, in one go |
| `noctalia-preset` | Lists the looks and switches between them |
| `keybinds` | Lists the [shortcuts](docs/keybindings.md) and changes them |
| `monitors` | Arranges your [monitors](docs/monitors.md) |

## Questions

<details>
<summary><b>Will it break my GNOME or KDE?</b></summary>
<br>

It is made not to. It installs next to them, removes none of your apps and leaves their settings and login screen as they
are, unless you tick otherwise. We test this in a virtual machine with both.
[How it works next to another desktop](docs/installer.md#next-to-gnome-kde-or-another-desktop)

</details>
<details>
<summary><b>How do I get back to my old desktop?</b></summary>
<br>

Log out and pick it on the login screen. An uninstaller doesn't exist yet: the packages stay until you remove them with
`dnf`.

</details>
<details>
<summary><b>How long does it take?</b></summary>
<br>

In our virtual machine, about 3 minutes next to GNOME or KDE and 10 minutes for the full desktop on a fresh Fedora. Most of
it is downloading, so on a slower connection plan 20 minutes or more.

</details>
<details>
<summary><b>Does it work with NVIDIA?</b></summary>
<br>

The installer offers RPM Fusion's driver for GTX 16, RTX 20 and newer cards, with help for Secure Boot. It hasn't been
tested on real NVIDIA hardware yet, so [tell us how it went](https://github.com/Finoo125/fedora-noctalia-setup/issues).
[Drivers](docs/drivers.md#nvidia)

</details>
<details>
<summary><b>Which Fedora do I need?</b></summary>
<br>

Fedora 45 or newer: Workstation, the KDE edition, a spin or the minimal install. Fedora 44 and the Atomic editions
(Silverblue, Kinoite) don't work.

</details>
<details>
<summary><b>What if something fails?</b></summary>
<br>

One app that can't be downloaded doesn't stop the install. The last page lists it with a **Try again** button.
[If something breaks](docs/troubleshooting.md)

</details>

## Take part

A bug, an idea for a look, an app that is missing? [Open an issue](https://github.com/Finoo125/fedora-noctalia-setup/issues/new/choose),
or read [how to contribute](.github/CONTRIBUTING.md). If you like the project, a star helps others find it.

Thanks to [Noctalia](https://github.com/noctalia-dev), [Terra](https://terrapkg.com),
[RPM Fusion](https://rpmfusion.org), [Hyprland](https://hypr.land), [niri](https://github.com/YaLTeR/niri) and
[everyone else this is built on](docs/credits.md).

**License:** MIT, except `extras/icons` (GPL-3.0-or-later, because it contains an outline from the Colloid icon
theme) and hearth's font (SIL Open Font License). Downloaded wallpapers belong to their authors.
