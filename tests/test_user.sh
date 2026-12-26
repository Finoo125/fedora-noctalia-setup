#!/usr/bin/env bash
set -uo pipefail
cd "$(dirname "$0")/.." || exit 1
source tests/lib.sh
source lib/common.sh
source lib/catalog.sh
source lib/locale.sh
source lib/user.sh
source lib/looks.sh
source lib/host.sh

tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT

repo=/home/u/.local/share/fedora-noctalia-setup
stub=$(umbriel_stub "$repo")
assert_true "stub includes the repo defaults" grep -qxF "files = [\"$repo/config/umbriel/defaults.toml\"]" <<<"$stub"
assert_true "stub keeps the monitor and color files optional" grep -qxF 'files = ["monitors.toml", "noctalia.toml"]' <<<"$stub"
assert_false "no cursor override on a new install" grep -qF 'input.cursor' <<<"$stub"
assert_true "a migrated cursor is kept" grep -qx 'theme = "Windows-Cursors"' <<<"$(umbriel_stub "$repo" Windows-Cursors)"
printf '[input.cursor]\ntheme = "Windows-Cursors"\nsize = 32\n\n[input.mouse]\ntheme = "nope"\n' >"$tmp/u.toml"
assert_eq "Windows-Cursors" "$(toml_value "$tmp/u.toml" input.cursor theme)" "toml_value reads a key from its section"
assert_eq "" "$(toml_value "$tmp/u.toml" input.touchpad theme)" "toml_value is empty for a missing section"
assert_eq "" "$(toml_value "$tmp/missing.toml" input.cursor theme)" "toml_value is empty for a missing file"

printf '# comment\n\nhttps://example.org/a/one.jpg\nhttps://example.org/b/two.png\n' >"$tmp/list.txt"
assert_eq $'https://example.org/a/one.jpg\nhttps://example.org/b/two.png' "$(wallpaper_urls "$tmp/list.txt")" "comments and blank lines are skipped"
assert_eq "$tmp/walls/one.jpg" "$(default_wallpaper "$tmp/list.txt" "$tmp/walls")" "first entry is the default"

curl_calls=0
curl() { # fake: -o FILE URL; fails for two.png
  curl_calls=$((curl_calls + 1))
  local out url
  while [[ $# -gt 0 ]]; do case "$1" in -o) out="$2"; shift 2 ;; -*) shift ;; *) url="$1"; shift ;; esac; done
  [[ "$url" == *two.png ]] && return 22
  echo data >"$out"
}
download_wallpapers "$tmp/list.txt" "$tmp/walls" 2>/dev/null
assert_true  "a working URL is downloaded"         test -f "$tmp/walls/one.jpg"
assert_false "a failing URL leaves no file"        test -e "$tmp/walls/two.png"
assert_false "a failing URL leaves no .part file"  test -e "$tmp/walls/two.png.part"
curl_calls=0
download_wallpapers "$tmp/list.txt" "$tmp/walls" 2>/dev/null
assert_eq "1" "$curl_calls" "re-run only retries what is missing"

local_toml=$(noctalia_local_toml /w/one.jpg /w)
assert_true "local toml sets the default wallpaper" grep -qF 'path = "/w/one.jpg"' <<<"$local_toml"
assert_true "wallpaper picker browses the download folder (not ~/Bilder on a German system)" grep -qF 'directory = "/w"' <<<"$local_toml"

# Desktop settings are applied once: later runs (every `update`) keep what the user changed.
mkdir -p "$tmp/fakebin"; log="$tmp/gs.log"; : >"$log"
printf '#!/bin/sh\necho dbus-run-session >>"%s"\nshift\nexec "$@"\n' "$log" >"$tmp/fakebin/dbus-run-session"
printf '#!/bin/sh\necho "gsettings $*" >>"%s"\n' "$log" >"$tmp/fakebin/gsettings"
chmod +x "$tmp/fakebin/dbus-run-session" "$tmp/fakebin/gsettings"
STATE_DIR="$tmp/state"
( unset DBUS_SESSION_BUS_ADDRESS; PATH="$tmp/fakebin:$PATH" set_desktop_settings )
assert_true "first run applies the icon theme"  grep -qF 'gsettings set org.gnome.desktop.interface icon-theme Papirus-Dark' "$log"
assert_true "GTK apps use the Qt apps' font"   grep -qF 'gsettings set org.gnome.desktop.interface font-name Noto Sans 11' "$log"
assert_true "outside a session it starts its own bus" grep -qx 'dbus-run-session' "$log"
: >"$log"
( PATH="$tmp/fakebin:$PATH" set_desktop_settings )
assert_eq "" "$(cat "$log")" "second run leaves the user's settings alone"
rm -f "$STATE_DIR"/desktop-settings-applied; : >"$log"
( DBUS_SESSION_BUS_ADDRESS=unix:path=/fake PATH="$tmp/fakebin:$PATH" set_desktop_settings )
assert_false "inside a running session it uses that session's bus" grep -qx 'dbus-run-session' "$log"
defaults=config/umbriel/defaults.toml
assert_true "Qt and KDE apps use the kde platform theme" grep -qx 'QT_QPA_PLATFORMTHEME = "kde"' "$defaults"
assert_true "Umbriel sets Plasma's menu for Dolphin" grep -qx 'XDG_MENU_PREFIX = "plasma-"' "$defaults"
assert_true "Noctalia starts with Umbriel" grep -qx '  "noctalia",' "$defaults"
assert_false "no Hyprland tools in the Umbriel defaults" grep -qi 'hypr' "$defaults"
assert_false "keybinds name no app directly" grep -qE 'spawn (ghostty|firefox|luciole|kate)' "$defaults"
assert_true "the keybindings table opens the default terminal" grep -q '^terminal|.*|Super+Return|spawn|xdg-terminal-exec|' config/keybinds.tsv
assert_true "Noctalia colors Umbriel" grep -qF '"umbriel"' config/noctalia/00-fedora-noctalia.toml
for t in hyprland niri umbriel; do assert_true "Noctalia colors $t" grep -qF "\"$t\"" config/noctalia/00-fedora-noctalia.toml; done
for f in config/niri/defaults.kdl config/hypr/binds.lua config/umbriel/defaults.toml; do
  assert_true "$f takes the standard keybindings from the generated file" grep -q 'keybinds\.' "$f"
  assert_false "$f starts no app by its name" grep -qE '(spawn|exec_cmd|run)[ (\"]*(ghostty|firefox|luciole|kate)' "$f"
done
assert_true "niri starts Noctalia" grep -qx 'spawn-at-startup "noctalia"' config/niri/defaults.kdl
assert_true "Noctalia writes the KDE color scheme" grep -qF '"kcolorscheme"' config/noctalia/00-fedora-noctalia.toml
assert_false "the plain qt template no longer competes with it" grep -qF '"qt"' config/noctalia/00-fedora-noctalia.toml

kde=$(kde_settings Windows-Cursors 24)
assert_true "KDE color scheme is the lower-case name Noctalia writes" grep -qxP 'kdeglobals\tGeneral\tColorScheme\tnoctalia' <<<"$kde"
assert_true "KDE cursor is the session's cursor" grep -qxP 'kcminputrc\tMouse\tcursorTheme\tWindows-Cursors' <<<"$kde"
assert_true "KWallet is off, gnome-keyring is the keyring" grep -qxP 'kwalletrc\tWallet\tEnabled\tfalse' <<<"$kde"
assert_eq "4" "$(awk -F'\t' '{print NF}' <<<"$kde" | sort -u)" "every KDE setting has file, group, key and value"
assert_true "new installs open folders in Luciole" grep -qx 'inode/directory=dev.noctalia.luciole.desktop' config/mimeapps.list

# Scripts are links into the repo; one you changed yourself stays.
cfg="$tmp/cfg"; mkdir -p "$cfg/umbriel/scripts"
cp config/umbriel/scripts/desks "$cfg/umbriel/scripts/desks"
echo 'my own' >"$cfg/umbriel/scripts/old.sh"
ln -s "$PWD/config/umbriel/scripts/desks.sh" "$cfg/umbriel/scripts/desks.sh"
link_umbriel_scripts "$PWD" "$cfg" 2>/dev/null
assert_eq "$PWD/config/umbriel/scripts/desks" "$(readlink "$cfg/umbriel/scripts/desks")" "an unchanged copy becomes a link"
assert_eq "$PWD/bin/open-default" "$(readlink "$cfg/umbriel/scripts/open")" "Umbriel's launchers go through a link named open"
assert_false "a link to the renamed desks.sh is removed" test -L "$cfg/umbriel/scripts/desks.sh"
assert_true "the default-app launcher is a command now" test -x bin/open-default
assert_eq "my own" "$(cat "$cfg/umbriel/scripts/old.sh")" "a script of your own stays"

# A fedora-hyprland machine with the Umbriel trial moves over once.
old="$tmp/old/.config"; REPO_DIR=/repo; STATE_DIR="$tmp/state-migrate"
mkdir -p "$old/noctalia" "$old/umbriel" "$old/xdg-desktop-portal" "$old/environment.d"
ln -s /home/u/.local/share/fedora-hyprland/config/noctalia/00-fedora-hyprland.toml "$old/noctalia/00-fedora-hyprland.toml"
echo x >"$old/noctalia/10-fedora-hyprland-local.toml"
echo '# Umbriel additions (not part of fedora-hyprland). Harmless under Hyprland.' >"$old/noctalia/20-umbriel.toml"
echo '# mine' >"$old/noctalia/40-mine.toml"
ln -s /home/u/.local/share/fedora-hyprland/config/noctalia/presets/waterfall.toml "$old/noctalia/30-preset.toml"
printf '# Umbriel config, translated from the fedora-hyprland Hyprland setup (x).\n[input.cursor]\ntheme = "Windows-Cursors"\n' >"$old/umbriel/config.toml"
printf '[preferred]\ndefault=umbriel;gtk\norg.freedesktop.impl.portal.Secret=kwallet\n' >"$old/xdg-desktop-portal/umbriel-portals.conf"
echo x >"$old/environment.d/60-fedora-hyprland-gpu.conf"
migrate_from_fedora_hyprland "$old"
assert_false "fedora-hyprland's Noctalia defaults are gone" test -e "$old/noctalia/00-fedora-hyprland.toml"
assert_false "its local file is gone"                      test -e "$old/noctalia/10-fedora-hyprland-local.toml"
assert_false "the trial's Noctalia additions are gone"     test -e "$old/noctalia/20-umbriel.toml"
assert_true  "your own Noctalia files stay"                test -e "$old/noctalia/40-mine.toml"
assert_eq "/repo/config/noctalia/presets/waterfall.toml" "$(readlink "$old/noctalia/30-preset.toml")" "the active look stays, from this repo"
assert_true  "the trial's Umbriel config is kept as a backup" grep -qF 'translated from' "$old/umbriel/config.toml.fedora-hyprland"
assert_true  "the new Umbriel config includes the defaults" grep -qF '/repo/config/umbriel/defaults.toml' "$old/umbriel/config.toml"
assert_true  "the cursor comes along" grep -qx 'theme = "Windows-Cursors"' "$old/umbriel/config.toml"
assert_true  "Flatpak passwords go to gnome-keyring" grep -qx 'org.freedesktop.impl.portal.Secret=gnome-keyring' "$old/xdg-desktop-portal/umbriel-portals.conf"
assert_false "the old GPU environment file is gone" test -e "$old/environment.d/60-fedora-hyprland-gpu.conf"
printf '# my own config\n' >"$old/umbriel/config.toml"
rm -f "$STATE_DIR/fedora-hyprland-migrated"
migrate_from_fedora_hyprland "$old"
assert_eq "# my own config" "$(cat "$old/umbriel/config.toml")" "a config you wrote yourself is never replaced"

# Looks: the preset names its wallpaper; without a running Noctalia only the link is set.
HOME="$tmp/home"; REPO_DIR="$PWD"; mkdir -p "$HOME"
assert_eq "$HOME/Pictures/Wallpapers/wallhaven-rq6j57.png" "$(preset_wallpaper config/noctalia/presets/glass.toml)" "a preset's wallpaper, ~ expanded"
assert_eq "" "$(preset_wallpaper "$tmp/missing.toml")" "no wallpaper for a missing preset"
# The wallpaper Noctalia starts with until you pick one: the look's, also in an update, where no look is chosen.
start_wall() { # HOME CHOICE
  # shellcheck disable=SC2016 # expanded by that bash
  env HOME="$1" PRESET_CHOICE="$2" PATH="$tmp/wbin:$PATH" bash -c 'source lib/common.sh; source lib/looks.sh; source lib/user.sh
    start_wallpaper "$1" "$HOME/walls" "$HOME/.config"' _ "$tmp/list.txt" 2>/dev/null
}
wh="$tmp/wh"; mkdir -p "$wh/.config/noctalia" "$tmp/wbin"; printf '#!/usr/bin/env bash\nexit 22\n' >"$tmp/wbin/curl"; chmod +x "$tmp/wbin/curl"
assert_eq "$wh/walls/one.jpg" "$(start_wall "$wh" "")" "without a look the first of the list"
assert_eq "$wh/Pictures/Wallpapers/graphite-dunes.jpg" "$(start_wall "$wh" graphite)" "with the look just chosen its own"
rm -r "$wh/Pictures"; ln -s "$PWD/config/noctalia/presets/graphite.toml" "$wh/.config/noctalia/30-preset.toml"
assert_eq "$wh/Pictures/Wallpapers/graphite-dunes.jpg" "$(start_wall "$wh" "")" "an update keeps the wallpaper of the look you have"
assert_true "and gets it first" test -s "$wh/Pictures/Wallpapers/graphite-dunes.jpg"
assert_eq "$wh/walls/one.jpg" "$(start_wall "$wh" off)" "\"off\" goes back to the first of the list"
ln -sfn /gone/config/noctalia/presets/neon.toml "$wh/.config/noctalia/30-preset.toml"; mkdir -p "$wh/Pictures/Wallpapers"; : >"$wh/Pictures/Wallpapers/wallhaven-je8p85.jpg"
assert_eq "$wh/Pictures/Wallpapers/wallhaven-je8p85.jpg" "$(start_wall "$wh" "")" "a look that was renamed: its successor's"
rm "$wh/Pictures/Wallpapers/wallhaven-je8p85.jpg"
assert_eq "$wh/walls/one.jpg" "$(start_wall "$wh" "")" "one that can't be downloaded: the first of the list, not an empty screen"
mkdir -p "$HOME/Pictures/Wallpapers" "$HOME/.config/umbriel"; : >"$HOME/Pictures/Wallpapers/graphite-dunes.jpg"
( pgrep() { return 1; }; apply_look_desktop() { echo "${1:-plain}" >"$tmp/desktop"; }; apply_preset graphite )
assert_eq "$PWD/config/noctalia/presets/graphite.toml" "$(readlink "$HOME/.config/noctalia/30-preset.toml")" "the chosen look is linked"
assert_true "its window style is written" grep -qx 'corner_radius = 12' "$HOME/.config/umbriel/look.toml"
assert_eq "$PWD/config/noctalia/presets/graphite.toml" "$(cat "$tmp/desktop")" "and its icons set"
( pgrep() { return 1; }; apply_look_desktop() { echo "${1:-plain}" >"$tmp/desktop"; }; apply_preset off )
assert_false "off removes the look" test -e "$HOME/.config/noctalia/30-preset.toml"
assert_true "off writes the plain window style" grep -qx 'corner_radius = 14' "$HOME/.config/umbriel/look.toml"
assert_eq "plain" "$(cat "$tmp/desktop")" "and the plain icons"
ln -sfn "$PWD/config/noctalia/presets/waterfall.toml" "$HOME/.config/noctalia/30-preset.toml"
move_renamed_look "$HOME/.config/noctalia/30-preset.toml" 2>/dev/null
assert_eq "$PWD/config/noctalia/presets/glass.toml" "$(readlink "$HOME/.config/noctalia/30-preset.toml")" "an active look that was replaced moves to its successor"
mkdir -p "$HOME/.local/state/noctalia"; printf '[desktop_widgets]\nwidget_order = ["neon_time"]\n[desktop_widgets.widget.neon_time]\ntype = "clock"\n' >"$HOME/.local/state/noctalia/settings.toml"
ln -sfn "$PWD/config/noctalia/presets/neon.toml" "$HOME/.config/noctalia/30-preset.toml"
msg=$(move_renamed_look "$HOME/.config/noctalia/30-preset.toml" 2>&1)
assert_eq "$PWD/config/noctalia/presets/mocha.toml" "$(readlink "$HOME/.config/noctalia/30-preset.toml")" "neon moves to mocha"
assert_true "and says so, and how to pick another" grep -q 'neon.*mocha.*noctalia-preset' <<<"$msg"
assert_eq "neon" "$(cat "$STATE_DIR/look-moved")" "the wallpaper follows when Noctalia runs"
assert_eq "" "$(grep neon_time "$HOME/.local/state/noctalia/settings.toml")" "neon's saved widgets are gone"
ln -sfn "$PWD/config/noctalia/presets/gone.toml" "$HOME/.config/noctalia/30-preset.toml"
move_renamed_look "$HOME/.config/noctalia/30-preset.toml"
assert_eq "$PWD/config/noctalia/presets/gone.toml" "$(readlink "$HOME/.config/noctalia/30-preset.toml")" "an unknown removed look is left for the broken-link check"
rm -f "$HOME/.config/noctalia/30-preset.toml"

# Compositor configs: written once, for the chosen compositors only; fedora-hyprland's Hyprland stub is replaced.
comp="$tmp/comp"; mkdir -p "$comp/hypr"; XKB_CONF="$tmp/kb.conf"
printf 'Section "InputClass"\n  Option "XkbLayout" "de"\n  Option "XkbVariant" "nodeadkeys"\nEndSection\n' >"$XKB_CONF"
printf 'require("/home/u/.local/share/fedora-hyprland/config/hypr/main.lua")("x")\n-- mine\n' >"$comp/hypr/hyprland.lua"
SOFTWARE_ITEMS="hyprland niri" setup_compositors "$comp" 2>/dev/null
assert_true  "niri gets its config"                 grep -qF "include \"$REPO_DIR/config/niri/defaults.kdl\"" "$comp/niri/config.kdl"
assert_true  "with the system keyboard layout"      grep -q 'layout "de"' "$comp/niri/config.kdl"
assert_true  "and its portal settings"              test -f "$comp/xdg-desktop-portal/niri-portals.conf"
assert_false "Umbriel isn't chosen, so no config"   test -e "$comp/umbriel/config.toml"
assert_true  "Hyprland loads this repo's defaults"  grep -qF "$REPO_DIR/config/hypr/main.lua" "$comp/hypr/hyprland.lua"
assert_true  "the old Hyprland stub is kept"        grep -qx -- '-- mine' "$comp/hypr/hyprland.lua.fedora-hyprland"
assert_true  "Hyprland gets the uwsm environment"   grep -qx 'export QT_QPA_PLATFORMTHEME=kde' "$comp/uwsm/env"

# A machine that had chosen MangoWC, which is gone: Umbriel takes over when nothing else is ticked.
retired() { ( SOFTWARE_ITEMS=$1 DEFAULT_SESSION=$2; if retire_mangowc 2>/dev/null; then echo "$SOFTWARE_ITEMS|$DEFAULT_SESSION|$(session_label)"; else echo unchanged; fi ); }
assert_eq "umbriel kitty firefox||Umbriel" "$(retired "mango kitty firefox" mango)" "only MangoWC: Umbriel instead"
assert_eq "niri kitty||niri" "$(retired "niri mango kitty" mango)" "MangoWC next to niri: niri stays"
assert_eq "unchanged" "$(retired "hyprland kitty" hyprland)" "without MangoWC nothing changes"

# Without Umbriel there is no Umbriel config to read, and without a desktop entry no default app: neither may stop the
# install (install.sh runs with set -e).
assert_eq "[]" "$(bash -c 'set -Eeuo pipefail; source lib/common.sh; source lib/user.sh; c=$(toml_value "$1/none.toml" input.cursor theme); echo "[$c]"' _ "$tmp")" "a missing config is no error"
assert_eq "[]" "$(bash -c 'set -Eeuo pipefail; source lib/common.sh; source lib/catalog.sh; source lib/user.sh; CAT_PACKAGES[kate]=no-such-package; d=$(app_desktop kate); echo "[$d]"')" "nor is an app without an entry"

# The config files setup_user copies: everything on a machine of its own; next to another desktop its GTK settings,
# default apps and KDE portals stay its own.
files=$(HOST_DESKTOP="" SOFTWARE_ITEMS="umbriel niri" user_config_files)
assert_true  "own machine: mimeapps.list"            grep -qx 'mimeapps.list mimeapps.list' <<<"$files"
assert_true  "own machine: GTK settings"             grep -qx 'gtk-3.0/settings.ini gtk-3.0/settings.ini' <<<"$files"
assert_true  "own machine: Plasma fallback portals"  grep -qx 'xdg-desktop-portal/kde-portals.conf xdg-desktop-portal/kde-portals.conf' <<<"$files"
files=$(HOST_DESKTOP=plasma SOFTWARE_ITEMS="umbriel niri" user_config_files)
assert_true  "alongside: ghostty's config"           grep -qx 'ghostty/config ghostty/config' <<<"$files"
assert_false "alongside: no mimeapps.list"           grep -q ' mimeapps.list$' <<<"$files"
assert_eq    $'mimeapps.list umbriel-mimeapps.list\nmimeapps.list niri-mimeapps.list' "$(grep mimeapps <<<"$files")" \
  "alongside: default apps per chosen compositor"
assert_false "alongside: no GTK settings"            grep -q gtk- <<<"$files"
assert_false "alongside: KWallet keeps the passwords" grep -q kde-portals <<<"$files"
files=$(HOST_DESKTOP=gnome SHARE_LOOK=yes SOFTWARE_ITEMS="umbriel" user_config_files)
assert_true  "shared look: GTK settings"             grep -qx 'gtk-4.0/settings.ini gtk-4.0/settings.ini' <<<"$files"
assert_eq    "umbriel" "$(SOFTWARE_ITEMS="firefox umbriel" compositor_desktops)" "only chosen compositors"

# A default picked with D next to another desktop also goes into the compositors' own lists.
printf '[Added Associations]\ntext/plain=a.desktop;\n\n[Default Applications]\ntext/html=firefox.desktop\ntext/plain=kate.desktop\n' >"$tmp/m.list"
set_mime_defaults "$tmp/m.list" brave.desktop text/html x-scheme-handler/http
assert_true  "an existing default is replaced"       grep -qx 'text/html=brave.desktop' "$tmp/m.list"
assert_true  "a missing one is added"                grep -qx 'x-scheme-handler/http=brave.desktop' "$tmp/m.list"
assert_true  "other defaults stay"                   grep -qx 'text/plain=kate.desktop' "$tmp/m.list"
assert_true  "other sections stay"                   grep -qx 'text/plain=a.desktop;' "$tmp/m.list"
assert_eq    1 "$(grep -c '^text/html=' "$tmp/m.list")" "no duplicate line"
printf '[Added Associations]\nimage/png=a.desktop;\n\n[Default Applications]\ntext/html=x.desktop\n\n[Removed Associations]\n' >"$tmp/m2.list"
set_mime_defaults "$tmp/m2.list" dolphin.desktop inode/directory
assert_eq    "inode/directory=dolphin.desktop" "$(sed -n '/^\[Default/,/^\[Removed/p' "$tmp/m2.list" | grep inode)" \
  "added inside its section, not after the next one"
set_mime_defaults "$tmp/new/m.list" kate.desktop text/plain
assert_eq    $'[Default Applications]\ntext/plain=kate.desktop' "$(cat "$tmp/new/m.list")" "a new file gets the section"
printf '[Added Associations]\nimage/png=a.desktop;\n' >"$tmp/m3.list"
set_mime_defaults "$tmp/m3.list" kate.desktop text/plain
assert_true  "a file without the section gets it"    grep -qx '\[Default Applications\]' "$tmp/m3.list"
assert_eq    "text/plain=kate.desktop" "$(tail -1 "$tmp/m3.list")" "with the default in it"
assert_eq    "text/html x-scheme-handler/http x-scheme-handler/https" "$(role_mime_types browser)" "the browser's types"
assert_true  "they match config/mimeapps.list"       grep -qx 'x-scheme-handler/https=org.mozilla.firefox.desktop' config/mimeapps.list

# State: answers and applied-once settings carry over from fedora-hyprland, once.
OLD_STATE_DIR="$tmp/st-old"; STATE_DIR="$tmp/st-new"; mkdir -p "$OLD_STATE_DIR"; : >"$OLD_STATE_DIR/declined-artcraft"
migrate_state
assert_true "a remembered no carries over" test -f "$STATE_DIR/declined-artcraft"
rm -f "$STATE_DIR/declined-artcraft"; migrate_state
assert_false "only the first run copies" test -f "$STATE_DIR/declined-artcraft"
finish
