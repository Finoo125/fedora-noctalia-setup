<div align="center">

# Noctalia Starter for Fedora

### Your first start with Noctalia: a complete, beautiful tiling desktop in one command.

A friendly installer and seven looks, for a fresh Fedora or next to your GNOME or KDE.

[![CI](https://github.com/Finoo125/noctalia-starter-fedora/actions/workflows/ci.yml/badge.svg)](https://github.com/Finoo125/noctalia-starter-fedora/actions/workflows/ci.yml)
![Fedora 45](https://img.shields.io/badge/Fedora-45-51a2da?logo=fedora&logoColor=white)
![Wayland](https://img.shields.io/badge/Wayland-Umbriel%20·%20Hyprland%20·%20niri-8a6dd6)
![License: MIT](https://img.shields.io/badge/license-MIT-e6b450)

**[Install](#install)** · **[Looks](#looks)** · **[First steps](#first-steps)** · **[Questions](#questions)** · **[Docs](docs/README.md)**

<img src="docs/screenshots/looks.webp" alt="The same desktop in six of its looks, one after the other: mocha, graphite, hanami, hearth, golden-hour and glass" width="100%">

</div>

## Install

You need **Fedora 45** and an internet connection. Open a terminal and run this as your normal user:

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/Finoo125/noctalia-starter-fedora/main/get.sh)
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
git clone https://github.com/Finoo125/noctalia-starter-fedora ~/.local/share/noctalia-starter-fedora
~/.local/share/noctalia-starter-fedora/install.sh --dry-run   # shows what it would do
~/.local/share/noctalia-starter-fedora/install.sh             # opens the installer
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
screen in one. Noctalia Starter installs it and sets it up. It is a community project, not made by the Noctalia or Fedora
teams.

> **Recommended:** [Umbriel](docs/compositors.md) as the compositor, [Luciole](docs/software.md#the-menus) as the file manager
> and Noctalia's login screen. All three are made by Noctalia's own team, so they fit it best. On a fresh Fedora you get them
> by default; next to GNOME or KDE your login screen stays unless you tick Noctalia's.

## Looks

Each of the seven is a whole desktop, not just a wallpaper: its own icons, mouse pointer, sounds, bar, dock, cards and
lock screen, and apps in its colors. Pick one in the installer and switch any time, for example `noctalia-preset hanami`.

<table>
<tr>
<td width="33%" align="center" valign="top"><a href="docs/screenshots/looks/glass.jpg"><img src="docs/screenshots/looks/glass.jpg" alt="glass look"></a><br><b><code>glass</code></b> (default)<br><sub>frosted glass over a waterfall</sub></td>
<td width="33%" align="center" valign="top"><a href="docs/screenshots/looks/mocha.jpg"><img src="docs/screenshots/looks/mocha.jpg" alt="mocha look"></a><br><b><code>mocha</code></b><br><sub>Catppuccin, calm and round</sub></td>
<td width="33%" align="center" valign="top"><a href="docs/screenshots/looks/graphite.jpg"><img src="docs/screenshots/looks/graphite.jpg" alt="graphite look"></a><br><b><code>graphite</code></b><br><sub>macOS in dark mode: dark app icons, a column of widgets</sub></td>
</tr>
<tr>
<td width="33%" align="center" valign="top"><a href="docs/screenshots/looks/golden-hour.jpg"><img src="docs/screenshots/looks/golden-hour.jpg" alt="golden-hour look"></a><br><b><code>golden-hour</code></b><br><sub>macOS at sunset; the wallpaper follows the day</sub></td>
<td width="33%" align="center" valign="top"><a href="docs/screenshots/looks/hanami.jpg"><img src="docs/screenshots/looks/hanami.jpg" alt="hanami look"></a><br><b><code>hanami</code></b><br><sub>cherry blossoms, light and pastel</sub></td>
<td width="33%" align="center" valign="top"><a href="docs/screenshots/looks/hearth.jpg"><img src="docs/screenshots/looks/hearth.jpg" alt="hearth look"></a><br><b><code>hearth</code></b><br><sub>Gruvbox as a pixel-art game</sub></td>
</tr>
<tr>
<td width="33%" align="center" valign="top"><a href="docs/screenshots/looks/hotaru.jpg"><img src="docs/screenshots/looks/hotaru.jpg" alt="hotaru look"></a><br><b><code>hotaru</code></b><br><sub>warm anthracite, firefly yellow, a clock behind a samurai's hat (this wallpaper is a stand-in)</sub></td>
<td width="33%" align="center" valign="top"><a href="docs/screenshots/mocha-in-use.jpg"><img src="docs/screenshots/mocha-in-use.jpg" alt="mocha with a folder and the launcher open"></a><br><b>In use:</b> <code>mocha</code><br><sub>folders, app icons and the launcher match</sub></td>
<td width="33%" align="center" valign="top"><a href="docs/screenshots/hanami-in-use.jpg"><img src="docs/screenshots/hanami-in-use.jpg" alt="hanami with a folder and the launcher open"></a><br><b>In use:</b> <code>hanami</code><br><sub>the light one, down to the folders</sub></td>
</tr>
</table>

**Rather Noctalia as it comes?** Pick `noctalia (standard)`: its own colors, bar and wallpaper, nothing restyled. The setup
under it is the same, and with `noctalia-preset` you can try a look later, or go back.

<a href="docs/screenshots/looks/noctalia.jpg"><img src="docs/screenshots/looks/noctalia.jpg" width="33%" alt="plain Noctalia"></a>

Click a picture to see it large. [What each look brings, and how to make your own](docs/looks.md)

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

In our virtual machine, about 3 minutes next to GNOME or KDE and 12 minutes for the full desktop on a fresh Fedora. Most of
it is downloading, so on a slower connection plan 20 minutes or more.

</details>
<details>
<summary><b>Does it work with NVIDIA?</b></summary>
<br>

The installer offers RPM Fusion's driver for GTX 16, RTX 20 and newer cards. It hasn't been tested on real NVIDIA
hardware yet, so [tell us how it went](https://github.com/Finoo125/noctalia-starter-fedora/issues).
[Drivers](docs/drivers.md#nvidia)

</details>
<details>
<summary><b>Does it work with Secure Boot?</b></summary>
<br>

Yes, and most PCs need nothing extra. Only drivers built on your PC (NVIDIA, some Wi-Fi chips, Xbox controllers, Razer
devices) need a key: the installer asks for a one-time password, and after the reboot a blue screen waits **10 seconds** for
you to press a key and confirm it. [Step by step](docs/drivers.md#nvidia)

</details>
<details>
<summary><b>Which Fedora do I need?</b></summary>
<br>

Fedora 45 or newer: Workstation, the KDE edition, a spin or the minimal install. Fedora 44 and the Atomic editions
(Silverblue, Kinoite) don't work.

</details>
<details>
<summary><b>An update changed my look. Why?</b></summary>
<br>

The older, simpler looks (studio, daylight, material, terminal, neon, orchard, orchard-deepsea, penguin, yoru, comet) made
way for the seven finished ones, and you got the closest of them. A wallpaper you chose yourself stays.
`noctalia-preset` lists the others.

</details>
<details>
<summary><b>Wasn't this called fedora-noctalia-setup?</b></summary>
<br>

Yes, until 1.2. If you have it from then, run the [install command](#install) once more: `update` alone can't switch to the
new history. Your settings stay in their folders, which keep the old name.

</details>
<details>
<summary><b>What if something fails?</b></summary>
<br>

One app that can't be downloaded doesn't stop the install. The last page lists it with a **Try again** button.
[If something breaks](docs/troubleshooting.md)

</details>

## Take part

A bug, an idea for a look, an app that is missing? [Open an issue](https://github.com/Finoo125/noctalia-starter-fedora/issues/new/choose),
or read [how to contribute](.github/CONTRIBUTING.md). If you like the project, a star helps others find it.

Thanks to [Noctalia](https://github.com/noctalia-dev), [Terra](https://terrapkg.com),
[RPM Fusion](https://rpmfusion.org), [Hyprland](https://hypr.land), [niri](https://github.com/YaLTeR/niri) and
[everyone else this is built on](docs/credits.md).

**License:** MIT, except `extras/icons` (GPL-3.0-or-later, because it contains an outline from the Colloid icon
theme) and hearth's font (SIL Open Font License). Downloaded wallpapers belong to their authors.
