#!/usr/bin/env bash
# The TUI's pure parts and its screens, rendered at a fixed size without a terminal.
set -uo pipefail
cd "$(dirname "$0")/.." || exit 1
source tests/lib.sh
source lib/common.sh
# shellcheck source=/dev/null
for lib in lib/*.sh; do [[ "$lib" == lib/common.sh ]] || source "$lib"; done

tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
STATE_DIR="$tmp/state" LOG_FILE="$tmp/install.log" HOME="$tmp/home"
STEPS=("Language, keyboard|setup_locale" "Packages|install_packages" "NVIDIA|setup_nvidia")
TUI_GPU=none

assert_eq "truecolor" "$(tui_color_mode xterm-256color truecolor)" "COLORTERM=truecolor gets true color"
assert_eq "256" "$(tui_color_mode xterm-256color '')" "a 256-color terminal gets 256 colors"
assert_eq "16" "$(tui_color_mode linux '')" "the Linux console gets 16 colors"
assert_eq "16" "$(tui_hex256 000000)" "black is xterm color 16"
assert_eq "231" "$(tui_hex256 FFFFFF)" "white is xterm color 231"
assert_eq "222" "$(tui_hex256 E6B450)" "Ayu's accent maps into the color cube"

wrapped=$(tui_wrap 20 "one two three four five six seven eight nine ten")
assert_eq "0" "$(awk 'length > 20' <<<"$wrapped" | wc -l)" "wrapped lines fit the width"
assert_eq "one two three four five six seven eight nine ten" "$(tr '\n' ' ' <<<"$wrapped" | sed 's/ $//')" "wrapping keeps every word"
assert_eq "a*b" "$(tui_wrap 10 'a*b')" "wrapping doesn't expand globs"

tui_glyphs linux
assert_eq "+" "$G_DONE" "the Linux console gets ASCII marks"
tui_glyphs xterm-256color
assert_eq "✓" "$G_DONE" "terminals get symbols"

# Screens at 80x24, the smallest size the TUI draws.
tui_colors 16
tui_size() { TUI_H=24 TUI_W=80 TUI_C0=$((TUI_SB + 3)) TUI_CW=$((TUI_W - TUI_SB - 4)) TUI_R0=3 TUI_R1=$((TUI_H - 2)); }
tui_size
TUI_SYSTEM="Fedora Linux 45" TUI_LOCALE=en_US.UTF-8 TUI_LAYOUT=us TUI_TZ=UTC TUI_ROOT_FS=btrfs TUI_HOME_FS=btrfs
TUI_LAPTOP=1 TUI_GPU=none TUI_DM="" TUI_MIGRATE=""
unset SOFTWARE_ITEMS DRIVER_ITEMS
hw_scan "8086 46a8 0300" "04f3 0c7e ff," "HP" ""
tui_pages
tui_defaults
assert_true  "default apps start ticked"           test -n "${TUI_ON[firefox]}"
assert_false "other apps start unticked"           test -n "${TUI_ON[brave]}"
assert_eq "23" "${#TUI_WIZARD[@]}" "welcome, 14 menus, drivers, extras, monitors, look, keybindings, review, install, done"
# shellcheck disable=SC2153 # set by tui_pages
assert_eq "menu:desktop" "${TUI_PAGES[1]}" "the compositors come first"
assert_eq "umbriel" "${TUI_DEFAULT[session]}" "Umbriel starts as the login session"
TUI_PAGE=1; TUI_SEL=0; KEY=space; tui_list_key
assert_true "the last compositor can't be unticked" test -n "${TUI_ON[umbriel]}"
TUI_SEL=2; KEY=d; tui_list_key
assert_eq "niri" "${TUI_DEFAULT[session]}" "D picks the login session"
TUI_SEL=0; KEY=space; tui_list_key
assert_false "with niri ticked, Umbriel can go"     test -n "${TUI_ON[umbriel]}"
KEY=space; tui_list_key; TUI_SEL=2; KEY=space; tui_list_key; TUI_DEFAULT[session]=umbriel
TUI_PAGE=2; TUI_SEL=0; KEY=space; tui_list_key; KEY=space; tui_list_key
assert_eq "ghostty" "${TUI_DEFAULT[terminal]}" "Ghostty starts as the default terminal"
assert_true "the scanned Intel driver starts ticked" test -n "${TUI_ON[intel-graphics]}"
assert_true "fingerprint login starts on where a reader was found" test -n "${TUI_ON[fingerprint]}"
assert_eq "glass" "$PRESET_CHOICE" "a new install starts with the glass look"

# shellcheck disable=SC2001 # a regex, not a fixed string
plain() { sed -e 's/\x1b\[[0-9;?]*[A-Za-z]/ /g' <<<"$TUI_BUF"; }
TUI_BTN=0; tui_screen_welcome
assert_true "welcome greets"                        grep -q "Welcome" <<<"$(plain)"
assert_false "no migration box on a new machine"    grep -q "fedora-hyprland found" <<<"$(plain)"
TUI_PAGE=4; TUI_SEL=0; TUI_TOP=0; tui_screen_list
assert_true "the browser menu lists Helium"         grep -q "Helium" <<<"$(plain)"
assert_true "and says where it comes from"          grep -q "Terra" <<<"$(plain)"
TUI_SEL=6; KEY=d; tui_list_key
assert_eq "vivaldi" "${TUI_DEFAULT[browser]}" "D makes the highlighted browser the default"
assert_true "and ticks it"                          test -n "${TUI_ON[vivaldi]}"
KEY=space; tui_list_key
assert_eq "firefox" "${TUI_DEFAULT[browser]}" "unticking the default falls back to the next ticked one"
TUI_SEL=0; KEY=space; tui_list_key
assert_eq "" "${TUI_DEFAULT[browser]}" "no browser ticked, no default"
KEY=space; tui_list_key
TUI_PAGE=12; TUI_SEL=19; TUI_TOP=0; tui_screen_list
assert_true "a long menu scrolls to the cursor"     grep -q "Julia" <<<"$(plain)"
TUI_PAGE=15; TUI_SEL=0; TUI_TOP=0; tui_screen_list
assert_true "the drivers page shows the scan"       grep -q "Intel graphics" <<<"$(plain)"
hw_scan "" "" "" ""; TUI_SEL=0; tui_screen_list
assert_true "a machine without extra drivers says so" grep -q "Nothing extra needed" <<<"$(plain)"
KEY=space; tui_list_key
assert_eq "15" "$TUI_PAGE" "keys on an empty drivers page don't fail"
hw_scan "8086 46a8 0300" "04f3 0c7e ff," "HP" ""

TUI_ON[steam]="" TUI_ON[docker]=""
TUI_PAGE=20; tui_plan
# shellcheck disable=SC2153 # set by tui_plan
assert_false "no Steam once it is unticked"         grep -qx steam < <(printf '%s\n' "${TUI_PKGS[@]}")
assert_false "no Docker repo once Docker is unticked" grep -qx docker < <(printf '%s\n' "${TUI_REPOS[@]}")
tui_screen_review
assert_true "the review counts the packages"        grep -q "${#TUI_PKGS[@]}" <<<"$(plain)"
assert_true "the review names the default browser"  grep -q "Firefox" <<<"$(plain)"

TUI_OFF_WHY=() TUI_ON[home-snapshots]=1 TUI_ON[grub-btrfs]="" TUI_ON[nvidia]="" TUI_ON[intel-graphics]=1
before=$FAILS
(
  tui_answers
  assert_eq "yes" "$ANSWER_home_snapshots" "a ticked extra becomes a yes"
  assert_eq "no" "$ANSWER_grub_btrfs" "an unticked extra becomes a no"
  assert_eq "firefox" "$DEFAULT_BROWSER" "the default browser goes to the install steps"
  assert_true "the chosen apps go to the install steps" grep -q "firefox" <<<"$SOFTWARE_ITEMS"
  assert_true "the chosen drivers go to the install steps" grep -q "intel-graphics" <<<"$DRIVER_ITEMS"
  assert_eq "no" "$NVIDIA" "an unticked NVIDIA driver is skipped"
  assert_eq "yes" "$ASSUME" "the steps never wait for an answer"
  [[ $FAILS -eq $before ]]
) || FAILS=$((FAILS + 1))

printf '%s\n' '==> Packages' '[ 98/157] Installing umbriel' >"$LOG_FILE"
TUI_STATE=("done" run skip) TUI_STEP=1 TUI_LOG_START=0
tui_screen_install
assert_true "the install shows dnf's counter"       grep -q "98 of 157" <<<"$(plain)"
assert_true "as a percentage too"                   grep -q "62%" <<<"$(plain)"
assert_true "the step in words"                    grep -q "Installing packages" <<<"$(plain)"
assert_true "a tip while it runs"                  grep -q "While you wait" <<<"$(plain)"
assert_true "skipped steps say why"                grep -q "not needed" <<<"$(plain)"
assert_eq "2" "$TUI_DONE_STEPS" "done and skipped steps count as finished"

# A step that fails stops the install, at the command that failed. Run the way tui_main does, under set -e.
steps() {
  LOG_FILE="$tmp/steps.log" bash -c 'set -Eeuo pipefail
    source lib/common.sh; for l in lib/*.sh; do [[ $l == lib/common.sh ]] || source "$l"; done
    LOG_FILE=$1; tui_draw() { return 1; }; tui_read_key() { KEY="" KEY_CHAR=""; sleep 0.05; }
    good() { echo good; }; bad() { false; echo "went on"; }; after() { echo "next step"; }
    STEPS=("One|good" "Two|$2" "Three|after"); tui_install; echo "$TUI_OK ${TUI_STATE[*]}"' _ "$tmp/steps.log" "$1"
}
assert_eq "yes done done done" "$(steps good)" "every step worked"
: >"$tmp/steps.log"
assert_eq "no done fail todo" "$(steps bad)" "a failed step is reported, the ones after it don't run"
assert_false "and it stops at the failed command" grep -q 'went on' "$tmp/steps.log"
# Try again goes on at the failed step; the finished ones before it aren't run twice.
retry() {
  bash -c 'set -Eeuo pipefail
    source lib/common.sh; for l in lib/*.sh; do [[ $l == lib/common.sh ]] || source "$l"; done
    LOG_FILE=$1/log STATE_DIR=$1; tui_draw() { :; }; tui_read_key() { KEY="" KEY_CHAR=""; sleep 0.05; }
    one() { echo ran-one; }; two() { [[ -e $STATE_DIR/fixed ]]; echo ran-two; }; three() { echo ran-three; }
    STEPS=("One|one" "Two|two" "Three|three"); tui_install; echo "$TUI_OK"; : >"$STATE_DIR/fixed"
    tui_install "$(tui_retry_from "$TUI_OK")"; echo "$TUI_OK ${TUI_STATE[*]} $(grep -c ran-one "$LOG_FILE")$(grep -c ran-three "$LOG_FILE")"' _ "$1"
}
mkdir -p "$tmp/retry"
assert_eq $'no\nyes done done done 11' "$(retry "$tmp/retry")" "Try again goes on at the failed step"
assert_false "tui_install is never called in a condition, where set -e is off" grep -nE '(if|!|&&|\|\|) *tui_install *(;|$|&&|\|\|)|^ *tui_install *(&&|\|\|)' lib/tui.sh

# "No" to fingerprint login or the NVIDIA driver is remembered, so update doesn't ask again.
remember_no() {
  STATE_DIR="$tmp/no" TUI_OFF_WHY=() HW_FOUND=([nvidia]="NVIDIA GPU") TUI_ON[fingerprint]="" TUI_ON[nvidia]=""
  tui_remember_no
  assert_true "both are remembered" test -f "$STATE_DIR/declined-fingerprint" -a -f "$STATE_DIR/declined-nvidia"
  TUI_ON[fingerprint]=1 TUI_ON[nvidia]=1; tui_remember_no
  assert_false "and forgotten when ticked again" test -f "$STATE_DIR/declined-fingerprint" -o -f "$STATE_DIR/declined-nvidia"
  HW_FOUND=() TUI_OFF_WHY=([fingerprint]="no reader found") TUI_ON[fingerprint]="" TUI_ON[nvidia]=""; tui_remember_no
  assert_false "what wasn't offered is no answer" test -f "$STATE_DIR/declined-fingerprint" -o -f "$STATE_DIR/declined-nvidia"
}
before=$FAILS
(remember_no; [[ $FAILS -eq $before ]]) || FAILS=$((FAILS + 1))

# The Look page scrolls: at 80x24 its list is longer than the screen.
TUI_PAGE=18; PRESET_CHOICE=glass; tui_goto 18
for i in "${!TUI_PRESETS[@]}"; do
  TUI_SEL=$i; tui_screen_look; name=${TUI_PRESETS[i]}
  name=$(look_label "$name")
  assert_true "the Look page shows $name when it is picked" grep -qE "(> *\(.\)|▸ *[◉○]) *${name//[()]/.}" <<<"$(plain)"
done
assert_true "plain Noctalia is one of them" grep -qw noctalia <<<"${TUI_PRESETS[*]}"
assert_false "a new install isn't offered no look at all" grep -qw off <<<"${TUI_PRESETS[*]}"
PRESET_CHOICE=noctalia; tui_screen_review
assert_true "the review names it" grep -qE "look: +noctalia" <<<"$(plain)"
# Who has no look keeps that until they pick one.
mkdir -p "$HOME/.config/noctalia"; : >"$HOME/.config/noctalia/10-fedora-noctalia-local.toml"
assert_eq "off" "$(tui_current_look)" "an install without a look starts with none"
TUI_NO_LOOK=1 PRESET_CHOICE=off; tui_goto 18; tui_screen_look
assert_true "and finds it on the Look page" grep -q "none, plain Ayu" <<<"$(plain)"
TUI_NO_LOOK=""
ln -s "$PWD/config/noctalia/presets/hanami.toml" "$HOME/.config/noctalia/30-preset.toml"
assert_eq "hanami" "$(tui_current_look)" "one with a look with that"
ln -sfn /gone/config/noctalia/presets/neon.toml "$HOME/.config/noctalia/30-preset.toml"
assert_eq "mocha" "$(tui_current_look)" "a renamed one with its successor"
rm -r "$HOME/.config/noctalia"
assert_eq "glass" "$(tui_current_look)" "a new one with glass"
PRESET_CHOICE=glass

# The keybindings page: change one, refuse a taken key, reset.
kb_load
TUI_PAGE=19; TUI_SEL=0; TUI_TOP=0; TUI_KB_EDIT=""; tui_screen_keys
assert_true "the keybindings page lists Close window" grep -q "Close window" <<<"$(plain)"
KEY=enter KEY_CHAR=""; tui_keys_key
for c in s u p e r + y; do KEY=other KEY_CHAR=$c; tui_keys_key; done
KEY=enter KEY_CHAR=""; tui_keys_key
assert_eq "Super+Y" "${KB_KEY[close]}" "typed keys are saved, in the table's spelling"
KEY=enter KEY_CHAR=""; tui_keys_key
for c in S u p e r + W; do KEY=other KEY_CHAR=$c; tui_keys_key; done
KEY=enter KEY_CHAR=""; tui_keys_key
assert_eq "Super+Y" "${KB_KEY[close]}" "a key another action uses is refused"
assert_true "and the page says which one" grep -q "Browser" <<<"$TUI_KB_MSG"
KEY=other KEY_CHAR=r; tui_keys_key
assert_eq "Super+Q" "${KB_KEY[close]}" "R restores the default"
assert_true "every action goes to the install steps" grep -q "^close=Super+Q;" <<<"$(tui_keybind_overrides)"

# The monitors page: a docked laptop, rotate, move, the laptop's docked behaviour.
source tests/edid.sh
drm="$tmp/drm"
fake_monitor "$drm" eDP-1 1920x1200 CSO 1506 "" "" 30
fake_monitor "$drm" DP-5 2560x1440 HPN 3A47 "HP E27q G5" CNK2210ABC 60
mon_scan "$drm"; mon_defaults
TUI_PAGE=17; TUI_SEL=0; tui_screen_monitors
assert_true "the monitors page lists the HP monitor" grep -q "HP E27q G5" <<<"$(plain)"
KEY=other KEY_CHAR=r; tui_monitors_key
assert_eq "90" "${MON_ROT[DP-5]}" "R turns the highlighted monitor"
KEY=right KEY_CHAR=""; tui_monitors_key
assert_eq "eDP-1 DP-5" "${MON_ORDER[*]}" "the arrows move it along the row"
KEY=other KEY_CHAR=l; tui_monitors_key
assert_eq "off" "$MON_LAPTOP_DOCKED" "L switches the laptop screen while docked"
TUI_SEL=0; KEY=space KEY_CHAR=" "; tui_monitors_key; TUI_SEL=1; KEY=space KEY_CHAR=" "; tui_monitors_key
assert_true "the last screen that is on stays on" test -n "${MON_ON[DP-5]}"
assert_true "a change is saved at install" test -n "$TUI_MON_CHANGED"
# The redesign: grouped steps, plain-language pages, clicks, help, the quit question, quick install, previews.
TUI_PAGE=4; TUI_SEL=0; TUI_TOP=0; tui_screen_list
assert_true "the sidebar opens the current group"   grep -q "SOFTWARE" <<<"$(plain)"
assert_true "and folds the others into a line"      grep -q "Look & keys" <<<"$(plain)"
assert_true "the page says what it is for"          grep -q "links open in" <<<"$(plain)"
assert_true "ticked apps are counted"               grep -qE "[0-9]+ of 10 ticked" <<<"$(plain)"
row=$(printf '%s\n' "${TUI_HITS[@]}" | awk '$4 == "row" && $5 == 1 {print $1; exit}')
before=${TUI_ON[chromium]:-}
MOUSE_Y=$row MOUSE_X=$((TUI_C0 + 4)); KEY=click; tui_click
assert_eq "space|1" "$KEY|$TUI_SEL" "a click on a row picks it and ticks it"
tui_list_key
assert_false "chromium changed" test "${TUI_ON[chromium]:-}" == "$before"
step=$(printf '%s\n' "${TUI_HITS[@]}" | awk '$4 == "goto" && $5 == 2 {print $1; exit}')
MOUSE_Y=$step MOUSE_X=4; KEY=click; tui_click
assert_eq "2" "$TUI_PAGE" "a click on a step in the sidebar opens it"
TUI_PAGE=4; tui_screen_list
MOUSE_Y=$TUI_H MOUSE_X=$(( $(printf '%s\n' "${TUI_HITS[@]}" | awk -v h="$TUI_H" '$1 == h && $4 == "key" && $5 == "enter" {print $2; exit}') + 1 ))
KEY=click; tui_click
assert_eq "enter" "$KEY" "the keys in the footer can be clicked"
MOUSE_Y=1 MOUSE_X=1; KEY=click; tui_click
assert_eq "" "$KEY" "a click on nothing does nothing"
tui_read_key 1 <<<$'\e[<0;12;7M'
assert_eq "click|12|7" "$KEY|$MOUSE_X|$MOUSE_Y" "a mouse click is read"
tui_read_key 1 <<<$'\e[<65;12;7M'
assert_eq "down" "$KEY" "the wheel scrolls"
tui_read_key 1 <<<$'\e[<0;12;7m'
assert_eq "other" "$KEY" "a release is no click"

TUI_FOOT_HELP=1 TUI_DIM=1; tui_screen_list; TUI_DIM=""; tui_overlay_help; TUI_FOOT_HELP=""
assert_true "? explains the keys"                   grep -q "tick or untick" <<<"$(plain)"
assert_true "and the words"                         grep -q "Compositor" <<<"$(plain)"
TUI_OVERLAY=quit TUI_QBTN=1 KEY=enter KEY_CHAR=""
assert_true "Stay keeps the installer open" tui_overlay_key
assert_eq "" "$TUI_OVERLAY" "and closes the question"
TUI_OVERLAY=quit TUI_QBTN=0 KEY=enter
assert_false "Quit quits" tui_overlay_key
TUI_OVERLAY=quit KEY=other KEY_CHAR=n
tui_overlay_key; assert_eq "" "$TUI_OVERLAY" "n stays too"
TUI_OVERLAY=""
TUI_QUICK=1 TUI_PAGE=20; tui_review_back
assert_eq "0" "$TUI_PAGE" "back from a quick install's review goes to the welcome screen"
TUI_QUICK="" TUI_PAGE=20; tui_review_back
assert_eq "19" "$TUI_PAGE" "otherwise to the page before"

# V: straight to the review from any page, and back to that page.
TUI_PAGE=4; TUI_SEL=0; TUI_TOP=0; tui_screen_list
assert_true "the pages show the V key at 80 columns" grep -q "review" < <(tail -c 400 <<<"$(plain)")
MOUSE_Y=$TUI_H MOUSE_X=$(($(printf '%s\n' "${TUI_HITS[@]}" | awk -v h="$TUI_H" '$1 == h && $4 == "char" && $5 == "v" {print $2; exit}') + 1))
KEY=click KEY_CHAR=""; tui_click
assert_eq "v" "$KEY_CHAR" "and it can be clicked"
tui_jump_review
assert_eq "20" "$TUI_PAGE" "V goes to the review"
tui_jump_review; tui_review_back
assert_eq "4" "$TUI_PAGE" "back returns to the page you came from"
tui_jump_review; tui_goto 20; tui_review_back
assert_eq "19" "$TUI_PAGE" "opened another way, back is the page before"
# The whole wizard, fed with keys: V, then Install now; on the keybindings page V typed into the field is a letter.
wizard() {
  # shellcheck disable=SC2317,SC2329 # called by tui_wizard
  tui_draw() { :; }
  tui_wizard <<<"$1" >/dev/null && echo "install from $TUI_PAGE"
}
assert_eq "install from 20" "$(wizard $'\nv\n')" "Enter, V, Enter installs"

# The last page: what is missing, and Try again.
mkdir -p "$STATE_DIR"; TUI_STATE=("done" "done" "done"); TUI_STEP=2
STEPS_WERE=("${STEPS[@]}"); STEPS=("Language, keyboard|setup_locale" "Repositories|setup_repos" "Packages|install_packages")
tui_screen_done yes
assert_eq "reboot exit" "${TUI_DONE_BTNS[*]}" "nothing missing: no Try again"
assert_false "and nothing listed" grep -q "Not installed" <<<"$(plain)"
printf 'install_flatpaks|%s\n' 'obsidian|Obsidian' 'joplin|Joplin' >"$STATE_DIR/not-installed"
tui_screen_done yes
assert_true "missing apps are named" grep -q "Not installed: Obsidian, Joplin" <<<"$(plain)"
assert_true "with a Try again button" grep -q "Try again" <<<"$(plain)"
assert_true "and the reboot next to it" grep -q "Reboot now" <<<"$(plain)"
assert_eq "retry reboot exit" "${TUI_DONE_BTNS[*]}" "Try again comes first"
assert_eq "1" "$(tui_retry_from yes)" "it starts again with the package sources"
for i in 1 2 3 4 5 6; do echo "install_apps|x$i|A rather long app name $i"; done >>"$STATE_DIR/not-installed"
tui_screen_done yes
assert_true "a long list is cut short" grep -qE "2 +more" <<<"$(plain)"
assert_true "the first steps still fit" grep -q "a terminal" <<<"$(plain)"
rm "$STATE_DIR/not-installed"
tui_screen_done no
assert_eq "retry exit" "${TUI_DONE_BTNS[*]}" "a stopped install can be tried again"
assert_eq "2" "$(tui_retry_from no)" "at the step that stopped it"
STEPS=("${STEPS_WERE[@]}")

assert_eq "8" "$(tui_look_colors mocha | wc -w)" "every look has its eight colors"
tui_colors truecolor; TUI_BUF=""
tui_preview 5 40 20 6 glass
assert_eq "120" "$(grep -o '▀' <<<"$TUI_BUF" | wc -l)" "a preview is drawn with half blocks"
assert_true "in true color"                         grep -q '38;2;' <<<"$TUI_BUF"
assert_true "and cached"                            test -n "${TUI_PV_CACHE[glass:20:6:truecolor]:-}"
tui_colors 256; TUI_BUF=""; tui_preview 5 40 20 6 glass
assert_true "in 256 colors too"                     grep -q '38;5;' <<<"$TUI_BUF"
tui_colors 16; TUI_BUF=""; tui_preview 5 40 20 6 glass
assert_eq "" "$TUI_BUF" "not on the console"

# Next to GNOME: it is named, its login screen and look stay unless chosen, and only picked defaults change.
HOST_DESKTOP=gnome HOST_LABEL=GNOME TUI_DM=GDM
tui_extras_alongside
TUI_EXTRA_IDS=""; for e in "${TUI_EXTRAS[@]}"; do TUI_EXTRA_IDS+="${e%%|*} "; done
tui_defaults
TUI_BTN=0; tui_screen_welcome
assert_true "the welcome screen names GNOME"        grep -q "GNOME found" <<<"$(plain)"
assert_true "quick install is only the desktop there" grep -q "just the desktop" <<<"$(plain)"
assert_true "the fallback menu knows GNOME is there" test -n "${TUI_OFF_WHY[gnome]:-}"
# shellcheck disable=SC2004 # TUI_ON is associative
for id in $(catalog_ids browser); do TUI_ON[$id]=""; done
TUI_PAGE=20; tui_plan; tui_screen_review
assert_true "a job without a new app keeps yours" grep -q "yours" <<<"$(plain)"
TUI_PAGE=16; TUI_SEL=0; TUI_TOP=0; tui_screen_list
assert_true "the extras ask about GDM"              grep -q "Noctalia login screen" <<<"$(plain)"
assert_true "and about the look in GNOME"           grep -q "The look in GNOME too" <<<"$(plain)"
TUI_PAGE=4; TUI_SEL=1; KEY=d; tui_list_key
(
  tui_answers
  assert_eq "keep|no" "$LOGIN_SCREEN|$SHARE_LOOK" "GDM and GNOME's look stay unless ticked"
  assert_eq "browser" "$DEFAULTS_CHANGED" "only the default picked here changes"
) || FAILS=$((FAILS + 1))
HOST_DESKTOP="" HOST_LABEL=""

# Umbriel, Luciole and the login screen come from Noctalia's own team: the menus say so, at every size and in every color mode.
page_of() { local p; for p in "${!TUI_PAGES[@]}"; do if [[ "${TUI_PAGES[p]}" == "$1" ]]; then TUI_PAGE=$p TUI_SEL=0 TUI_TOP=0; fi; done; }
tui_size() { TUI_H=40 TUI_W=142 TUI_C0=$((TUI_SB + 3)) TUI_CW=$((TUI_W - TUI_SB - 4)) TUI_R0=3 TUI_R1=$((TUI_H - 2)); }
for mode in 16 256 truecolor; do
  tui_colors "$mode"; tui_size
  page_of menu:desktop; TUI_BUF=""; tui_screen_list
  assert_true "Umbriel is recommended ($mode)" grep -qE 'Umbriel +recommended' <<<"$(plain)"
  assert_eq "1" "$(plain | grep -o ' recommended ' | wc -l)" "and no other compositor ($mode)"
  assert_true "the card says why ($mode)" grep -q "Recommended: made by Noctalia's own team" <<<"$(plain)"
done
page_of menu:files; TUI_BUF=""; tui_screen_list
assert_true "Luciole is recommended" grep -qE 'Luciole +recommended' <<<"$(plain)"
page_of menu:browser; TUI_BUF=""; tui_screen_list
assert_false "no browser is" grep -q 'recommended' <<<"$(plain)"
HOST_DESKTOP=gnome HOST_LABEL=GNOME TUI_DM=GDM; tui_pages; page_of extras; tui_page_ids
for i in "${!TUI_IDS[@]}"; do if [[ "${TUI_IDS[i]}" == login-screen ]]; then TUI_SEL=$i; fi; done
TUI_BUF=""; tui_screen_list
assert_true "next to GNOME Noctalia's login screen is recommended" grep -qE 'Noctalia login screen +recommended' <<<"$(plain)"
assert_eq "" "${TUI_ON[login-screen]:-}" "but GDM stays unless you tick it"
HOST_DESKTOP="" HOST_LABEL="" TUI_DM=""; tui_pages
assert_eq "" "$(for id in "${!RECOMMENDED[@]}"; do [[ "$id" == login-screen || -n "${CAT_LABEL[$id]:-}" ]] || echo "$id"; done)" "every recommended app exists"
tui_size() { TUI_H=24 TUI_W=80 TUI_C0=$((TUI_SB + 3)) TUI_CW=$((TUI_W - TUI_SB - 4)) TUI_R0=3 TUI_R1=$((TUI_H - 2)); }
tui_size; page_of menu:desktop; TUI_BUF=""; tui_screen_list
assert_true "it fits at 80x24 too" grep -qE 'Umbriel +recommended' <<<"$(plain)"
finish
