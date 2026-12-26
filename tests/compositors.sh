#!/usr/bin/env bash
# CI only (fedora:45 container, runs as root): installs every compositor the installer offers, writes the config
# stubs install.sh would write, and has each compositor validate them (Hyprland refuses root, so it runs as a user).
set -uo pipefail
cd "$(dirname "$0")/.." || exit 1
dnf -y install dnf5-plugins >/dev/null
# shellcheck disable=SC2016 # $releasever is expanded by dnf
dnf -y install --nogpgcheck --repofrompath 'terra,https://repos.fyralabs.com/terra$releasever' terra-release >/dev/null
dnf -y copr enable lionheartp/Hyprland >/dev/null
dnf -y install niri hyprland umbriel >/dev/null
source lib/common.sh
source lib/catalog.sh
source lib/keybinds.sh
source lib/monitors.sh
source lib/looks.sh
source lib/user.sh
source tests/edid.sh
fail=0
# A docked laptop's monitor layout too (portrait monitor, second monitor, the panel below and off while docked), so a
# monitor rule one of them rejects fails here.
drm=$(mktemp -d)
fake_monitor "$drm" eDP-1 1920x1200 CSO 1506 "" "" 30
fake_monitor "$drm" DP-5 2560x1440 HPN 3A47 "HP E27q G5" CNK2210ABC 60
fake_monitor "$drm" DP-6 2560x1440 HPN 3B2F "HP X27i" CNC0123XYZ 60
mon_scan "$drm"
mon_defaults
MON_ROT[DP-5]=270 MON_BELOW[eDP-1]=1 MON_LAPTOP_DOCKED=off
mon_layout
mkdir -p ~/.config/niri ~/.config/umbriel
mon_umbriel >~/.config/umbriel/monitors.toml
mon_niri >~/.config/niri/monitors.kdl
mon_hypr >/tmp/monitors.lua
# The generated keybindings for every compositor too, so a key spelling one of them rejects fails here.
SOFTWARE_ITEMS="umbriel niri"
write_keybinds ~/.config
niri_stub "$PWD" us "" >~/.config/niri/config.kdl
umbriel_stub "$PWD" >~/.config/umbriel/config.toml
# The looks' window styles too: orchard has no border, which turns niri's focus ring off; hotaru, hanami and mocha
# have a pointer and motion.
for look in orchard hotaru hanami mocha hearth golden-hour glass graphite; do
  write_look_files ~/.config "config/noctalia/presets/$look.toml"
  grep -q 'config is valid' <<<"$(niri validate -c ~/.config/niri/config.kdl 2>&1)" || { echo "niri: config invalid with $look"; niri validate -c ~/.config/niri/config.kdl; fail=1; }
  grep -q '^config: ok' <<<"$(umbriel config validate 2>&1)" || { echo "umbriel: config invalid with $look"; umbriel config validate; fail=1; }
done
useradd -m tester
chmod -R a+rX "$PWD"
runuser -u tester -- bash -c "cd '$PWD' && source lib/common.sh && source lib/catalog.sh && source lib/keybinds.sh &&
  source lib/looks.sh && source lib/user.sh && mkdir -p ~/.config/hypr && hypr_stub '$PWD' >~/.config/hypr/hyprland.lua &&
  SOFTWARE_ITEMS=hyprland write_keybinds ~/.config && cp /tmp/monitors.lua ~/.config/hypr/monitors.lua &&
  export XDG_RUNTIME_DIR=/tmp/rt && mkdir -p /tmp/rt &&
  for look in terminal hotaru hanami mocha hearth golden-hour glass graphite; do
    write_look_files ~/.config config/noctalia/presets/\$look.toml
    Hyprland --verify-config -c ~/.config/hypr/hyprland.lua >/tmp/rt/out 2>&1
    grep -qx 'config ok' /tmp/rt/out || { echo with \$look:; cat /tmp/rt/out; exit 1; }
  done" ||
  { echo "hyprland: config invalid"; fail=1; }
if ((fail == 0)); then echo "niri, Hyprland and Umbriel accept the configs, keybindings, monitor layout and look."; fi
exit $fail
