#!/usr/bin/env bash
set -uo pipefail
cd "$(dirname "$0")/.." || exit 1
source tests/lib.sh
source lib/common.sh
source lib/apps.sh

tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
file=tests/fixtures/sums/hello.AppImage
good=$(sha256sum "$file" | cut -d' ' -f1)
printf '%s  hello.AppImage\n%s  other.deb\n' "$good" "0000" >"$tmp/good.txt"
printf '%s  hello.AppImage\n' "deadbeef" >"$tmp/bad.txt"
printf '%s  other.deb\n' "$good" >"$tmp/absent.txt"
assert_true  "matching checksum is accepted"       sha256_ok "$file" "$tmp/good.txt"
assert_false "wrong checksum is rejected"          sha256_ok "$file" "$tmp/bad.txt"
assert_false "file missing from SHA256SUMS fails"  sha256_ok "$file" "$tmp/absent.txt"

HOME="$tmp" write_desktop_entry demo "Demo App" "/opt/demo --flag" demo-icon "Graphics;"
entry=$(cat "$tmp/.local/share/applications/demo.desktop")
assert_true "desktop entry has Exec" grep -qx 'Exec=/opt/demo --flag' <<<"$entry"
assert_true "desktop entry has Name" grep -qx 'Name=Demo App' <<<"$entry"
# Marcellus: only the pinned file is accepted.
curl() { while [[ $# -gt 0 ]]; do if [[ "$1" == -o ]]; then echo "not the font" >"$2"; fi; shift; done; }
MARCELLUS_FILE="$tmp/fonts/Marcellus-Regular.ttf"
install_marcellus >/dev/null 2>&1
assert_false "a font file with another checksum is refused" test -e "$MARCELLUS_FILE"
assert_false "and leaves nothing behind" test -e "$MARCELLUS_FILE.part"
unset -f curl
# The Colloid icons: a pinned tag; once installed at that tag, nothing is downloaded again.
assert_true "Colloid is pinned to a tag" grep -qE '^ICON_THEME_TAG="[0-9]{4}-[0-9]{2}-[0-9]{2}"' lib/apps.sh
mkdir -p "$tmp/icons/Colloid-Dark"; echo "$ICON_THEME_TAG" >"$tmp/icons/Colloid-Dark/.fedora-noctalia-setup-tag"
# shellcheck disable=SC2016 # the inner bash expands $1
assert_true "at the pinned tag it isn't downloaded again" bash -c \
  'source lib/common.sh; source lib/apps.sh; ICON_DIR=$1; git() { exit 7; }; install_icon_theme' _ "$tmp/icons"
echo 2000-01-01 >"$tmp/icons/Colloid-Dark/.fedora-noctalia-setup-tag"
# shellcheck disable=SC2016 # the inner bash expands $1
assert_false "an older one is" bash -c \
  'source lib/common.sh; source lib/apps.sh; ICON_DIR=$1; git() { exit 7; }; install_icon_theme' _ "$tmp/icons"

# A download that fails doesn't stop the others. Not "( ... ) ||": there bash ignores the set -e that try_app relies on.
(
  before=$FAILS STATE_DIR=$(mktemp -d) SOFTWARE_ITEMS="jetbrains claude"
  source lib/catalog.sh
  for id in $(chosen_items); do eval "${CAT_PACKAGES[$id]}() { echo $id; }"; done
  first=$(chosen_items | head -1); eval "${CAT_PACKAGES[$first]}() { false; echo went on; }"
  # shellcheck disable=SC2317,SC2329 # called by install_apps
  install_nerd_font() { return 1; }; install_marcellus() { :; }; install_cursors() { :; }; install_icon_theme() { echo last; }
  out=$(install_apps 2>/dev/null)
  assert_eq "$(chosen_items | tail -1) last" "$(tr '\n' ' ' <<<"$out" | sed 's/ $//')" "the other apps are installed"
  assert_eq "${CAT_LABEL[$first]},JetBrains Mono Nerd Font" "$(failed_labels | paste -sd,)" "what failed is listed"
  assert_false "its service isn't switched on" item_ready "$first"
  rm -rf "$STATE_DIR"
  [[ $FAILS -eq $before ]]
)
# shellcheck disable=SC2181 # see above
if [[ $? -ne 0 ]]; then FAILS=$((FAILS + 1)); fi
finish
