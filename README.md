<div align="center">

# fedora-noctalia-setup

**A fresh Fedora Minimal install, turned into a complete [Noctalia](https://github.com/noctalia-dev) desktop.**<br>
One full-screen installer for your compositor, apps, drivers, monitors, keybindings and look. One command keeps it
all up to date.

[![CI](https://github.com/Finoo125/fedora-noctalia-setup/actions/workflows/ci.yml/badge.svg)](https://github.com/Finoo125/fedora-noctalia-setup/actions/workflows/ci.yml)
![Fedora 45](https://img.shields.io/badge/Fedora-45-51a2da?logo=fedora&logoColor=white)
![Wayland](https://img.shields.io/badge/Wayland-Umbriel%20·%20Hyprland%20·%20niri-8a6dd6)
![License: MIT](https://img.shields.io/badge/license-MIT-e6b450)

<img src="docs/screenshots/mocha-in-use.jpg" alt="The mocha look in use: a Catppuccin bar of floating islands over tiled translucent terminals with bat, fastfetch and btop" width="100%">

<sub>The <code>mocha</code> look, one of seventeen. Every screenshot here is a real install.</sub>

</div>

## What you get

- **The Noctalia shell:** bar, launcher, control center, notifications, lock screen, desktop widgets and wallpapers,
  with its own login screen.
- **Fresh or next to your desktop:** made for a minimal Fedora, and just as happy on Workstation or the KDE edition,
  where GNOME or Plasma, its login screen, look and apps stay as they are. Run it again any time to add apps.
  → [The installer](docs/installer.md)
- **Your compositor:** Umbriel (default), Hyprland and/or niri, all with the same keybindings. Pick one on the
  login screen; a minimal KDE Plasma or GNOME session can stay as a fallback. → [Compositors](docs/compositors.md)
- **17 looks:** each one changes the palette, font, bar, panels, desktop widgets, lock screen, window style and icons
  together, and the colors carry over to your terminals, GTK and KDE apps and Firefox. → [Looks](docs/looks.md)
- **Your apps:** 14 menus with the popular choices for each job, from browsers and terminals to languages and AI
  agents. Stable sources first: Fedora and RPM Fusion, then Terra, then the vendor's own repo, Flathub only without an
  RPM. → [Software](docs/software.md)
- **Your drivers:** a hardware scan offers NVIDIA, AMD and Intel GPU drivers, Wi-Fi, webcams, input devices,
  controllers and smart card readers. → [Drivers](docs/drivers.md)
- **Your monitors and keys:** monitors detected and arranged with a preview, docked or not; any keybinding changed
  in the installer or with `keybinds set`. → [Monitors](docs/monitors.md) · [Keybindings](docs/keybindings.md)
- **Safety nets:** btrfs snapshots before and after every update, optionally in the boot menu, and Pika Backup for
  real backups. → [Everyday use](docs/everyday.md)

## Seventeen looks

Pick one in the installer, or switch any time: `noctalia-preset hanami`. Six styles of their own, then the ones people
know: macOS (light, after dark in teal, in its own dark mode, and at sunset), GNOME, two r/unixporn rices, two anime looks,
and two for the night: a comet and a firefly.

<table>
<tr>
<td width="33%" align="center"><a href="docs/screenshots/looks/studio.jpg"><img src="docs/screenshots/looks/studio.jpg" alt="studio look"></a><br><b><code>studio</code></b><br><sub>quiet minimal, close to macOS</sub></td>
<td width="33%" align="center"><a href="docs/screenshots/looks/daylight.jpg"><img src="docs/screenshots/looks/daylight.jpg" alt="daylight look"></a><br><b><code>daylight</code></b><br><sub>bright, a serif clock on Mount Fuji</sub></td>
<td width="33%" align="center"><a href="docs/screenshots/looks/material.jpg"><img src="docs/screenshots/looks/material.jpg" alt="material look"></a><br><b><code>material</code></b><br><sub>Material You, colors from any wallpaper</sub></td>
</tr>
<tr>
<td align="center"><a href="docs/screenshots/looks/glass.jpg"><img src="docs/screenshots/looks/glass.jpg" alt="glass look"></a><br><b><code>glass</code></b> (default)<br><sub>frosted glass over a waterfall</sub></td>
<td align="center"><a href="docs/screenshots/looks/terminal.jpg"><img src="docs/screenshots/looks/terminal.jpg" alt="terminal look"></a><br><b><code>terminal</code></b><br><sub>sharp mono, pure black, one red accent</sub></td>
<td align="center"><a href="docs/screenshots/looks/neon.jpg"><img src="docs/screenshots/looks/neon.jpg" alt="neon look"></a><br><b><code>neon</code></b><br><sub>retro synthwave, vertical neon bar</sub></td>
</tr>
<tr>
<td align="center"><a href="docs/screenshots/looks/orchard.jpg"><img src="docs/screenshots/looks/orchard.jpg" alt="orchard look"></a><br><b><code>orchard</code></b><br><sub>the macOS layout: menu bar, dock, widgets</sub></td>
<td align="center"><a href="docs/screenshots/looks/penguin.jpg"><img src="docs/screenshots/looks/penguin.jpg" alt="penguin look"></a><br><b><code>penguin</code></b><br><sub>GNOME, with GNOME's own wallpaper</sub></td>
<td align="center"><a href="docs/screenshots/looks/mocha.jpg"><img src="docs/screenshots/looks/mocha.jpg" alt="mocha look"></a><br><b><code>mocha</code></b><br><sub>r/unixporn in Catppuccin, island bar</sub></td>
</tr>
<tr>
<td align="center"><a href="docs/screenshots/looks/hearth.jpg"><img src="docs/screenshots/looks/hearth.jpg" alt="hearth look"></a><br><b><code>hearth</code></b><br><sub>r/unixporn in Gruvbox, colored blocks</sub></td>
<td align="center"><a href="docs/screenshots/looks/hanami.jpg"><img src="docs/screenshots/looks/hanami.jpg" alt="hanami look"></a><br><b><code>hanami</code></b><br><sub>pastel anime by day</sub></td>
<td align="center"><a href="docs/screenshots/looks/yoru.jpg"><img src="docs/screenshots/looks/yoru.jpg" alt="yoru look"></a><br><b><code>yoru</code></b><br><sub>anime night over Tokyo</sub></td>
</tr>
<tr>
<td align="center"><a href="docs/screenshots/looks/orchard-deepsea.jpg"><img src="docs/screenshots/looks/orchard-deepsea.jpg" alt="orchard-deepsea look"></a><br><b><code>orchard-deepsea</code></b><br><sub>orchard after dark, in deep teal glass</sub></td>
<td align="center"><a href="docs/screenshots/looks/graphite.jpg"><img src="docs/screenshots/looks/graphite.jpg" alt="graphite look"></a><br><b><code>graphite</code></b><br><sub>macOS dark mode: graphite greys, the system blue</sub></td>
<td align="center"><a href="docs/screenshots/looks/golden-hour.jpg"><img src="docs/screenshots/looks/golden-hour.jpg" alt="golden-hour look"></a><br><b><code>golden-hour</code></b><br><sub>macOS at sunset: warm darks, sky blue</sub></td>
</tr>
<tr>
<td align="center"><a href="docs/screenshots/looks/comet.jpg"><img src="docs/screenshots/looks/comet.jpg" alt="comet look"></a><br><b><code>comet</code></b><br><sub>a comet at night: navy, ice cyan, violet</sub></td>
<td align="center"><a href="docs/screenshots/looks/hotaru.jpg"><img src="docs/screenshots/looks/hotaru.jpg" alt="hotaru look"></a><br><b><code>hotaru</code></b><br><sub>warm anthracite, firefly yellow, a clock behind a samurai's hat (stand-in picture)</sub></td>
</tr>
</table>

<table>
<tr>
<td width="33%"><img src="docs/screenshots/glass-in-use.jpg" alt="The glass look with fastfetch and the control center open"><br><sub><code>glass</code> with the control center open</sub></td>
<td width="33%"><img src="docs/screenshots/hanami-in-use.jpg" alt="The hanami look with the launcher open"><br><sub><code>hanami</code> with the launcher open</sub></td>
<td width="33%"><img src="docs/screenshots/terminal-in-use.jpg" alt="The terminal look with btop and fastfetch"><br><sub><code>terminal</code> with btop and fastfetch</sub></td>
</tr>
</table>

## The installer

Every app, driver, monitor, look and keybinding on its own page, with a preview of each look, help on **?**, the
mouse, a **Quick install** for the recommended choices and a review before anything changes.

<table>
<tr>
<td width="50%"><img src="docs/screenshots/installer-menus.jpg" alt="The installer's browser menu: a list to tick, where each app comes from, and the default"></td>
<td width="50%"><img src="docs/screenshots/installer-looks.jpg" alt="The installer's Look page: a list of looks with their colors, and a preview of mocha drawn in the terminal"></td>
</tr>
</table>

## Install

On a fresh Fedora 45 minimal install (**Fedora Custom Operating System** in the Fedora installer; btrfs, online):

```bash
sudo dnf install -y git
git clone https://github.com/Finoo125/fedora-noctalia-setup ~/.local/share/fedora-noctalia-setup
~/.local/share/fedora-noctalia-setup/install.sh
systemctl reboot
```

Run it as your normal user. Nothing changes before you press **Install now** on its review page, and
`install.sh --dry-run` shows what it would do. Details: [The installer](docs/installer.md).

## Commands

| Command | What it does |
|---|---|
| `update` | Packages, Flatpaks, firmware, drivers and this repo's defaults, in one go |
| `noctalia-preset [NAME\|off]` | List or switch looks |
| `keybinds [set ACTION KEYS\|reset]` | List or change keybindings |
| `monitors` | Arrange monitors (plug in the dock first) |
| `install.sh --scan` | List the hardware that needs extra drivers |

## Documentation

- [The installer](docs/installer.md): before you start, the pages, your choices, plain mode
- [Compositors and fallback desktops](docs/compositors.md)
- [Software](docs/software.md): the menus, sources, default apps, adding an app
- [Drivers](docs/drivers.md): the hardware scan, NVIDIA and Secure Boot
- [Looks](docs/looks.md): the seventeen looks and how a look is made
- [Keybindings](docs/keybindings.md): the defaults and how to change them
- [Monitors](docs/monitors.md): layout, rotation, laptops and docks
- [Everyday use](docs/everyday.md): update, snapshots and backups, power, monitors, your own changes, moving from
  fedora-hyprland
- [If something breaks](docs/troubleshooting.md)
- [Development](docs/development.md): layout, conventions, tests and CI

## Credits

- [Noctalia](https://github.com/noctalia-dev) (shell, Umbriel, Luciole, greeter), [Terra](https://terrapkg.com),
  [RPM Fusion](https://rpmfusion.org), [Hyprland](https://hypr.land), [niri](https://github.com/YaLTeR/niri).
- Keybinding set originally from [CachyOS](https://github.com/CachyOS/cachyos-hypr-noctalia), written fresh.
- Installer layout inspired by [Abijspy/noctalia-installer](https://github.com/Abijspy/noctalia-installer), the
  [Noctalia Fedora Remix](https://sourceforge.net/projects/noctalia-fedora-remix/) and Dux Shell's installer.
- Palettes: [Catppuccin](https://catppuccin.com) and [Gruvbox](https://github.com/morhetz/gruvbox) (Noctalia's
  built-in versions), the others made for these looks.
- Icons: [Colloid](https://github.com/vinceliuice/Colloid-icon-theme) and
  [Papirus](https://github.com/PapirusDevelopmentTeam/papirus-icon-theme).
- Wallpapers belong to their authors and are downloaded when used, not stored here (the screenshots show them): the
  looks' from [wallhaven.cc](https://wallhaven.cc), [GNOME](https://gitlab.gnome.org/GNOME/gnome-backgrounds),
  [AngelJumbo/gruvbox-wallpapers](https://github.com/AngelJumbo/gruvbox-wallpapers),
  [JaKooLit/Wallpaper-Bank](https://github.com/JaKooLit/Wallpaper-Bank) (`comet`),
  [Danbooru](https://danbooru.donmai.us) (`graphite` by dao_dao, `golden-hour` by niko_p) and PlayStation's image server
  (`hotaru`, key art of Beast of Reincarnation, © GAME FREAK inc.), the others from
  [AngelJumbo/gruvbox-wallpapers](https://github.com/AngelJumbo/gruvbox-wallpapers),
  [D3Ext/aesthetic-wallpapers](https://github.com/D3Ext/aesthetic-wallpapers),
  [dharmx/walls](https://github.com/dharmx/walls),
  [vyrx-dev/Wallpapers](https://github.com/vyrx-dev/Wallpapers) and
  [JaKooLit/Wallpaper-Bank](https://github.com/JaKooLit/Wallpaper-Bank).

## License

MIT for the code and configs in this repo, except `extras/hotaru/build.py`, which is GPL-3.0-or-later because it
contains an outline from the Colloid icon theme. Wallpapers belong to their authors.
