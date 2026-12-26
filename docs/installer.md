# The installer

`install.sh` turns a fresh minimal Fedora install into the desktop, or adds Noctalia next to the desktop a Fedora
already has (GNOME, KDE Plasma, Xfce, ...). Running it again is how you add apps later and how changes and updates are
applied (`update` does that for you). Every step is safe to run twice: finished work is skipped.

## Before you start

Fedora 45 or newer is required. Fedora 44 is no longer supported: its Noctalia can't read the palettes of the looks. On
such a machine [upgrade Fedora](https://docs.fedoraproject.org/en-US/quick-docs/upgrading-fedora-offline/) first, then
run `update`.

1. Download the Fedora 45 **Everything** netinstall ISO and choose **Fedora Custom Operating System** under Software
   Selection (the minimal install; older Fedora releases called it **Minimal Install**). For Wi-Fi, also tick
   **Common NetworkManager Submodules**. Intel Wi-Fi chips additionally need firmware the minimal install leaves out
   and Fedora 45 no longer offers there, so on such a laptop connect a network cable or your phone (USB tethering)
   for the first run; the installer then adds the firmware.
2. Keep the default automatic partitioning (btrfs). Snapshots need it.
3. Pick your language, keyboard layout and timezone in the Fedora installer; the desktop uses them.
4. After the first boot, make sure you're online (`nmtui` for Wi-Fi).

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/Finoo125/noctalia-starter-fedora/main/get.sh)
```

[`get.sh`](../get.sh) checks your Fedora version, installs git if it is missing, downloads the project to
`~/.local/share/noctalia-starter-fedora` and starts `install.sh` there. Later you can start that file directly, or run the
same command again: it updates the project first. By hand it is:

```bash
sudo dnf install -y git
git clone https://github.com/Finoo125/noctalia-starter-fedora ~/.local/share/noctalia-starter-fedora
~/.local/share/noctalia-starter-fedora/install.sh
```

Run it as your normal user, not with sudo. It asks for your password once, right before it starts installing.

## The pages

In a terminal the installer is a full-screen program: the steps on the left in five groups (the current group open,
with how many apps you ticked in each menu), the current page on the right, the keys at the bottom. Nothing changes on
your system before you press **Install now** on the review page.

On the welcome screen, **Choose everything** walks through every page; **Quick install** goes straight to the review
with the recommended apps and the glass look (on a second run it is **Review my choices**, with last time's). Next to
GNOME, KDE or another desktop only Umbriel, Ghostty and Luciole start ticked: enough to try tiling. **V** goes straight
to the review from any page; what you didn't touch keeps its setting.

| Page | What you decide |
|---|---|
| Welcome | How it works, what it found (Fedora version, btrfs, language, keyboard and timezone, drivers to set up, the login screen, another desktop or an older fedora-hyprland install) and, in a color terminal, a preview of your look. |
| Compositors | Umbriel, Hyprland, niri: tick one or more; **D** picks the one the login screen starts. See [Compositors](compositors.md). |
| Fallback desktop | KDE Plasma and/or GNOME as a minimal backup session, or none. |
| Terminal ... Utilities | Twelve software menus with the popular apps for each job. Each source has its color (Fedora, RPM Fusion, Terra, Flathub), ✓ marks what is installed already, and the card on the right says where an app comes from. **D** marks the default terminal, browser, file manager and editor. See [Software](software.md). |
| Drivers | What the hardware scan found and recommends. See [Drivers](drivers.md). |
| Extras | Fingerprint login (when a reader was found), hourly snapshots of `/home`, snapshots in the boot menu; next to another desktop also its login screen and look (see below). |
| Monitors | Position, rotation, scale and on/off of each connected monitor, and the laptop screen while docked. See [Monitors](monitors.md). |
| Look | One of the seven looks, or Noctalia as it comes (`noctalia (standard)`), with a preview of each in a color terminal. See [Looks](looks.md). |
| Keybindings | Every keybinding; change any of them. See [Keybindings](keybindings.md). |
| Review | What will be added, set up and removed. **Show every package** lists them all. |
| Install | Each step with its progress, the time left, tips about the new desktop and the latest lines of the log (**L** shows the whole log). |
| Done | Enrolls your fingerprint if you ticked it, asks for the one-time password for drivers built on your PC (NVIDIA, Xbox, ...) when Secure Boot is on, then reboots if you want. Lists what couldn't be installed, with **Try again**. |

Keys: arrows (or j/k) move, **Space** ticks, **D** sets a default, **Enter** continues, **Backspace** goes back,
**?** shows the keys and explains the words, **Esc** asks before quitting. The mouse works too: click a row to tick it,
a button to press it, a step in the sidebar to open it, a key in the footer to use it; the wheel scrolls. The window
needs at least 80x24; on the Linux console the installer uses 16 colors and plain ASCII and leaves out the previews.

## Next to GNOME, KDE or another desktop

On Fedora Workstation, the KDE edition or a spin, the installer finds the desktop that is already there and adds
Noctalia next to it. That desktop stays as it was:

- **Its login screen** (GDM, SDDM, ...) stays and lists your compositors as sessions: log out, pick one there. Tick
  **Noctalia login screen** on the Extras page to replace it with Noctalia's. It is marked as recommended because it matches
  the desktop, but it's never ticked for you.
- **Its look** stays: the installer changes no GNOME or KDE setting, and Noctalia's GTK and KDE color templates stay
  off, since they would recolor those apps in the other desktop too. Tick **The look in GNOME too** (or KDE, ...) to
  share it: Noctalia's colors, icons and fonts then reach every session.
- **Its apps** stay: nothing is removed, and the default browser, file manager, terminal and editor change only where
  you press **D** on a menu. Umbriel and the other compositors get this setup's default apps in their own file
  (`~/.config/umbriel-mimeapps.list`, ...), which only their sessions read.
- KWallet stays on (and keeps Plasma's passwords), crash reporting stays as it was, and no second fallback desktop is ticked: that desktop is the
  fallback.

The answer is remembered in `~/.local/state/fedora-noctalia-setup/host-desktop`, so a later run (or `update`) treats
the machine the same way. The Fedora Atomic editions (Silverblue, Kinoite, ...) are not supported: they install
packages as layers, not with dnf.

## When something fails

One app that can't be downloaded doesn't stop the install: the desktop is finished without it, and the last page says
"Not installed: ..." with a **Try again** button. If something the desktop needs fails (the base packages, the
compositor, the login screen), the install stops there; **Try again** goes on at that step. You can also run
`install.sh` again later. The log is `~/.cache/fedora-noctalia-setup/install.log`.

## Adding apps later

Run `install.sh` again: your choices from last time are ticked and ✓ marks what is installed. Tick more apps (or press
**Review my choices** to keep them as they are) and install; finished steps go by quickly. Unticking an app doesn't
remove it.

## Your choices

Everything you pick is saved in `~/.local/state/fedora-noctalia-setup/choices` (apps, drivers, defaults), and your
keybindings in `~/.config/fedora-noctalia-setup/keybinds.conf`. `update` installs the same apps again, so a new app
added to a menu you use doesn't appear by surprise, and nothing you unticked comes back. Unticking an app later doesn't
remove it if it is already installed.

## Without the full-screen installer

```bash
./install.sh --dry-run   # list the chosen apps, packages, repos and drivers; changes nothing
./install.sh --scan      # list the hardware that needs extra drivers
./install.sh --plain     # plain text, questions asked inline (what `update` runs)
./install.sh --help
```

Without a terminal (piped, or `ASSUME=yes ./install.sh`) it runs `--plain` and takes the defaults: Umbriel, the Plasma
fallback, the ticked apps, the recommended drivers. `NVIDIA=yes` or `NVIDIA=no` answers the NVIDIA question ahead.
sudo still needs your password: piped from a terminal it asks there; with no terminal at all (e.g. `ssh` without `-t`)
it stops right away unless sudo works without a password for you.

## What it does, in order

1. **Language and keyboard:** keeps what the Fedora installer set, adds the language pack.
2. **Repositories:** RPM Fusion, Terra (limited to the packages this setup uses, so it never replaces a Fedora
   package), Flathub, and only the vendor repos and COPRs your choices need.
3. **Packages:** one dnf transaction for the base, the compositors, the apps and the drivers; then the Qt theme and the
   fallback desktop in a second one without weak dependencies.
4. **Flatpak apps**, then **other apps** (JetBrains Toolbox, Claude Code, npm and PyPI tools, fonts, cursors).
5. **Your configuration:** config files written once (never overwritten), the compositor configs, keybindings, look,
   default apps.
6. **System:** login screen, fingerprint support, snapshots, power profiles, services.
7. **NVIDIA** when chosen, then the **optional steps** (snapshots of `/home`, the boot menu).

The full log is in `~/.cache/fedora-noctalia-setup/install.log`. If a step fails, fix the cause and run `install.sh`
again.
