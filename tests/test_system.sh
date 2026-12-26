#!/usr/bin/env bash
set -uo pipefail
cd "$(dirname "$0")/.." || exit 1
source tests/lib.sh
source lib/common.sh
source lib/catalog.sh
source lib/system.sh

tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
touch "$tmp/plasma.desktop"
assert_eq "plasma" "$(greeter_session "$tmp")" "Plasma when Umbriel is missing"
touch "$tmp/umbriel.desktop"
assert_eq "umbriel" "$(greeter_session "$tmp")" "Umbriel is the default session"
touch "$tmp/niri.desktop" "$tmp/hyprland-uwsm.desktop"
assert_eq "niri" "$(SOFTWARE_ITEMS="umbriel niri" DEFAULT_SESSION=niri greeter_session "$tmp")" "the login screen starts the chosen compositor"
assert_eq "hyprland-uwsm" "$(SOFTWARE_ITEMS="hyprland" greeter_session "$tmp")" "Hyprland starts through uwsm"
assert_eq "umbriel" "$(SOFTWARE_ITEMS="labwc" greeter_session "$tmp")" "a chosen compositor that isn't installed yet falls back"

mkdir -p "$tmp/bin" "$tmp/nobin"
printf '#!/bin/sh\n' >"$tmp/bin/noctalia-greeter-session"; chmod +x "$tmp/bin/noctalia-greeter-session"
assert_eq "$tmp/bin/noctalia-greeter-session" "$(PATH="$tmp/bin" greeter_cmd)" "greeter wrapper is found on PATH"
PATH="$tmp/nobin" assert_false "a missing greeter wrapper is an error, never an empty command" greeter_cmd

conf=$(greetd_config /usr/bin/noctalia-greeter-session)
assert_true "greetd starts the greeter session wrapper" grep -qx 'command = "/usr/bin/noctalia-greeter-session"' <<<"$conf"
assert_true "greetd uses Fedora's greetd user"         grep -qx 'user = "greetd"' <<<"$conf"

toml=$(greeter_toml umbriel /var/lib/noctalia-greeter/wallpaper.jpg fr)
assert_true "greeter keyboard is the system's" grep -qx 'layout = "fr"' <<<"$toml"
assert_true "greeter default session"  grep -qx 'default = "umbriel"' <<<"$toml"
assert_true "greeter uses Ayu"         grep -qx 'scheme = "Ayu"' <<<"$toml"
assert_true "greeter wallpaper"        grep -qx 'path = "/var/lib/noctalia-greeter/wallpaper.jpg"' <<<"$toml"
assert_false "no wallpaper section without a wallpaper" grep -q 'appearance.wallpaper' <<<"$(greeter_toml umbriel '' us)"

gb=$(grub_btrfs_config)
assert_true "grub-btrfs uses Fedora's grub2-mkconfig" grep -qx 'GRUB_BTRFS_MKCONFIG=/usr/bin/grub2-mkconfig' <<<"$gb"
assert_true "grub-btrfs writes to /boot/grub2"         grep -qx 'GRUB_BTRFS_GRUB_DIRNAME="/boot/grub2"' <<<"$gb"
assert_true "the running system is not a snapshot entry" grep -qx 'GRUB_BTRFS_IGNORE_SPECIFIC_PATH=("root")' <<<"$gb"
assert_true "the config is valid bash" bash -n <<<"$gb"

# Snapshots without a cleanup algorithm are never deleted.
assert_eq "$(grep -c 'snapper\\ create' config/snapper.actions)" "$(grep -c 'snapper\\ create\\ -c\\ number\\ ' config/snapper.actions)" "every dnf snapshot is marked for cleanup"
assert_eq "2" "$(grep -c 'snapper\\ create\\ -c\\ number\\ ' config/snapper.actions)" "dnf takes a snapshot before and after"

ppd=$(tuned_ppd_conf)
assert_eq "balanced=throughput-performance" "$(sed -n '/^\[profiles\]/,/^\[/p' <<<"$ppd" | grep '^balanced=')" "balanced runs at full speed on AC"
assert_eq "balanced=balanced" "$(sed -n '/^\[battery\]/,$p' <<<"$ppd" | grep '^balanced=')" "balanced on battery is plain balanced, not balanced-battery"
assert_true "power saver is still available" grep -qx 'power-saver=powersave' <<<"$ppd"
# tuned-ppd exits with "Duplicate profile mapping" unless every PPD profile maps to its own TuneD profile.
assert_eq "" "$(sed -n '/^\[profiles\]/,/^\[/p' <<<"$ppd" | grep -v '^#' | grep '=' | cut -d= -f2 | sort | uniq -d)" "no TuneD profile is mapped twice on AC"
printf 'processor\t: 0\nvendor_id\t: GenuineIntel\n' >"$tmp/intel"
printf 'processor\t: 0\nvendor_id\t: AuthenticAMD\n' >"$tmp/amd"
assert_true  "Intel CPU gets thermald" cpu_is_intel "$tmp/intel"
assert_false "AMD CPU skips thermald"  cpu_is_intel "$tmp/amd"
# Ghostty's user service starts as a plain notify service (ghostty-org/ghostty#14398).
dropin=$(ghostty_service_dropin)
assert_true "Ghostty's service becomes Type=notify"     grep -qx 'Type=notify' <<<"$dropin"
# shellcheck disable=SC2016 # $MAINPID is systemd's, not the shell's
assert_true "a reload still sends SIGUSR2"              grep -qxF 'ExecReload=/bin/kill -USR2 $MAINPID' <<<"$dropin"
assert_true "the drop-in sits next to the user unit"    grep -q '^/etc/systemd/user/app-com.mitchellh.ghostty.service.d/.*\.conf$' <<<"$GHOSTTY_DROPIN"
# Before its first start it waits for the colors Noctalia adds to its settings; run here as systemd would.
wait_line=$(sed -n "s/^ExecStartPre=-\/bin\/sh -c '\(.*\)'$/\1/p" <<<"$dropin")
wait_line=${wait_line//\$\$/$}; wait_line=${wait_line//%E/$tmp/gcfg}
ghostty_waits() { local s=$EPOCHREALTIME; sh -c "$wait_line" || echo failed; echo $(((${EPOCHREALTIME/[.,]/} - ${s/[.,]/}) / 1000)); }
assert_true "Ghostty has something to wait with" test -n "$wait_line"
assert_true "without settings Ghostty starts at once" test "$(ghostty_waits)" -lt 700
mkdir -p "$tmp/gcfg/ghostty"; printf 'font-size = 11\ntheme = mine\n' >"$tmp/gcfg/ghostty/config"
assert_true "with a theme too" test "$(ghostty_waits)" -lt 700
echo 'font-size = 11' >"$tmp/gcfg/ghostty/config"; (sleep 1; echo 'theme = noctalia' >>"$tmp/gcfg/ghostty/config") &
took=$(ghostty_waits); wait
assert_true "at the first login it waits for Noctalia's ($took ms)" test "$took" -ge 1900 -a "$took" -lt 4500

# The firewall opens only for the chosen apps; KDE Connect is always installed.
assert_eq "service kdeconnect" "$(SOFTWARE_ITEMS="firefox" firewall_rules)" "without LocalSend, Syncthing or Steam only KDE Connect gets in"
fw=$(SOFTWARE_ITEMS="localsend syncthing steam" firewall_rules)
assert_true "LocalSend receives files"        grep -qx 'port 53317/tcp' <<<"$fw"
assert_true "LocalSend finds devices"         grep -qx 'port 53317/udp' <<<"$fw"
assert_true "Syncthing syncs"                 grep -qx 'service syncthing' <<<"$fw"
assert_true "Steam streams and copies games"  grep -qx 'service steam-streaming' <<<"$fw"
assert_true "every rule is a service or a port" bash -c '! grep -vE "^(service [a-z-]+|port [0-9]+/(tcp|udp))$"' <<<"$fw"
# firewalld only knows the services it ships; a misspelled one would stop the install.
if [[ -d /usr/lib/firewalld/services ]]; then
  while read -r kind name; do
    [[ "$kind" == service ]] || continue
    assert_true "firewalld has a $name service" test -f "/usr/lib/firewalld/services/$name.xml"
  done <<<"$fw"
fi
assert_true "KDE's video bridge starts in Plasma only" grep -qx "ConditionEnvironment=XDG_CURRENT_DESKTOP=KDE" <<<"$(videobridge_dropin)"
finish
