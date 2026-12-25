#!/usr/bin/env bash
set -uo pipefail
cd "$(dirname "$0")/.." || exit 1
source tests/lib.sh
source lib/common.sh

tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT

printf 'ID=fedora\nVERSION_ID=44\n' >"$tmp/f44"
printf 'ID=fedora\nVERSION_ID=45\n' >"$tmp/f45"
printf 'ID=ubuntu\nVERSION_ID=24.04\n' >"$tmp/ubuntu"
assert_false "Fedora 44 is rejected: its Noctalia can't read the palettes" fedora_version_ok "$tmp/f44"
assert_true  "Fedora 45 is accepted" fedora_version_ok "$tmp/f45"
assert_false "Ubuntu is rejected"    fedora_version_ok "$tmp/ubuntu"

echo user >"$tmp/dest"; echo repo >"$tmp/src"
copy_once "$tmp/src" "$tmp/dest"
assert_eq "user" "$(cat "$tmp/dest")" "copy_once keeps an existing file"
copy_once "$tmp/src" "$tmp/new/dir/file"
assert_eq "repo" "$(cat "$tmp/new/dir/file")" "copy_once creates missing files and folders"

write_once "$tmp/dest" "generated"
assert_eq "user" "$(cat "$tmp/dest")" "write_once keeps an existing file"
write_once "$tmp/gen/file" "generated"
assert_eq "generated" "$(cat "$tmp/gen/file")" "write_once creates missing files"

STATE_DIR="$tmp/state"; CHOICES_FILE="$STATE_DIR/choices"
source lib/catalog.sh
SOFTWARE_ITEMS="firefox zen" DEFAULT_BROWSER=zen; save_choices
unset SOFTWARE_ITEMS DEFAULT_BROWSER; load_choices
assert_eq "firefox zen" "${SOFTWARE_ITEMS:-}" "saved apps load again"
assert_eq "zen" "${DEFAULT_BROWSER:-}" "the default browser loads again"
SOFTWARE_ITEMS="kitty"; load_choices
assert_eq "kitty" "$SOFTWARE_ITEMS" "a choice from the environment wins"
SOFTWARE_ITEMS=""; save_choices; unset SOFTWARE_ITEMS; load_choices
assert_false "no apps stays no apps" item_on firefox
rm -f "$CHOICES_FILE"; unset SOFTWARE_ITEMS DEFAULT_BROWSER
assert_true "without a choice the catalog defaults apply" item_on firefox
assert_false "and apps that aren't defaults stay off" item_on brave

ANSWER_home_snapshots=yes
assert_true "an answer from the TUI is a yes" ask_once home-snapshots "Q?" n
ANSWER_artcraft=no
assert_false "an answer from the TUI is a no" ask_once artcraft "Q?" y
assert_true "the TUI's no is remembered for plain runs" test -f "$STATE_DIR/declined-artcraft"
ANSWER_artcraft=yes
assert_true "a later yes in the TUI wins over a remembered no" ask_once artcraft "Q?" n
assert_false "and forgets the no" test -f "$STATE_DIR/declined-artcraft"
unset ANSWER_home_snapshots ANSWER_artcraft

ASSUME=yes; assert_true  "ASSUME=yes answers yes" ask "Question?" n
ASSUME=no;  assert_false "ASSUME=no answers no"   ask "Question?" y

STATE_DIR="$tmp/state"
ASSUME=no;  assert_false "ask_once: a no is returned"        ask_once demo "Question?" y
ASSUME=yes; assert_false "ask_once: a remembered no is kept" ask_once demo "Question?" y
ASSUME=yes; assert_true  "ask_once: other keys still ask"    ask_once other "Question?" n
unset ASSUME

kernels=$'6.19.8-300.fc45.x86_64\n7.0.2-200.fc45.x86_64\n6.19.10-300.fc45.x86_64'
assert_eq "7.0.2-200.fc45.x86_64" "$(newest_version <<<"$kernels")" "newest kernel wins by version, not by text"

# An app that can't be installed is listed and doesn't stop the install. Run under set -e with an ERR trap, as in install.sh.
try() {
  STATE_DIR="$tmp/try" bash -c 'set -Eeuo pipefail
    source lib/common.sh; STATE_DIR=$1; trap "echo TRAP" ERR
    good() { echo good; }; bad() { false; echo "went on"; }
    STEP_FN=install_apps
    try_app one One good; try_app two "Two, too" bad; try_app "" "a source" bad
    STEP_FN=install_flatpaks; try_app two "Two, too" bad; try_app three Three bad
    echo "$-" | grep -q e && echo "still strict"; trap -p ERR | grep -q TRAP && echo "trap kept"
    failed_labels; failed_has two && echo "has two"; failed_has one || echo "not one"
    failed_forget install_flatpaks; echo "left: $(failed_labels)"
    failed_forget install_apps; [[ -e "$STATE_DIR/not-installed" ]] || echo clean' _ "$tmp/try" 2>/dev/null
}
tmp=${tmp:-$(mktemp -d)}
assert_eq $'good\nstill strict\ntrap kept\nTwo, too\nThree\nhas two\nnot one\nleft: Two, too\nclean' "$(try)" "failed apps are listed once, per step, and nothing stops"
rm -rf "$tmp/try"
finish
