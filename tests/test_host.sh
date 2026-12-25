#!/usr/bin/env bash
# Installing next to another desktop: what is found, what is remembered and what is left alone.
set -uo pipefail
cd "$(dirname "$0")/.." || exit 1
source tests/lib.sh
source lib/common.sh
source lib/catalog.sh
source lib/host.sh
source lib/user.sh
source lib/packages.sh
source lib/system.sh

tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
STATE_DIR="$tmp/state" CHOICES_FILE="$tmp/state/choices" OLD_STATE_DIR="$tmp/old" HOST_FILE="$tmp/state/host-desktop"
mkdir -p "$tmp/ws" "$tmp/xs"

# What is found.
: >"$tmp/ws/umbriel.desktop"
assert_eq "" "$(host_scan "$tmp/ws" "$tmp/xs")" "our own compositors are no other desktop"
: >"$tmp/ws/gnome.desktop"; : >"$tmp/ws/gnome-wayland.desktop"
assert_eq "gnome GNOME" "$(host_scan "$tmp/ws" "$tmp/xs")" "GNOME is found by its session file"
rm "$tmp/ws/gnome"*.desktop; : >"$tmp/xs/xfce.desktop"
assert_eq "xfce Xfce" "$(host_scan "$tmp/ws" "$tmp/xs")" "an X11-only desktop too"
rm "$tmp/xs/xfce.desktop"; : >"$tmp/ws/plasma.desktop"

# What is remembered.
HOST_SESSION_DIRS="$tmp/ws $tmp/xs" host_detect
assert_eq "plasma|KDE Plasma" "$HOST_DESKTOP|$HOST_LABEL" "a fresh run finds Plasma"
assert_true "and installs next to it" alongside
host_remember
assert_eq "plasma KDE Plasma" "$(cat "$HOST_FILE")" "the first run remembers it"
rm "$tmp/ws/plasma.desktop"
HOST_SESSION_DIRS="$tmp/ws $tmp/xs" host_detect
assert_eq "plasma" "$HOST_DESKTOP" "later runs read the answer instead of scanning"
rm -f "$HOST_FILE"; mkdir -p "$STATE_DIR"; echo 'items=umbriel plasma' >"$CHOICES_FILE"; : >"$tmp/ws/plasma.desktop"
HOST_SESSION_DIRS="$tmp/ws $tmp/xs" host_detect
assert_eq "" "$HOST_DESKTOP" "a machine set up here before: its Plasma is our fallback, no other desktop"
host_remember
assert_eq "none" "$(cat "$HOST_FILE")" "and that is remembered too"
rm -f "$HOST_FILE" "$CHOICES_FILE"; mkdir -p "$OLD_STATE_DIR"
HOST_SESSION_DIRS="$tmp/ws $tmp/xs" host_detect
assert_eq "" "$HOST_DESKTOP" "a fedora-hyprland machine moving over has no other desktop either"
rmdir "$OLD_STATE_DIR"

# What is left alone next to it.
HOST_DESKTOP=gnome HOST_LABEL=GNOME
unset LOGIN_SCREEN SHARE_LOOK DEFAULTS_CHANGED
assert_false "GDM stays unless chosen" noctalia_greeter_wanted
assert_false "GNOME's look stays unless shared" look_shared
LOGIN_SCREEN=noctalia SHARE_LOOK=yes
assert_true "the Noctalia login screen when chosen" noctalia_greeter_wanted
assert_true "the look everywhere when chosen" look_shared
unset LOGIN_SCREEN SHARE_LOOK
DEFAULTS_CHANGED="browser"
assert_true "a default you picked is set" default_changed browser
assert_false "the others stay GNOME's" default_changed files
templates=$(noctalia_templates_toml config/noctalia/00-fedora-noctalia.toml)
assert_true "the templates are listed again" grep -q '^builtin_ids = \[' <<<"$templates"
assert_false "without GTK 3"            grep -q '"gtk3"' <<<"$templates"
assert_false "without GTK 4"            grep -q '"gtk4"' <<<"$templates"
assert_false "without the KDE scheme"   grep -q '"kcolorscheme"' <<<"$templates"
assert_true "GNOME's own dark or light mode stays" grep -qx "sync_color_scheme = false" <<<"$templates"
assert_true "the terminals keep theirs" grep -q '"ghostty"' <<<"$templates"
assert_eq "$(sed -n 's/^builtin_ids *= *\[\(.*\)\].*/\1/p' config/noctalia/00-fedora-noctalia.toml | tr ',' '\n' | grep -c .)" \
  "$(($(sed -n 's/^builtin_ids = \[\(.*\)\]/\1/p' <<<"$templates" | tr ',' '\n' | grep -c .) + 3))" "only those three are left out"
SHARE_LOOK=yes
assert_eq "" "$(noctalia_templates_toml config/noctalia/00-fedora-noctalia.toml)" "a shared look keeps every template"
unset SHARE_LOOK
assert_false "Plasma's KWallet stays on" grep -q kwalletrc <<<"$(kde_settings Classic-pointer 32 plasma)"
assert_true "on a machine of its own KWallet goes off (gnome-keyring is the keyring)" grep -q kwalletrc <<<"$(kde_settings Classic-pointer 32 "")"
assert_eq "umbriel ghostty luciole" "$(default_items | paste -sd' ')" "only the tiling desktop, a terminal and a file manager are ticked"
assert_false "no second fallback desktop by default" grep -qxE 'plasma|gnome' <<<"$(default_items)"
( unset SOFTWARE_ITEMS; ! item_on plasma ) && r=0 || r=1
assert_eq 0 "$r" "Plasma isn't installed next to GNOME unless ticked"

# No app is removed next to another desktop, and its login screen isn't touched.
: >"$tmp/sudo.log"
sudo() { echo "sudo $*" >>"$tmp/sudo.log"; }
# shellcheck disable=SC2032 # stand-ins for rpm and sudo
rpm() { echo gnome-text-editor; }
remove_replaced_apps
assert_false "nothing removed" grep -q 'dnf remove' "$tmp/sudo.log"
assert_true "and not asked again" test -f "$STATE_DIR/replaced-packages-removed"
write_root() { echo "write $1" >>"$tmp/sudo.log"; }
: >"$tmp/sudo.log"
setup_greeter
assert_false "GDM stays the login screen" grep -qE 'greetd|disable gdm' "$tmp/sudo.log"
assert_true "the machine still boots to it" grep -q 'set-default graphical.target' "$tmp/sudo.log"

# Without another desktop nothing changes from before.
HOST_DESKTOP="" HOST_LABEL=""
assert_true "the Noctalia login screen" noctalia_greeter_wanted
assert_true "the look everywhere" look_shared
assert_true "every default" default_changed files
assert_true "the recommended apps" grep -qx steam <<<"$(default_items)"
assert_true "the Plasma fallback by default" grep -qx plasma <<<"$(default_items)"

# The choices file keeps both answers.
LOGIN_SCREEN=noctalia SHARE_LOOK=no SOFTWARE_ITEMS="umbriel"
save_choices
unset LOGIN_SCREEN SHARE_LOOK SOFTWARE_ITEMS
load_choices
assert_eq "noctalia|no" "$LOGIN_SCREEN|$SHARE_LOOK" "the login screen and look answers are saved"
finish
