# shellcheck shell=bash
# shellcheck disable=SC2004,SC2153 # MON_* and KB_* are associative arrays from lib/monitors.sh and lib/keybinds.sh
# The full-screen installer: the steps on the left, the current step on the right, the keys at the bottom.
# Plain bash and escape codes, so it runs on a fresh Minimal Install, in a terminal emulator and on the Linux console.
# Screens draw into TUI_BUF and tui_flush prints it in one go, so tests can render a screen at a fixed size.

E=$'\e'
TUI_SB=28 # sidebar width, its border included

# The desktop's Ayu colors; the 16-color codes are for the Linux console and terminals without 256 colors.
declare -gA TUI_HEX=([page]=0B0E14 [surface]=11151C [line]=273747 [fg]=BFBDB6 [bright]=E6E1CF [muted]=8A9199
  [accent]=E6B450 [green]=AAD94C [cyan]=39BAE6 [red]=F07178 [log]=070A0F [hl]=1A2130 [blue]=59C2FF [purple]=D2A6FF
  [orange]=FF8F40 [dim]=3A4150 [dimbg]=080A0F)
declare -gA TUI_16FG=([page]=30 [surface]=30 [line]=90 [fg]=37 [bright]=97 [muted]=90 [accent]=93 [green]=92
  [cyan]=96 [red]=91 [log]=30 [hl]=97 [blue]=94 [purple]=95 [orange]=33 [dim]=90 [dimbg]=30)
declare -gA TUI_16BG=([page]=49 [surface]=49 [line]=100 [fg]=47 [bright]=107 [muted]=100 [accent]=43 [green]=42
  [cyan]=46 [red]=41 [log]=49 [hl]=44 [blue]=44 [purple]=45 [orange]=43 [dim]=100 [dimbg]=40)
declare -gA TF TB

# tui_color_mode TERM COLORTERM -> truecolor | 256 | 16
tui_color_mode() {
  case "$2" in truecolor | 24bit) echo truecolor; return ;; esac
  case "$1" in
    linux | vt* | dumb | "") echo 16 ;;
    *256color* | xterm-kitty | xterm-ghostty | foot* | alacritty | wezterm) echo 256 ;;
    *) echo 16 ;;
  esac
}

# tui_hex256 RRGGBB -> the nearest xterm-256 color index.
tui_hex256() {
  local r=$((16#${1:0:2})) g=$((16#${1:2:2})) b=$((16#${1:4:2}))
  if ((r == g && g == b)); then
    if ((r < 8)); then echo 16; elif ((r > 248)); then echo 231; else echo $(((r - 8) * 24 / 247 + 232)); fi
    return
  fi
  echo $((16 + 36 * ((r * 5 + 127) / 255) + 6 * ((g * 5 + 127) / 255) + (b * 5 + 127) / 255))
}

# tui_colors MODE: fills TF/TB (foreground/background escape per color name).
tui_colors() {
  local name hex r g b
  TUI_MODE=$1
  for name in "${!TUI_HEX[@]}"; do
    hex=${TUI_HEX[$name]}
    case "$1" in
      truecolor)
        r=$((16#${hex:0:2})) g=$((16#${hex:2:2})) b=$((16#${hex:4:2}))
        TF[$name]="${E}[38;2;$r;$g;${b}m" TB[$name]="${E}[48;2;$r;$g;${b}m"
        ;;
      256) TF[$name]="${E}[38;5;$(tui_hex256 "$hex")m" TB[$name]="${E}[48;5;$(tui_hex256 "$hex")m" ;;
      *) TF[$name]="${E}[${TUI_16FG[$name]}m" TB[$name]="${E}[${TUI_16BG[$name]}m" ;;
    esac
  done
}

# tui_glyphs TERM: symbols; the Linux console's font lacks most of them, so it gets ASCII.
tui_glyphs() {
  if [[ "$1" == linux ]]; then
    G_DONE='+' G_CUR='>' G_TODO='-' G_RUN='*' G_FAIL='x' G_SKIP='-' G_LOCK='#' G_V='|' G_H='-' G_TL='+' G_TR='+'
    G_BL='+' G_BR='+' G_FULL='#' G_EMPTY='.' G_DOT='-' G_PTR='>' G_UP='^' G_DOWN='v' G_STAR='*'
    G_ON='[x]' G_OFF='[ ]' G_RON='(*)' G_ROFF='( )' G_LINE='=' G_MOON='' G_SUN='' G_MARK='|' G_SWATCH='#' G_INST='i'
  else
    G_DONE='✓' G_CUR='●' G_TODO='○' G_RUN='◐' G_FAIL='✗' G_SKIP='–' G_LOCK='■' G_V='│' G_H='─' G_TL='╭' G_TR='╮'
    G_BL='╰' G_BR='╯' G_FULL='█' G_EMPTY='░' G_DOT='·' G_PTR='▸' G_UP='↑' G_DOWN='↓' G_STAR='★'
    G_ON='■' G_OFF='□' G_RON='◉' G_ROFF='○' G_LINE='━' G_MOON='◐ ' G_SUN='☀' G_MARK='▌' G_SWATCH='■' G_INST='✓'
  fi
}

# tui_wrap WIDTH TEXT -> TEXT word-wrapped to WIDTH characters, one line per output line.
tui_wrap() {
  local w=$1 line="" word
  local -a words
  read -ra words <<<"$2"
  for word in "${words[@]}"; do
    if [[ -z "$line" ]]; then
      line=$word
    elif ((${#line} + 1 + ${#word} <= w)); then
      line+=" $word"
    else
      printf '%s\n' "$line"
      line=$word
    fi
  done
  if [[ -n "$line" ]]; then printf '%s\n' "$line"; fi
}

# --- Drawing primitives. A style is "fg[,bg[,bold]]" by color name; the background defaults to the page.

tui_style() {
  local fg bg bold
  IFS=, read -r fg bg bold <<<"$1"
  if [[ -n "${TUI_DIM:-}" ]]; then fg=dim bg=dimbg bold=""; fi
  TUI_S="${E}[0m${TF[${fg:-fg}]}${TB[${bg:-page}]}"
  if [[ -n "$bold" ]]; then TUI_S+="${E}[1m"; fi
}

# tui_put ROW COL MAXWIDTH STYLE TEXT: TEXT cut to MAXWIDTH characters.
tui_put() {
  (($3 > 0)) || return 0
  tui_style "$4"
  TUI_BUF+="${E}[$1;$2H$TUI_S${5:0:$3}"
}

# tui_fill ROW BG: paints the whole row.
tui_fill() {
  local bg=$2
  [[ -n "${TUI_DIM:-}" ]] && bg=dimbg
  TUI_BUF+="${E}[$1;1H${E}[0m${TB[$bg]}${E}[K"
}

tui_size() {
  local size
  size=$(stty size 2>/dev/null || echo "24 80")
  TUI_H=${size% *} TUI_W=${size#* }
  TUI_C0=$((TUI_SB + 3)) TUI_CW=$((TUI_W - TUI_SB - 4)) TUI_R0=3 TUI_R1=$((TUI_H - 2))
}

tui_frame_begin() {
  local r
  TUI_BUF="${E}[0m" TUI_HITS=()
  for ((r = 1; r <= TUI_H; r++)); do tui_fill "$r" page; done
}

tui_flush() { printf '%s' "$TUI_BUF${E}[0m"; }

# tui_topbar RIGHT: the name, the system and RIGHT (step, clock); under it a thin line that fills as the steps go
# by (TUI_PROGRESS = "done total").
tui_topbar() {
  local name="${G_MOON}Noctalia Starter" ndone total filled
  tui_fill 1 surface
  tui_put 1 2 ${#name} "accent,surface,b" "$name"
  tui_put 1 $((3 + ${#name})) $((TUI_W - 6 - ${#name} - ${#1})) "muted,surface" "$G_DOT ${TUI_SYSTEM:-Fedora} $G_DOT $(session_label) + Noctalia"
  tui_put 1 $((TUI_W - ${#1})) "${#1}" "fg,surface" "$1"
  read -r ndone total <<<"${TUI_PROGRESS:-0 1}"
  filled=$((TUI_W * ndone / (total > 0 ? total : 1)))
  tui_put 2 1 "$filled" accent "$(tui_repeat "$G_LINE" "$filled")"
  tui_put 2 $((filled + 1)) $((TUI_W - filled)) line "$(tui_repeat "$G_LINE" $((TUI_W - filled)))"
}

# tui_sidebar LINES...: each "style|text|right|action", from row 3; plus the border. A style ending in ",sel" is the
# current step: a mark on the left and a lighter row.
tui_sidebar() {
  local r entry style text right act bg
  for ((r = 3; r < TUI_H; r++)); do tui_put "$r" "$TUI_SB" 1 line "$G_V"; done
  r=$TUI_R0
  for entry in "$@"; do
    IFS='|' read -r style text right act <<<"$entry"
    bg=page
    if [[ "$style" == *,sel ]]; then
      style=${style%,sel}
      if [[ "$TUI_MODE" == 16 ]]; then style="page,accent,b" bg=accent; else style="${style%%,*},hl,b" bg=hl; fi
      tui_put "$r" 1 $((TUI_SB - 2)) "fg,$bg" "$(printf '%*s' $((TUI_SB - 2)) '')"
      tui_put "$r" 1 1 "accent,$bg" "$G_MARK"
    fi
    tui_put "$r" 3 $((TUI_SB - 5 - ${#right})) "$style" "$text"
    if [[ -n "$right" ]]; then tui_put "$r" $((TUI_SB - 1 - ${#right})) "${#right}" "muted,$bg" "$right"; fi
    if [[ -n "$act" ]]; then tui_hit "$r" 1 $((TUI_SB - 2)) "$act"; fi
    r=$((r + 1))
  done
}

# tui_wizard_sidebar CURRENT: the steps, grouped; CURRENT's group open. Steps before the review can be clicked.
tui_wizard_sidebar() {
  local g label first last i style mark act avail=$((TUI_R1 - TUI_R0 + 1)) ndone
  local review=$((${#TUI_PAGES[@]} - 1))
  local -a lines=()
  for g in "${TUI_GROUPS[@]}"; do
    IFS='|' read -r label first last <<<"$g"
    if ((${#lines[@]})); then lines+=("muted|||"); fi
    if [[ -z "$label" ]] || ((first == last)) || (($1 >= first && $1 <= last)); then
      if [[ -n "$label" && $first != "$last" ]]; then
        ndone=0
        for ((i = first; i <= last; i++)); do ((i < $1)) && ndone=$((ndone + 1)); done
        lines+=("muted,,b|${label^^}|$ndone of $((last - first + 1))|")
      fi
      for ((i = first; i <= last; i++)); do
        act=""
        ((i <= review)) && act="goto $i"
        if ((i < $1)); then
          style=green mark=$G_DONE
        elif ((i == $1)); then
          style="accent,,b,sel" mark=$G_CUR
        else
          style=fg mark=$G_TODO
        fi
        lines+=("$style|$mark ${TUI_WIZARD[i]}|$(tui_step_count "$i")|$act")
      done
    else
      if (($1 > last)); then style=green mark=$G_DONE; else style=muted mark=$G_TODO; fi
      act=""
      ((first <= review)) && act="goto $first"
      # The last group (review, install, done) needs no count.
      if ((last == ${#TUI_WIZARD[@]} - 1)); then lines+=("$style|$mark $label||$act"); else
        lines+=("$style|$mark $label|$((last - first + 1)) steps|$act"); fi
    fi
  done
  # A small window: the blank lines go first, then a slice around the current step.
  if ((${#lines[@]} > avail)); then
    local -a packed=()
    for g in "${lines[@]}"; do [[ "$g" == "muted|||" ]] || packed+=("$g"); done
    lines=("${packed[@]}")
  fi
  if ((${#lines[@]} > avail)); then
    local cur=0 start
    for i in "${!lines[@]}"; do [[ "${lines[i]}" == *,sel\|* ]] && cur=$i; done
    start=$((cur - avail / 2))
    ((start < 0)) && start=0
    ((start > ${#lines[@]} - avail)) && start=$((${#lines[@]} - avail))
    lines=("${lines[@]:start:avail}")
  fi
  tui_sidebar "${lines[@]}"
}

# tui_footer RIGHT PAIRS...: keys as key caps with what they do (clickable), RIGHT on the right; on the wizard's pages
# (TUI_FOOT_HELP set) the help key comes last.
tui_footer() {
  local col=2 pair key what right=$1 act end=$TUI_W
  shift
  tui_fill "$TUI_H" surface
  if [[ -n "${TUI_FOOT_HELP:-}" ]]; then
    end=$((TUI_W - 9))
    tui_put "$TUI_H" "$end" 3 "bright,line,b" " ? "
    tui_put "$TUI_H" $((end + 4)) 4 "muted,surface" "help"
    tui_hit "$TUI_H" "$end" 8 "char ?"
  fi
  for pair in "$@"; do
    key=${pair%%|*} what=${pair#*|}
    ((col + ${#key} + ${#what} + 4 < end)) || break
    tui_put "$TUI_H" "$col" $((${#key} + 2)) "bright,line,b" " $key "
    tui_put "$TUI_H" $((col + ${#key} + 3)) "${#what}" "muted,surface" "$what"
    act=$(tui_key_action "$key")
    if [[ -n "$act" ]]; then tui_hit "$TUI_H" "$col" $((${#key} + 3 + ${#what})) "$act"; fi
    col=$((col + ${#key} + ${#what} + 6))
  done
  if ((${#right} < end - col - 2)); then tui_put "$TUI_H" $((end - 2 - ${#right})) "${#right}" "muted,surface" "$right"; fi
}

# Content area: tui_text STYLE TEXT writes wrapped text at TUI_ROW and moves it down; tui_gap adds a blank line.
tui_text() {
  local line
  while IFS= read -r line; do
    ((TUI_ROW <= ${TUI_RLIMIT:-$TUI_R1})) || return 0
    tui_put "$TUI_ROW" "${TUI_COL:-$TUI_C0}" "${TUI_TW:-$TUI_CW}" "$1" "$line"
    TUI_ROW=$((TUI_ROW + 1))
  done < <(tui_wrap "${TUI_TW:-$TUI_CW}" "$2")
}
tui_gap() { TUI_ROW=$((TUI_ROW + 1)) || true; }

# tui_mark ROW COL STYLE MARK TEXT: a colored status mark, then TEXT.
tui_mark() {
  tui_put "$1" "$2" 2 "$3" "$4"
  tui_put "$1" $(($2 + 2)) $((TUI_CW - ($2 - TUI_C0) - 2)) fg "$5"
}

# tui_buttons ROW SELECTED LABELS...: the selected one in the accent color; each can be clicked.
tui_buttons() {
  local row=$1 sel=$2 col=$TUI_C0 i=0 label
  shift 2
  for label in "$@"; do
    if ((i == sel)); then
      tui_put "$row" "$col" $((${#label} + 4)) "page,accent,b" "  $label  "
    else
      tui_put "$row" "$col" $((${#label} + 4)) "fg" "[ $label ]"
    fi
    tui_hit "$row" "$col" $((${#label} + 4)) "btn $i"
    col=$((col + ${#label} + 5))
    i=$((i + 1))
  done
}

# tui_box ROW COL WIDTH HEIGHT TITLE_STYLE TITLE: a frame in the line color with a title on its top edge.
tui_box() {
  local r inner=$(($3 - 2))
  tui_put "$1" "$2" "$3" line "$G_TL$(tui_repeat "$G_H" "$inner")$G_TR"
  for ((r = $1 + 1; r < $1 + $4 - 1; r++)); do
    tui_put "$r" "$2" 1 line "$G_V"
    tui_put "$r" $(($2 + $3 - 1)) 1 line "$G_V"
  done
  tui_put $(($1 + $4 - 1)) "$2" "$3" line "$G_BL$(tui_repeat "$G_H" "$inner")$G_BR"
  if [[ -n "$6" ]]; then tui_put "$1" $(($2 + 2)) $((inner - 2)) "$5" " $6 "; fi
}

# tui_repeat CHAR COUNT -> CHAR COUNT times.
tui_repeat() {
  local out="" i
  for ((i = 0; i < $2; i++)); do out+=$1; done
  printf '%s' "$out"
}

# tui_bar ROW COL WIDTH DONE TOTAL: a progress bar.
tui_bar() {
  local full=0
  (($5 > 0)) && full=$(($3 * $4 / $5))
  ((full > $3)) && full=$3
  tui_put "$1" "$2" "$full" accent "$(tui_repeat "$G_FULL" "$full")"
  tui_put "$1" $(($2 + full)) $(($3 - full)) line "$(tui_repeat "$G_EMPTY" $(($3 - full)))"
}

# tui_read_key [TIMEOUT]: KEY = up down left right home end pgup pgdn enter space tab back esc q other, click (MOUSE_X,
# MOUSE_Y), or "" on timeout. The mouse wheel is up and down.
tui_read_key() {
  local k="" rest="" seq="" b x y
  KEY="" KEY_CHAR=""
  if ! IFS= read -rsn1 -t "${1:-3600}" k; then return 0; fi
  case "$k" in
    "$E")
      IFS= read -rsn2 -t 0.05 rest || true
      case "$rest" in
        '[A') KEY=up ;; '[B') KEY=down ;; '[C') KEY=right ;; '[D') KEY=left ;; '[H') KEY=home ;; '[F') KEY=end ;;
        '[5' | '[6')
          IFS= read -rsn1 -t 0.05 k || true
          if [[ "$rest" == '[5' ]]; then KEY=pgup; else KEY=pgdn; fi
          ;;
        '[<')
          # SGR mouse: ESC [ < button ; column ; row M (press) or m (release).
          while IFS= read -rsn1 -t 0.05 k; do
            seq+=$k
            [[ "$k" == [Mm] || ${#seq} -gt 16 ]] && break
          done
          IFS=';' read -r b x y <<<"${seq%[Mm]}"
          KEY=other
          if [[ "$seq" == *M && "$b" =~ ^[0-9]+$ ]]; then
            MOUSE_X=$x MOUSE_Y=$y
            case "$b" in 0) KEY=click ;; 64) KEY=up ;; 65) KEY=down ;; esac
          fi
          ;;
        '') KEY=esc ;;
        *) KEY=other ;;
      esac
      ;;
    '') KEY=enter ;;
    [[:print:]]) KEY_CHAR=$k ;;&
    ' ') KEY=space ;;
    $'\t') KEY=tab ;;
    $'\x7f' | $'\b') KEY=back ;;
    q | Q) KEY=q ;;
    d | D) KEY=d ;;
    k) KEY=up ;;
    j) KEY=down ;;
    [[:print:]]) [[ -n "$KEY" ]] || KEY=other ;;
    *) KEY=other ;;
  esac
}

tui_start() {
  TUI_STTY=$(stty -g 2>/dev/null || true)
  stty -echo -icanon 2>/dev/null || true
  # The alternate screen, no cursor, and mouse clicks and the wheel as SGR sequences (ignored on the console).
  printf '%s' "${E}[?1049h${E}[?25l${E}[?1000h${E}[?1006h"
  trap 'tui_stop; exit 130' INT TERM
}

tui_stop() {
  printf '%s' "${E}[?1000l${E}[?1006l${E}[0m${E}[?25h${E}[?1049l"
  if [[ -n "${TUI_STTY:-}" ]]; then stty "$TUI_STTY" 2>/dev/null || true; fi
  trap - INT TERM
}

# --- What the machine has, for the welcome screen and the choices' defaults.

tui_detect() {
  local id version dm
  # shellcheck source=/dev/null
  id=$(. /etc/os-release && echo "${NAME:-Linux}") version=$(. /etc/os-release && echo "${VERSION_ID:-}")
  TUI_SYSTEM="$id $version"
  TUI_LOCALE=$(. /etc/locale.conf 2>/dev/null; echo "${LANG:-C.UTF-8}")
  TUI_LAYOUT=$(keyboard_layout "$XKB_CONF")
  TUI_TZ=$(timedatectl show -p Timezone --value 2>/dev/null || echo UTC)
  TUI_ROOT_FS=$(findmnt -no FSTYPE / 2>/dev/null || echo unknown)
  TUI_HOME_FS=$(findmnt -no FSTYPE /home 2>/dev/null || echo unknown)
  if compgen -G '/sys/class/power_supply/BAT*' >/dev/null; then TUI_LAPTOP=1; else TUI_LAPTOP=""; fi
  hw_scan
  TUI_DRIVER_IDS=$(found_drivers | tr '\n' ' ')
  TUI_GPU=none
  if [[ -n "${HW_FOUND[nvidia-legacy]:-}" ]]; then TUI_GPU=legacy; fi
  if [[ -n "${HW_FOUND[nvidia]:-}" ]]; then TUI_GPU=modern; fi
  TUI_DM=""
  for dm in greetd gdm sddm plasmalogin lightdm; do
    if systemctl is-enabled -q "$dm" 2>/dev/null; then TUI_DM=$dm; break; fi
  done
  case "$TUI_DM" in gdm) TUI_DM=GDM ;; sddm) TUI_DM=SDDM ;; plasmalogin) TUI_DM="Plasma Login" ;; lightdm) TUI_DM=LightDM ;; esac
  TUI_MIGRATE=""
  if [[ ! -f "$STATE_DIR/fedora-hyprland-migrated" ]] &&
    [[ -d "$OLD_STATE_DIR" || -d "$HOME/.local/share/fedora-hyprland" ]]; then TUI_MIGRATE=1; fi
  # A second run: the choices of the first are ticked; another desktop: Noctalia comes next to it.
  TUI_RETURNING=""
  [[ -f "$CHOICES_FILE" ]] && TUI_RETURNING=1
  host_detect
  if alongside; then tui_extras_alongside; fi
  local entry
  TUI_EXTRA_IDS=""
  for entry in "${TUI_EXTRAS[@]}"; do TUI_EXTRA_IDS+="${entry%%|*} "; done
}

# The wizard's pages: welcome, one per software menu, extras, look, review; the sidebar adds Install and Done.
tui_pages() {
  local menu id
  TUI_PAGES=(welcome) TUI_WIZARD=(Welcome)
  declare -gA TUI_MENU_IDS=()
  for menu in "${CATEGORIES[@]}"; do
    TUI_PAGES+=("menu:${menu%%|*}")
    TUI_WIZARD+=("${menu#*|}")
    TUI_MENU_IDS[${menu%%|*}]=$(catalog_ids "${menu%%|*}" | tr '\n' ' ')
  done
  TUI_PAGES+=(drivers extras monitors look keybinds review)
  TUI_WIZARD+=(Drivers Extras Monitors Look Keybindings Review Install Done)
  TUI_DRIVER_IDS=$(found_drivers 2>/dev/null | tr '\n' ' ')
  tui_groups
}

# tui_step INDEX -> "step N of M" for the top bar.
tui_step() { echo "step $(($1 + 1)) of ${#TUI_WIZARD[@]}"; }

# The extras: "id|label|what it does". They are questions, not apps. Next to another desktop two more: its login
# screen or Noctalia's, and whether the look reaches its apps.
TUI_EXTRAS=("fingerprint|Fingerprint login|Unlock sudo, the login and the lock screen with a finger. Enrolled after the install, when this window closes."
  "home-snapshots|Hourly snapshots of /home|Every hour, kept 7 days, so a deleted file can be restored. No backup: Pika Backup copies to another drive."
  "grub-btrfs|Snapshots in the boot menu|A Fedora snapshots entry in the boot menu, to start the system as it was before an update.")
declare -gA TUI_ON TUI_OFF_WHY TUI_DEFAULT TUI_INSTALLED TUI_PV_CACHE
ROLES=(terminal browser files editor session)
# Starting values; tui_main and tui_detect set the real ones.
TUI_MODE=16 TUI_NO_LOOK="" TUI_RETURNING="" TUI_OVERLAY="" TUI_QUICK="" TUI_DEFAULTS_SET="" TUI_FULL_LOG="" TUI_FOOT_HELP="" TUI_DIM=""
TUI_SPENT=0 TUI_CHOICE=exit TUI_JUMP="" TUI_DONE_BTNS=()
TUI_DRIVER_IDS="" TUI_EXTRA_IDS="fingerprint home-snapshots grub-btrfs " TUI_QBTN=1 TUI_BTN=0

# tui_defaults: every choice's starting value: saved apps, remembered "no"s, what the hardware allows.
tui_defaults() {
  local id key role
  for id in "${CAT_IDS[@]}"; do if item_on "$id"; then TUI_ON[$id]=1; else TUI_ON[$id]=""; fi; done
  for role in "${ROLES[@]}"; do TUI_DEFAULT[$role]=$(default_for "$role"); done
  for id in $(found_drivers); do if driver_on "$id"; then TUI_ON[$id]=1; else TUI_ON[$id]=""; fi; done
  if [[ -f "$STATE_DIR/declined-nvidia" ]]; then TUI_ON[nvidia]=""; fi
  for key in fingerprint home-snapshots grub-btrfs; do
    if [[ -f "$STATE_DIR/declined-$key" ]]; then TUI_ON[$key]=""; else TUI_ON[$key]=1; fi
  done
  # Next to another desktop: its login screen and look stay unless chosen (remembered from last time).
  if alongside; then
    if [[ "${LOGIN_SCREEN:-keep}" == noctalia ]]; then TUI_ON[login-screen]=1; else TUI_ON[login-screen]=""; fi
    if [[ "${SHARE_LOOK:-no}" == yes ]]; then TUI_ON[share-look]=1; else TUI_ON[share-look]=""; fi
    case "$HOST_DESKTOP" in plasma | gnome) TUI_OFF_WHY[$HOST_DESKTOP]="already your desktop" ;; esac
  fi
  # Fingerprint login only where the scanner found a reader.
  if [[ -z "${HW_FOUND[fingerprint-reader]:-}" ]]; then TUI_OFF_WHY[fingerprint]="no reader found"; fi
  [[ "$TUI_HOME_FS" == btrfs ]] || TUI_OFF_WHY[home-snapshots]="/home not on btrfs"
  [[ -d /home/.snapshots ]] && TUI_OFF_WHY[home-snapshots]="already on"
  [[ "$TUI_ROOT_FS" == btrfs ]] || TUI_OFF_WHY[grub-btrfs]="/ not on btrfs"
  [[ -f "$STATE_DIR/grub-btrfs-version" ]] && TUI_OFF_WHY[grub-btrfs]="already on"
  for key in "${!TUI_OFF_WHY[@]}"; do TUI_ON[$key]=""; done
  PRESET_CHOICE=$(tui_current_look) TUI_NO_LOOK=""
  if [[ "$PRESET_CHOICE" == off ]]; then TUI_NO_LOOK=1; fi
  TUI_DEFAULTS_SET=""
}

# tui_current_look -> the look ticked at the start: yours (one renamed in an update as its successor), "off" when our
# setup is here without one, glass on a new install.
tui_current_look() {
  local name dir="$HOME/.config/noctalia"
  if name=$(readlink "$dir/30-preset.toml" 2>/dev/null); then
    name=$(basename "$name" .toml)
    look_renamed "$name" || echo "$name"
  elif [[ -f "$dir/10-fedora-noctalia-local.toml" ]]; then
    echo off
  else
    echo glass
  fi
}

# tui_sync: SOFTWARE_ITEMS and DEFAULT_<ROLE> from the ticks. A default that was unticked moves to the first
# ticked app with that role.
tui_sync() {
  local id role var
  DRIVER_ITEMS=""
  for id in $(found_drivers); do
    if [[ -n "${TUI_ON[$id]:-}" ]]; then DRIVER_ITEMS+="${DRIVER_ITEMS:+ }$id"; fi
  done
  SOFTWARE_ITEMS=""
  for id in "${CAT_IDS[@]}"; do
    if [[ -n "${TUI_ON[$id]:-}" ]]; then SOFTWARE_ITEMS+="${SOFTWARE_ITEMS:+ }$id"; fi
  done
  for role in "${ROLES[@]}"; do
    if [[ -z "${TUI_ON[${TUI_DEFAULT[$role]:-none}]:-}" ]]; then
      TUI_DEFAULT[$role]=""
      for id in "${CAT_IDS[@]}"; do
        if [[ "${CAT_ROLE[$id]}" == "$role" && -n "${TUI_ON[$id]:-}" ]]; then TUI_DEFAULT[$role]=$id; break; fi
      done
    fi
    var="DEFAULT_${role^^}"
    printf -v "$var" '%s' "${TUI_DEFAULT[$role]}"
  done
}

# tui_source_label ID -> where an app or driver comes from, in a word or two.
tui_source_label() {
  case "${CAT_SOURCE[$1]:-${DRV_SOURCE[$1]:-}}" in
    dnf) echo Fedora ;;
    nvidia) echo "RPM Fusion" ;;
    npm) echo npm ;;
    uvtool) echo PyPI ;;
    rpmfusion) echo "RPM Fusion" ;;
    terra) echo Terra ;;
    flatpak) echo Flathub ;;
    script) echo download ;;
    repo:vscode | repo:edge) echo Microsoft ;;
    repo:chrome) echo Google ;;
    repo:docker) echo Docker ;;
    repo:brave) echo Brave ;;
    repo:vivaldi) echo Vivaldi ;;
    copr:*) echo COPR ;;
    noweak) echo Fedora ;;
    *) echo "${CAT_SOURCE[$1]:-}" ;;
  esac
}

# tui_repo_label NAME -> a vendor repo's name for people.
tui_repo_label() {
  case "$1" in
    vscode) echo "VS Code" ;; edge) echo "Microsoft Edge" ;; chrome) echo "Google Chrome" ;;
    docker) echo Docker ;; brave) echo Brave ;; vivaldi) echo Vivaldi ;; *) echo "$1" ;;
  esac
}

# tui_page_ids -> TUI_IDS: the rows of the current menu, drivers or extras page.
tui_page_ids() {
  TUI_IDS=()
  case "${TUI_PAGES[TUI_PAGE]}" in
    menu:*) read -ra TUI_IDS <<<"${TUI_MENU_IDS[${TUI_PAGES[TUI_PAGE]#menu:}]}" ;;
    drivers) mapfile -t TUI_IDS < <(found_drivers); TUI_DRIVER_IDS="${TUI_IDS[*]}" ;;
    extras) read -ra TUI_IDS <<<"$TUI_EXTRA_IDS" ;;
  esac
}

# tui_extra ID FIELD -> label or about of an extra.
tui_extra() {
  local entry id label about
  for entry in "${TUI_EXTRAS[@]}"; do
    IFS='|' read -r id label about <<<"$entry"
    if [[ "$id" == "$1" ]]; then
      if [[ "$2" == label ]]; then echo "$label"; else echo "$about"; fi
    fi
  done
}

# --- Screens. Each tui_screen_* draws one frame from the current state.

tui_screen_small() {
  TUI_BUF="${E}[0m${E}[2J${E}[H"
  TUI_BUF+="Make the window at least 80x24 (it is ${TUI_W}x${TUI_H}). Esc quits."
}

# tui_found STYLE MARK TEXT: one "This machine" line at TUI_ROW.
tui_found() {
  tui_mark "$TUI_ROW" "$TUI_C0" "$1" "$2" "$3"
  TUI_ROW=$((TUI_ROW + 1))
}

tui_screen_welcome() {
  local n pw=34 pcol tw quick label note
  tui_frame_begin
  TUI_PROGRESS="1 ${#TUI_WIZARD[@]}"
  tui_topbar "Welcome $G_DOT $(tui_step 0)"
  tui_wizard_sidebar 0
  # The chosen look on the right, when there is room and color for it.
  tw=$TUI_CW
  if [[ "$TUI_MODE" != 16 ]] && ((TUI_CW >= 84)) && [[ "$PRESET_CHOICE" != off ]]; then
    pcol=$((TUI_C0 + TUI_CW - pw)) tw=$((TUI_CW - pw - 4))
    tui_put "$TUI_R0" "$pcol" "$pw" "muted,,b" "YOUR DESKTOP, AS INSTALLED"
    tui_preview $((TUI_R0 + 2)) "$pcol" "$pw" 10 "$PRESET_CHOICE"
    label=$(look_label "$PRESET_CHOICE")
    tui_put $((TUI_R0 + 13)) "$pcol" ${#label} "bright,,b" "$label"
    if ((${#label} < 12)); then note="$G_DOT change it on the Look page"; else note="$G_DOT Look page"; fi
    tui_put $((TUI_R0 + 13)) $((pcol + ${#label} + 1)) $((pw - ${#label} - 1)) muted "$note"
    tui_swatches $((TUI_R0 + 14)) "$pcol" "$PRESET_CHOICE" 1
  fi
  TUI_ROW=$TUI_R0 TUI_TW=$tw
  if [[ -n "$TUI_RETURNING" ]]; then
    tui_text "bright,,b" "Welcome back"
    tui_text fg "Your choices from last time are ticked. Add or remove apps, change the look or drivers; finished steps run quickly again."
  else
    tui_text "bright,,b" "Welcome to your Noctalia desktop"
    tui_text fg "This turns Fedora into a complete Noctalia desktop: the shell, its login screen and the compositor you choose, with your apps, drivers and a look of your own."
  fi
  tui_gap
  # "How it works" only when it fits next to what must show: the machine, the box about another desktop, the buttons.
  local need=$((7 + 2))
  if [[ -n "${HOST_LABEL:-}" ]]; then need=$((need + 6)); elif [[ -n "$TUI_MIGRATE" ]]; then need=$((need + 5)); fi
  if ((TUI_ROW + 5 + need <= TUI_R1 + 1)); then
    tui_text "muted,,b" "HOW IT WORKS"
    tui_step_line 1 Choose "apps, drivers, monitors, a look"
    tui_step_line 2 Review "one page; nothing changes yet"
    tui_step_line 3 Install "about 20 minutes, password once"
    tui_gap
  fi
  tui_text "muted,,b" "THIS MACHINE"
  tui_found green "$G_DONE" "$TUI_SYSTEM, online"
  if [[ "$TUI_ROOT_FS" == btrfs ]]; then
    tui_found green "$G_DONE" "/ on btrfs: snapshots before every update"
  else
    tui_found accent "!" "/ is $TUI_ROOT_FS, so no snapshots"
  fi
  tui_found cyan "i" "$TUI_LOCALE $G_DOT keyboard $TUI_LAYOUT $G_DOT $TUI_TZ"
  n=$(wc -w <<<"$TUI_DRIVER_IDS")
  if ((n)); then
    tui_found cyan "i" "${TUI_LAPTOP:+Laptop; }$n driver$( ((n > 1)) && echo s) to choose later"
  else
    tui_found cyan "i" "${TUI_LAPTOP:+Laptop; }no extra drivers needed"
  fi
  if [[ -z "${HOST_LABEL:-}" ]]; then tui_found cyan "i" "Login screen: Noctalia's greeter${TUI_DM:+ (now $TUI_DM)}"; fi
  TUI_TW=""
  tui_gap
  if [[ -n "${HOST_LABEL:-}" ]]; then
    tui_box "$TUI_ROW" "$TUI_C0" "$tw" 5 "accent,,b" "$HOST_LABEL found"
    TUI_COL=$((TUI_C0 + 2)) TUI_TW=$((tw - 4)) TUI_ROW=$((TUI_ROW + 1)) TUI_RLIMIT=$((TUI_ROW + 2))
    tui_text fg "Noctalia comes next to it; $HOST_LABEL, its login screen, look and apps stay as they are (Extras page)."
    TUI_COL="" TUI_TW="" TUI_RLIMIT=""
  elif [[ -n "$TUI_MIGRATE" ]]; then
    tui_box "$TUI_ROW" "$TUI_C0" "$tw" 4 "accent,,b" "fedora-hyprland found"
    TUI_COL=$((TUI_C0 + 2)) TUI_TW=$((tw - 4)) TUI_ROW=$((TUI_ROW + 1))
    tui_text fg "Moved over once: Hyprland and its COPR go; your looks, answers and monitors stay."
    TUI_COL="" TUI_TW=""
  fi
  if [[ -n "$TUI_RETURNING" ]]; then quick="Review my choices"; else quick="Quick install"; fi
  local quick_what="Quick install: the recommended apps and the glass look" quick_short="Quick install: recommended apps"
  if [[ -n "${HOST_LABEL:-}" ]]; then
    quick_what="Quick install: just the tiling desktop, a terminal and a file manager" quick_short="Quick install: just the desktop"
  fi
  tui_buttons $((TUI_R1 - 1)) "$TUI_BTN" "Choose everything" "$quick" "Quit"
  if [[ -n "$TUI_RETURNING" ]]; then
    tui_put "$TUI_R1" "$TUI_C0" "$TUI_CW" muted "Review my choices: last time's, straight to the review."
  elif ((TUI_CW >= 80)); then
    tui_put "$TUI_R1" "$TUI_C0" "$TUI_CW" muted "$quick_what, straight to the review."
  else
    tui_put "$TUI_R1" "$TUI_C0" "$TUI_CW" muted "$quick_short, to the review."
  fi
  tui_footer "nothing changes before Install now" "Enter|press" "Tab|next button" "Esc|quit"
}

# tui_screen_list: a menu, the drivers or the extras: ticks on the left (scrolling), the highlighted row's details in a
# card on the right (below on a narrow window).
tui_screen_list() {
  local i id r on star style role src label off wide listw lw top bottom rows dcol dw roles="" title page sub n=0 sel_style
  local bw=${#G_ON} inst tag
  tui_page_ids
  page=${TUI_PAGES[TUI_PAGE]} title=${TUI_WIZARD[TUI_PAGE]}
  tui_frame_begin
  TUI_PROGRESS="$((TUI_PAGE + 1)) ${#TUI_WIZARD[@]}"
  tui_topbar "$(tui_group_of "$TUI_PAGE") $G_DOT $(tui_step "$TUI_PAGE")"
  tui_wizard_sidebar "$TUI_PAGE"
  for id in "${TUI_IDS[@]}"; do
    role=${CAT_ROLE[$id]:-}
    if [[ -n "$role" && " $roles " != *" $role "* ]]; then roles+="${roles:+ }$role"; fi
    [[ -n "${TUI_ON[$id]:-}" ]] && n=$((n + 1))
  done
  tui_put "$TUI_R0" "$TUI_C0" $((TUI_CW - 16)) "bright,,b" "$title"
  if ((${#TUI_IDS[@]})); then
    local tick="$n of ${#TUI_IDS[@]} ticked"
    tui_put "$TUI_R0" $((TUI_C0 + TUI_CW - ${#tick})) ${#tick} muted "$tick"
  fi
  sub=$(tui_subtitle "$page")
  TUI_ROW=$((TUI_R0 + 1)) TUI_RLIMIT=$((TUI_R0 + 2))
  tui_text fg "$sub"
  TUI_RLIMIT=""
  local list_top=$((TUI_ROW + 1))
  if ((${#TUI_IDS[@]} == 0)); then
    TUI_ROW=$((TUI_R0 + 3))
    tui_text "green,,b" "$G_DONE Nothing extra needed"
    tui_text fg "The standard Fedora drivers cover this machine's graphics, Wi-Fi and devices."
    if [[ -n "${HW_FOUND[nvidia-legacy]:-}" ]]; then
      tui_gap
      tui_text accent "${HW_FOUND[nvidia-legacy]}: it needs RPM Fusion's legacy driver, which this installer doesn't set up (rpmfusion.org/Howto/NVIDIA)."
    fi
    tui_footer "" "Enter|next" "Backspace|back" "Esc|quit"
    return 0
  fi
  wide=0
  if ((TUI_CW >= 64)); then wide=1; fi
  top=$list_top
  if ((wide)); then
    listw=$((TUI_CW >= 90 ? 44 : 36)) bottom=$((TUI_R1 - 2))
  else
    listw=$TUI_CW bottom=$((TUI_R1 - 5))
  fi
  rows=$((bottom - top + 1))
  ((TUI_SEL < TUI_TOP)) && TUI_TOP=$TUI_SEL
  ((TUI_SEL >= TUI_TOP + rows)) && TUI_TOP=$((TUI_SEL - rows + 1))
  if [[ "$TUI_MODE" == 16 ]]; then sel_style="page,accent,b"; else sel_style="bright,hl,b"; fi
  r=$top
  for ((i = TUI_TOP; i < ${#TUI_IDS[@]} && r <= bottom; i++)); do
    id=${TUI_IDS[i]}
    on=${TUI_ON[$id]:-} star=" " inst=""
    role=${CAT_ROLE[$id]:-}
    if [[ -n "$role" && "${TUI_DEFAULT[$role]:-}" == "$id" ]]; then star=$G_STAR; fi
    off=${TUI_OFF_WHY[$id]:-}
    if [[ -n "${CAT_LABEL[$id]:-}" ]]; then
      label=${CAT_LABEL[$id]} src=$(tui_source_label "$id")
    elif [[ -n "${DRV_LABEL[$id]:-}" ]]; then
      label=${DRV_LABEL[$id]} src=$(tui_source_label "$id")
    else
      label=$(tui_extra "$id" label) src=$off
    fi
    [[ -n "${TUI_INSTALLED[$id]:-}" ]] && inst=$G_INST
    if ((i == TUI_SEL)); then style=$sel_style; elif [[ -n "$off" ]]; then style=muted; elif [[ -n "$on" ]]; then style="bright"; else style="fg"; fi
    local bg=${style#*,}; bg=${bg%%,*}; [[ "$bg" == "$style" || -z "$bg" ]] && bg=page
    tui_put "$r" "$TUI_C0" "$listw" "$style" "$(printf '%*s' "$listw" '')"
    if ((i == TUI_SEL)); then tui_put "$r" "$TUI_C0" 1 "accent,$bg,b" "$G_PTR"; fi
    if [[ -n "$on" ]]; then tui_put "$r" $((TUI_C0 + 2)) "$bw" "green,$bg,b" "$G_ON"; else tui_put "$r" $((TUI_C0 + 2)) "$bw" "muted,$bg" "$G_OFF"; fi
    tui_put "$r" $((TUI_C0 + 3 + bw)) 1 "accent,$bg,b" "$star"
    # The name gets what the source column leaves, cut with ~ when too long.
    lw=$((listw - 8 - bw - ${#src}))
    if ((${#label} > lw)); then label="${label:0:lw-1}~"; fi
    tui_put "$r" $((TUI_C0 + 5 + bw)) "$lw" "$style" "$label"
    if [[ -n "${RECOMMENDED[$id]:-}" ]] && ((${#label} + 12 <= lw)); then
      if [[ "$TUI_MODE" == 16 && $i == "$TUI_SEL" ]]; then tag=$style; else tag="green,$bg"; fi
      tui_put "$r" $((TUI_C0 + 6 + bw + ${#label})) 11 "$tag" "recommended"
    fi
    if [[ -n "$inst" ]]; then tui_put "$r" $((TUI_C0 + listw - ${#src} - 2)) 1 "cyan,$bg" "$inst"; fi
    if [[ "$TUI_MODE" == 16 && $i == "$TUI_SEL" ]]; then
      tui_put "$r" $((TUI_C0 + listw - ${#src})) "${#src}" "$style" "$src"
    else
      tui_put "$r" $((TUI_C0 + listw - ${#src})) "${#src}" "$(tui_source_color "$src"),$bg" "$src"
    fi
    tui_hit "$r" "$TUI_C0" "$listw" "row $i"
    r=$((r + 1))
  done
  if ((TUI_TOP > 0)); then tui_put $((top - 1)) $((TUI_C0 + listw - 6)) 6 muted "$G_UP more"; fi
  if ((TUI_TOP + rows < ${#TUI_IDS[@]})); then tui_put $((bottom + 1)) $((TUI_C0 + listw - 6)) 6 muted "$G_DOWN more"; fi
  # Details of the highlighted row: a card on the right, or text below on a narrow window.
  id=${TUI_IDS[TUI_SEL]}
  if ((wide)); then
    dcol=$((TUI_C0 + listw + 3)) dw=$((TUI_CW - listw - 3))
    tui_box "$top" "$dcol" "$dw" $((bottom - top + 1 < 16 ? bottom - top + 1 : 16)) "bright,,b" "$(tui_row_label "$id")"
    TUI_ROW=$((top + 2)) TUI_COL=$((dcol + 2)) TUI_TW=$((dw - 4)) TUI_RLIMIT=$((top + 14 < bottom - 1 ? top + 14 : bottom - 1))
  else
    TUI_ROW=$((bottom + 2)) TUI_COL=$TUI_C0 TUI_TW=$TUI_CW
    tui_text "bright,,b" "$(tui_row_label "$id")"
  fi
  tui_details "$id" "$wide"
  TUI_COL="" TUI_TW="" TUI_RLIMIT=""
  if ((wide)); then tui_legend $((TUI_R1)); fi
  if [[ -n "$roles" ]]; then
    tui_footer "" "$G_UP$G_DOWN|move" "Space|tick" "D|default" "Enter|next" "V|review" "Backspace|back"
  else
    tui_footer "" "$G_UP$G_DOWN|move" "Space|tick" "Enter|next" "V|review" "Backspace|back"
  fi
}

# Presets: TUI_PRESETS=(name...), TUI_PRESET_DESC[name]=description; "off" is no look, only
# for those who have none now: whoever wants it plain picks noctalia.
tui_load_presets() {
  local mark name desc
  TUI_PRESETS=()
  declare -gA TUI_PRESET_DESC=()
  while read -r mark name desc; do
    TUI_PRESETS+=("$name")
    TUI_PRESET_DESC[$name]=$desc
  done < <("$REPO_DIR/bin/noctalia-preset" 2>/dev/null | sed 's/^ /-/')
  [[ -n "$TUI_NO_LOOK" ]] || return 0
  TUI_PRESETS+=(off)
  TUI_PRESET_DESC[off]="no look, as you have it now. For Noctalia's own colors, bar and wallpaper pick noctalia (standard)."
}

tui_screen_look() {
  local i name r style mark desc first rest pcol pw ph mode label listw=34 sel_style bg bottom=$TUI_R1 rows
  tui_frame_begin
  TUI_PROGRESS="$((TUI_PAGE + 1)) ${#TUI_WIZARD[@]}"
  tui_topbar "Look & keys $G_DOT $(tui_step "$TUI_PAGE")"
  tui_wizard_sidebar "$TUI_PAGE"
  tui_put "$TUI_R0" "$TUI_C0" "$TUI_CW" "bright,,b" "Look"
  TUI_ROW=$((TUI_R0 + 1)) TUI_RLIMIT=$((TUI_R0 + 2))
  tui_text fg "Colors, fonts, bar and widgets in one. Switch any time later: noctalia-preset NAME"
  TUI_RLIMIT=""
  local list_top=$((TUI_ROW + 1))
  if [[ "$TUI_MODE" == 16 ]]; then sel_style="page,accent,b"; else sel_style="bright,hl,b"; fi
  # Narrow: the description goes under the list and needs its rows.
  if ((TUI_CW - listw - 3 < 30)); then bottom=$((TUI_R1 - 4)); fi
  rows=$((bottom - list_top + 1))
  ((TUI_SEL < TUI_TOP)) && TUI_TOP=$TUI_SEL
  ((TUI_SEL >= TUI_TOP + rows)) && TUI_TOP=$((TUI_SEL - rows + 1))
  if ((TUI_TOP > 0)); then tui_put $((list_top - 1)) $((TUI_C0 + listw - 6)) 6 muted "$G_UP more"; fi
  if ((TUI_TOP + rows < ${#TUI_PRESETS[@]})); then tui_put $((bottom + 1)) $((TUI_C0 + listw - 6)) 6 muted "$G_DOWN more"; fi
  r=$list_top
  for ((i = TUI_TOP; i < ${#TUI_PRESETS[@]} && r <= bottom; i++)); do
    name=${TUI_PRESETS[i]}
    if [[ "$name" == "$PRESET_CHOICE" ]]; then mark=$G_RON; else mark=$G_ROFF; fi
    if ((i == TUI_SEL)); then style=$sel_style bg=${sel_style#*,}; bg=${bg%%,*}; else style=fg bg=page; fi
    tui_put "$r" "$TUI_C0" "$listw" "$style" "$(printf '%*s' "$listw" '')"
    ((i == TUI_SEL)) && tui_put "$r" "$TUI_C0" 1 "accent,$bg,b" "$G_PTR"
    tui_put "$r" $((TUI_C0 + 2)) ${#mark} "accent,$bg,b" "$mark"
    if [[ "$name" == off ]]; then label="none, plain Ayu"; else label=$(look_label "$name"); fi
    tui_put "$r" $((TUI_C0 + 3 + ${#mark})) 19 "$style" "$label"
    if [[ "$name" != off ]]; then
      tui_swatches "$r" $((TUI_C0 + 24)) "$name" 1
      mode=$(look_mode "$REPO_DIR/config/noctalia/presets/$name.toml")
      [[ "$mode" == light && -n "$G_SUN" ]] && tui_put "$r" $((TUI_C0 + 31)) 1 "muted,$bg" "$G_SUN"
    fi
    tui_hit "$r" "$TUI_C0" "$listw" "row $i"
    r=$((r + 1))
  done
  name=${TUI_PRESETS[TUI_SEL]}
  if [[ "$name" == off ]]; then label="none"; else label=$(look_label "$name"); fi
  desc=${TUI_PRESET_DESC[$name]}
  first=${desc%%. *} rest=${desc#*. }
  [[ "$rest" == "$desc" ]] && rest=""
  pcol=$((TUI_C0 + listw + 3)) pw=$((TUI_CW - listw - 3))
  ((pw > 80)) && pw=80
  ph=$((pw * 9 / 32))
  ((ph > TUI_R1 - TUI_R0 - 8)) && ph=$((TUI_R1 - TUI_R0 - 8)) && pw=$((ph * 32 / 9))
  TUI_ROW=$list_top TUI_COL=$pcol TUI_TW=$((TUI_CW - listw - 3))
  # Narrow: no room beside the list, so the description goes under it (no preview, the dots in the list stay).
  if ((TUI_CW - listw - 3 < 30)); then
    TUI_ROW=$((bottom + 2)) TUI_COL=$TUI_C0 TUI_TW=$TUI_CW TUI_RLIMIT=$TUI_R1
    [[ "$name" == off ]] && first="plain Ayu"
    tui_text "bright,,b" "$label $G_DOT $first"
    if [[ -n "$rest" ]]; then tui_text muted "$rest"; fi
    TUI_COL="" TUI_TW="" TUI_RLIMIT=""
    tui_footer "" "$G_UP$G_DOWN|move" "Space|choose" "Enter|continue" "V|review" "Backspace|back"
    return 0
  fi
  if [[ "$name" != off && "$TUI_MODE" != 16 ]] && ((pw >= 24)); then
    tui_preview "$TUI_ROW" "$pcol" "$pw" "$ph" "$name"
    TUI_ROW=$((TUI_ROW + ph + 1))
  fi
  [[ "$name" == off ]] && first="plain Ayu"
  tui_text "bright,,b" "$label $G_DOT $first"
  if [[ -n "$rest" ]]; then tui_text muted "$rest"; fi
  if [[ "$name" != off ]]; then
    tui_gap
    tui_swatches "$TUI_ROW" "$pcol" "$name"
    if [[ "$TUI_MODE" != 16 ]]; then TUI_ROW=$((TUI_ROW + 1)); tui_text muted "the palette your terminal, GTK and KDE apps get"; fi
  fi
  TUI_COL="" TUI_TW=""
  tui_footer "" "$G_UP$G_DOWN|move" "Space|choose" "Enter|continue" "V|review" "Backspace|back"
}

# tui_plan: the review's numbers and lists, from the current choices.
tui_plan() {
  tui_sync
  mapfile -t TUI_PKGS < <(main_dnf_packages)
  mapfile -t TUI_FLATPAKS < <(chosen_by_source flatpak)
  mapfile -t TUI_REPOS < <(chosen_by_source repo)
  mapfile -t TUI_REMOVE < <(rpm -q --qf '%{NAME}\n' "${REPLACED_PACKAGES[@]}" 2>/dev/null | grep -v ' ' |
    grep -vxF -f <(printf '%s\n' "${TUI_PKGS[@]}") || true)
}

# tui_default_label ROLE -> the default app's name for ROLE, or "none".
tui_default_label() {
  local id=${TUI_DEFAULT[$1]:-}
  if [[ -n "$id" ]]; then echo "${CAT_LABEL[$id]}"; else echo none; fi
}

tui_screen_review() {
  local bw=$(((TUI_CW - 4) / 3)) top=$((TUI_R0 + 2)) bh col role repos login look
  tui_frame_begin
  TUI_PROGRESS="$((TUI_PAGE + 1)) ${#TUI_WIZARD[@]}"
  tui_topbar "Review $G_DOT $(tui_step "$TUI_PAGE")"
  tui_wizard_sidebar "$TUI_PAGE"
  tui_put "$TUI_R0" "$TUI_C0" 30 "bright,,b" "Ready to install"
  tui_put "$TUI_R0" $((TUI_C0 + TUI_CW - 23)) 23 muted "nothing has changed yet"
  bh=$((TUI_R1 - top - 3))
  ((bh > 13)) && bh=13
  col=$TUI_C0
  tui_box "$top" "$col" "$bw" "$bh" "green,,b" "+ Adds"
  TUI_ROW=$((top + 1)) TUI_COL=$((col + 2)) TUI_TW=$((bw - 4)) TUI_RLIMIT=$((top + bh - 2))
  tui_text fg "${#TUI_PKGS[@]} packages"
  tui_text fg "$(chosen_by_source noweak | wc -l) for the fallback"
  tui_text fg "${#TUI_FLATPAKS[@]} Flatpak apps"
  repos="RPM Fusion, Terra, Flathub"
  for role in "${TUI_REPOS[@]}"; do repos+=", $(tui_repo_label "$role")"; done
  tui_text muted "repos"
  tui_text fg "$repos"
  col=$((col + bw + 2))
  tui_box "$top" "$col" "$bw" "$bh" "accent,,b" "~ Sets up"
  TUI_ROW=$((top + 1)) TUI_COL=$((col + 2))
  for role in terminal browser files editor; do
    # Next to another desktop a job without a new app keeps the one you use there.
    if [[ -n "${HOST_LABEL:-}" && -z "${TUI_DEFAULT[$role]:-}" ]]; then tui_text fg "$role: yours"; else tui_text fg "$role: $(tui_default_label "$role")"; fi
  done
  look=$PRESET_CHOICE
  [[ "$look" == off ]] && look="plain Ayu"
  if [[ -n "${HOST_LABEL:-}" && -z "${TUI_ON[share-look]:-}" ]]; then look+=" (Noctalia only)"; fi
  tui_text fg "look: $look"
  if [[ -n "${HOST_LABEL:-}" && -z "${TUI_ON[login-screen]:-}" ]]; then login="${TUI_DM:-yours}, kept"; else login="Noctalia, $(tui_default_label session)"; fi
  tui_text fg "login: $login"
  local changed=0 kid
  for kid in "${KB_IDS[@]}"; do [[ "${KB_KEY[$kid]}" != "${KB_DEFAULT[$kid]}" ]] && changed=$((changed + 1)); done
  tui_text fg "keys: $changed changed"
  if [[ -n "$TUI_MIGRATE" ]]; then tui_text muted "fedora-hyprland moved over"; fi
  col=$((col + bw + 2))
  tui_box "$top" "$col" "$bw" "$bh" "red,,b" "- Removes"
  TUI_ROW=$((top + 1)) TUI_COL=$((col + 2))
  if [[ -n "${HOST_LABEL:-}" ]]; then
    tui_text muted "nothing: $HOST_LABEL keeps its apps"
  elif ((${#TUI_REMOVE[@]})); then
    tui_text fg "${#TUI_REMOVE[@]} packages"
    if [[ -n "$TUI_MIGRATE" ]]; then tui_text fg "the Hyprland COPR"; fi
    tui_text muted "$(printf '%s, ' "${TUI_REMOVE[@]}" | sed 's/, $//')"
  else
    tui_text muted "nothing"
  fi
  TUI_COL="" TUI_TW="" TUI_RLIMIT="" TUI_ROW=$((top + bh))
  tui_text muted "Apps you untick stay installed. Safe to stop: run it again and finished steps are skipped."
  tui_buttons "$TUI_R1" "$TUI_BTN" "Install now" "Show every package" "Back"
  tui_footer "your password is asked once" "Tab|next button" "Enter|press" "Backspace|back"
}

tui_screen_pager() {
  local r i rows=$((TUI_R1 - TUI_R0))
  tui_frame_begin
  tui_topbar "$(tui_step "$TUI_PAGE")"
  tui_wizard_sidebar "$TUI_PAGE"
  tui_put "$TUI_R0" "$TUI_C0" "$TUI_CW" "bright,,b" "Every package ($((TUI_OFF + 1))-$((TUI_OFF + rows < ${#TUI_PAGER[@]} ? TUI_OFF + rows : ${#TUI_PAGER[@]})) of ${#TUI_PAGER[@]})"
  r=$((TUI_R0 + 1))
  for ((i = TUI_OFF; i < ${#TUI_PAGER[@]} && r <= TUI_R1; i++)); do
    if [[ "${TUI_PAGER[i]}" == "# "* ]]; then
      tui_put "$r" "$TUI_C0" "$TUI_CW" "accent,,b" "${TUI_PAGER[i]#\# }"
    else
      tui_put "$r" $((TUI_C0 + 2)) $((TUI_CW - 2)) fg "${TUI_PAGER[i]}"
    fi
    r=$((r + 1))
  done
  tui_footer "" "$G_UP$G_DOWN|scroll" "PgUp PgDn|page" "Esc|back"
}

# tui_pager_lines: the review's package list, by menu.
tui_pager_lines() {
  local menu id
  TUI_PAGER=("# Base" "${DNF_DESKTOP[@]}" "${DNF_APPS[@]}" "${DNF_STORAGE[@]}" "${DNF_CLI[@]}" "${DNF_SYSTEM[@]}")
  for menu in "${CATEGORIES[@]}"; do
    TUI_PAGER+=("# ${menu#*|}")
    for id in $(catalog_ids "${menu%%|*}"); do
      if [[ -n "${TUI_ON[$id]:-}" ]]; then TUI_PAGER+=("${CAT_LABEL[$id]}: ${CAT_PACKAGES[$id]}"); fi
    done
  done
  TUI_PAGER+=("# Drivers")
  for id in $(found_drivers); do
    if [[ -n "${TUI_ON[$id]:-}" ]]; then TUI_PAGER+=("${DRV_LABEL[$id]}: ${DRV_PACKAGES[$id]}"); fi
  done
  TUI_PAGER+=("# Qt theme" "${DNF_QT_THEME[@]}")
  if ((${#TUI_REMOVE[@]})); then TUI_PAGER+=("# Removed" "${TUI_REMOVE[@]}"); fi
}

tui_install_sidebar() {
  local i status style mark right
  local -a lines=("muted,,b|INSTALL||")
  TUI_DONE_STEPS=0
  for i in "${!STEPS[@]}"; do
    status=${TUI_STATE[i]} right=""
    case "$status" in
      done) style=green mark=$G_DONE TUI_DONE_STEPS=$((TUI_DONE_STEPS + 1)) ;;
      run) style="accent,,b,sel" mark=$G_RUN ;;
      fail) style="red,,b" mark=$G_FAIL ;;
      skip) style=muted mark=$G_SKIP right="not needed" TUI_DONE_STEPS=$((TUI_DONE_STEPS + 1)) ;;
      *) style=fg mark=$G_TODO ;;
    esac
    lines+=("$style|$mark ${STEPS[i]%%|*}|$right|")
  done
  tui_sidebar "${lines[@]}"
}

tui_screen_install() {
  local i title line r lines=() logh n=0 total=0 rest pct overall elapsed left tip tw item bw
  tui_frame_begin
  elapsed=$(printf '%02d:%02d' $((SECONDS / 60)) $((SECONDS % 60)))
  TUI_PROGRESS="${TUI_DONE_STEPS:-0} ${#STEPS[@]}"
  tui_topbar "Installing $G_DOT $elapsed"
  tui_install_sidebar
  title=$(tui_step_title "${STEPS[TUI_STEP]%%|*}")
  # The step's own counter when its output has one (dnf's "[ 98/157]"), else the step count.
  line=$(tail -c +"$((TUI_LOG_START + 1))" "$LOG_FILE" 2>/dev/null | grep -oE '\[ *[0-9]+/[0-9]+\]' | tail -1 | tr -d '[] ' || true)
  if [[ -n "$line" ]]; then n=${line%/*} total=${line#*/}; fi
  item=$(tail -n 40 "$LOG_FILE" 2>/dev/null | sed -e 's/\x1b\[[0-9;?]*[A-Za-z]//g' -e 's/.*\r//' |
    sed -n 's/^ *\(Installing\|Upgrading\|Downloading\|Running scriptlet\) *: *\([^ ]*\).*/\2/p' | tail -1)
  tui_put "$TUI_R0" "$TUI_C0" "$TUI_CW" "bright,,b" "$title"
  bw=$((TUI_CW - 6))
  if ((total > 0)); then
    rest="$n of $total"
    tui_put "$TUI_R0" $((TUI_C0 + TUI_CW - ${#rest})) "${#rest}" fg "$rest"
    tui_put $((TUI_R0 + 1)) "$TUI_C0" "$TUI_CW" muted "${item:-working}"
    tui_bar $((TUI_R0 + 3)) "$TUI_C0" "$bw" "$n" "$total"
    pct=$((100 * n / total))
    tui_put $((TUI_R0 + 3)) $((TUI_C0 + bw + 2)) 4 "bright,,b" "$pct%"
  else
    tui_put $((TUI_R0 + 1)) "$TUI_C0" "$TUI_CW" muted "${item:-working}$(tui_repeat . $((SECONDS % 4)))"
  fi
  # Overall: finished steps plus the share of the current one; the time left once there is enough to go by.
  overall=$((1000 * TUI_DONE_STEPS / ${#STEPS[@]}))
  if ((total > 0)); then overall=$((overall + 1000 * n / total / ${#STEPS[@]})); fi
  left=""
  if ((SECONDS > 60 && overall > 50)); then
    left=$(((SECONDS * (1000 - overall) / overall + 59) / 60))
    if ((left <= 1)); then left="about a minute left"; else left="about $left min left"; fi
  fi
  rest="$TUI_DONE_STEPS of ${#STEPS[@]} steps${left:+ $G_DOT $left}"
  tui_put $((TUI_R0 + 5)) "$TUI_C0" 20 fg "Overall"
  tui_put $((TUI_R0 + 5)) $((TUI_C0 + TUI_CW - ${#rest})) "${#rest}" muted "$rest"
  tui_put $((TUI_R0 + 6)) "$TUI_C0" "$bw" green "$(tui_repeat "$G_FULL" $((bw * overall / 1000)))"
  tui_put $((TUI_R0 + 6)) $((TUI_C0 + bw * overall / 1000)) $((bw - bw * overall / 1000)) line "$(tui_repeat "$G_EMPTY" $((bw - bw * overall / 1000)))"
  tui_put $((TUI_R0 + 6)) $((TUI_C0 + bw + 2)) 4 "bright,,b" "$((overall / 10))%"
  r=$((TUI_R0 + 8))
  if [[ -z "${TUI_FULL_LOG:-}" ]]; then
    tui_tips
    tip=$(((SECONDS / 20) % ${#TUI_TIPS[@]}))
    tui_box "$r" "$TUI_C0" "$TUI_CW" 6 "accent,,b" "While you wait"
    tui_put $((r + 2)) $((TUI_C0 + 3)) 1 "accent,,b" "$G_STAR"
    TUI_ROW=$((r + 2)) TUI_COL=$((TUI_C0 + 5)) TUI_TW=$((TUI_CW - 8)) TUI_RLIMIT=$((r + 3))
    tui_text fg "${TUI_TIPS[tip]}"
    tui_put $((r + 4)) $((TUI_C0 + 5)) $((TUI_CW - 8)) muted "tip $((tip + 1)) of ${#TUI_TIPS[@]} $G_DOT a new one every 20 seconds"
    TUI_COL="" TUI_TW="" TUI_RLIMIT=""
    r=$((r + 7))
  fi
  # The log's last lines, in a box; L shows all the room has.
  logh=$((TUI_R1 - r))
  tw=$((TUI_CW - 4))
  tui_box "$r" "$TUI_C0" "$TUI_CW" "$logh" muted "Log"
  mapfile -t lines < <(tail -n $((logh - 2)) "$LOG_FILE" 2>/dev/null | sed -e 's/\x1b\[[0-9;?]*[A-Za-z]//g' -e 's/.*\r//' -e 's/\t/  /g')
  for ((i = 0; i < ${#lines[@]}; i++)); do
    tui_put $((r + 1 + i)) $((TUI_C0 + 2)) "$tw" muted "${lines[i]}"
  done
  tui_put "$TUI_R1" "$TUI_C0" "$TUI_CW" muted "full log: ${LOG_FILE/#$HOME/\~}"
  if [[ -n "${TUI_FULL_LOG:-}" ]]; then
    tui_footer "safe to stop: finished steps are skipped next time" "L|tips" "Ctrl+C|stop"
  else
    tui_footer "safe to stop: finished steps are skipped next time" "L|whole log" "Ctrl+C|stop"
  fi
}

tui_screen_done() {
  local ok=$1 mins missing btn
  local -a failed labels=()
  tui_frame_begin
  mins=$(((SECONDS + 30) / 60))
  TUI_PROGRESS="${#STEPS[@]} ${#STEPS[@]}"
  tui_topbar "Done $G_DOT $(printf '%02d:%02d' $((SECONDS / 60)) $((SECONDS % 60)))"
  TUI_ROW=$TUI_R0
  mapfile -t failed < <(failed_labels)
  tui_done_buttons "$ok"
  for btn in "${TUI_DONE_BTNS[@]}"; do
    case "$btn" in retry) labels+=("Try again") ;; reboot) labels+=("Reboot now") ;; exit) labels+=("Exit") ;; esac
  done
  if [[ "$ok" == yes ]]; then
    tui_install_sidebar
    tui_text "green,,b" "$G_DONE Installed in $mins minute$( ((mins == 1)) || echo s)"
    if [[ -n "${HOST_LABEL:-}" && -z "${TUI_ON[login-screen]:-}" ]]; then
      tui_text fg "Log out, then start $(session_label) from ${TUI_DM:-the login screen}. $(host_session_hint) $HOST_LABEL stays as it was."
    elif [[ -n "${TUI_ON[fingerprint]:-}" ]]; then
      tui_text fg "When this window closes, put your finger on the reader to enroll it. Then reboot, and the login screen starts $(session_label)."
    else
      tui_text fg "Reboot, and the login screen starts $(session_label)."
    fi
    tui_gap
    if ((${#failed[@]})); then
      missing=$(printf '%s, ' "${failed[@]:0:6}")
      missing=${missing%, }
      if ((${#failed[@]} > 6)); then missing+=" and $((${#failed[@]} - 6)) more"; fi
      tui_text "accent,,b" "Not installed: $missing"
      tui_text fg "Your desktop works without. Try again now, or run install.sh again later; the log says why."
      tui_gap
    fi
    tui_text "muted,,b" "FIRST STEPS"
    TUI_COL=$TUI_C0 TUI_TW=$TUI_CW
    tui_keyline "${KB_KEY[launcher]:-Super+Space}" "the launcher: apps, files, emoji, sums" 18
    tui_keyline "${KB_KEY[terminal]:-Super+Return}" "a terminal" 18
    tui_keyline "${KB_KEY[control-center]:-Super+X}" "Wi-Fi, Bluetooth, sound, night light" 18
    TUI_COL="" TUI_TW=""
    if ((${#failed[@]} == 0)); then
      tui_gap
      tui_text "bright,,b" "update"
      tui_text muted "everything: packages, Flatpaks, firmware and these defaults"
      tui_text "bright,,b" "noctalia-preset"
      tui_text muted "switch the look"
    fi
  else
    tui_install_sidebar
    tui_text "red,,b" "$G_FAIL Stopped at: $(tui_step_title "${STEPS[TUI_STEP]%%|*}")"
    tui_text fg "Try again goes on at this step. Or fix the problem first and run install.sh again; finished steps go by quickly."
    tui_gap
    local lines=() i
    mapfile -t lines < <(tail -n $((TUI_R1 - TUI_ROW - 2)) "$LOG_FILE" 2>/dev/null | sed -e 's/\x1b\[[0-9;?]*[A-Za-z]//g' -e 's/.*\r//')
    for i in "${lines[@]}"; do tui_put "$TUI_ROW" "$TUI_C0" "$TUI_CW" muted "$i"; TUI_ROW=$((TUI_ROW + 1)); done
  fi
  tui_buttons "$TUI_R1" "$TUI_BTN" "${labels[@]}"
  tui_footer "${LOG_FILE/#$HOME/\~}" "Tab|next button" "Enter|press"
}

# tui_monitor_preview TOP HEIGHT: the layout, scaled into the content area; the highlighted monitor in the accent color.
tui_monitor_preview() {
  local top=$1 height=$2 c i w h maxx=1 maxy=1 x0 y0 x1 y1 bw r style label width=$((TUI_CW - 2))
  mon_layout
  for c in "${MON_ORDER[@]}"; do
    [[ -n "${MON_ON[$c]}" ]] || continue
    read -r w h < <(mon_size "$c")
    ((MON_X[$c] + w > maxx)) && maxx=$((MON_X[$c] + w))
    ((MON_Y[$c] + h > maxy)) && maxy=$((MON_Y[$c] + h))
  done
  # Terminal cells are about twice as tall as wide: a row covers twice the pixels of a column.
  local sx=$((maxx * 1000 / width)) sy=$((maxy * 500 / height))
  ((sy > sx)) && sx=$sy
  ((sx < 1)) && sx=1
  for i in "${!MON_ORDER[@]}"; do
    c=${MON_ORDER[i]}
    [[ -n "${MON_ON[$c]}" ]] || continue
    read -r w h < <(mon_size "$c")
    x0=$((MON_X[$c] * 1000 / sx)) x1=$(((MON_X[$c] + w) * 1000 / sx - 1))
    y0=$((MON_Y[$c] * 500 / sx)) y1=$(((MON_Y[$c] + h) * 500 / sx - 1))
    ((y1 - y0 < 2)) && y1=$((y0 + 2))
    ((x1 - x0 < 6)) && x1=$((x0 + 6))
    bw=$((x1 - x0 + 1))
    if ((i == TUI_SEL)); then style="accent,,b"; else style="muted"; fi
    tui_put $((top + y0)) $((TUI_C0 + x0)) "$bw" "$style" "$G_TL$(tui_repeat "$G_H" $((bw - 2)))$G_TR"
    for ((r = top + y0 + 1; r < top + y1; r++)); do
      tui_put "$r" $((TUI_C0 + x0)) 1 "$style" "$G_V"
      tui_put "$r" $((TUI_C0 + x1)) 1 "$style" "$G_V"
    done
    tui_put $((top + y1)) $((TUI_C0 + x0)) "$bw" "$style" "$G_BL$(tui_repeat "$G_H" $((bw - 2)))$G_BR"
    label="$((i + 1))"
    ((bw > 12)) && label="$((i + 1)) ${MON_MODEL[$c]}"
    tui_put $((top + (y0 + y1) / 2)) $((TUI_C0 + x0 + 2)) $((bw - 4)) "$style" "$label"
  done
}

# tui_screen_monitors: the detected monitors, a preview of their arrangement and each one's settings.
tui_screen_monitors() {
  local i c r line style kind
  tui_frame_begin
  tui_topbar "$(tui_step "$TUI_PAGE")"
  tui_wizard_sidebar "$TUI_PAGE"
  if ((${#MON_IDS[@]} == 0)); then
    TUI_ROW=$TUI_R0
    tui_text "bright,,b" "No monitor found"
    tui_text fg "No connected monitor reported its details (common in virtual machines). The compositors arrange screens on their own; run monitors later to set a layout."
    tui_footer "" "Enter|next" "Backspace|back" "Esc|quit"
    return 0
  fi
  tui_put "$TUI_R0" "$TUI_C0" "$TUI_CW" muted "Monitors found now. Docked later? Plug in the dock and run: monitors"
  # The preview gets the rows the list and the two setting lines leave.
  local ph=$((TUI_R1 - TUI_R0 - ${#MON_ORDER[@]} - 6))
  ((ph > 14)) && ph=14
  ((ph < 4)) && ph=4
  tui_monitor_preview $((TUI_R0 + 2)) "$ph"
  r=$((TUI_R0 + ph + 3))
  for i in "${!MON_ORDER[@]}"; do
    c=${MON_ORDER[i]}
    if [[ -n "${MON_INTERNAL[$c]}" ]]; then kind="laptop"; else kind="$c"; fi
    if [[ -n "${MON_ON[$c]}" ]]; then
      line=$(printf '%d %-24s %-10s %4sx%-4s %3s° x%-4s %s' $((i + 1)) "${MON_MODEL[$c]:0:24}" "$kind" "${MON_W[$c]}" "${MON_H[$c]}" "${MON_ROT[$c]}" "${MON_SCALE[$c]}" "$([[ -n "${MON_BELOW[$c]}" ]] && echo below)")
    else
      line=$(printf '%d %-24s %-10s off' $((i + 1)) "${MON_MODEL[$c]:0:24}" "$kind")
    fi
    if ((i == TUI_SEL)); then style="page,accent,b"; else style="fg"; fi
    tui_put "$r" "$TUI_C0" "$TUI_CW" "$style" "$line"
    r=$((r + 1))
  done
  r=$((r + 1))
  tui_put "$r" "$TUI_C0" "$TUI_CW" muted "Row aligned: $MON_ALIGN (A)"
  if [[ -n "$(mon_internal)" ]]; then
    if [[ "$MON_LAPTOP_DOCKED" == off ]]; then line="off while docked (L)"; else line="on while docked, as one more screen (L)"; fi
    tui_put $((r + 1)) "$TUI_C0" "$TUI_CW" muted "Laptop screen: $line"
  fi
  tui_footer "" "$G_UP$G_DOWN|pick" "$G_PTR|move" "R|rotate" "S|scale" "B|below" "Space|on/off" "Enter|${TUI_MON_ENTER:-next}" "V|review"
}

# tui_monitors_key: a key on the monitors page. Left/right move the highlighted monitor in the row (the page itself is
# left with Backspace and Enter).
tui_monitors_key() {
  local n=${#MON_ORDER[@]} c j t
  if ((n == 0)); then
    case "$KEY" in enter | right) tui_goto $((TUI_PAGE + 1)) ;; back | left) tui_goto $((TUI_PAGE - 1)) ;; esac
    return 0
  fi
  c=${MON_ORDER[TUI_SEL]}
  case "$KEY_CHAR" in
    r | R)
      for j in "${!MON_ROTATIONS[@]}"; do [[ "${MON_ROTATIONS[j]}" == "${MON_ROT[$c]}" ]] && t=$j; done
      MON_ROT[$c]=${MON_ROTATIONS[$(((${t:-0} + 1) % ${#MON_ROTATIONS[@]}))]} TUI_MON_CHANGED=1
      return 0
      ;;
    s | S)
      t=0
      for j in "${!MON_SCALES[@]}"; do [[ "${MON_SCALES[j]}" == "${MON_SCALE[$c]}" ]] && t=$((j + 1)); done
      MON_SCALE[$c]=${MON_SCALES[$((t % ${#MON_SCALES[@]}))]} TUI_MON_CHANGED=1
      return 0
      ;;
    b | B) if [[ -n "${MON_BELOW[$c]}" ]]; then MON_BELOW[$c]=""; else MON_BELOW[$c]=1; fi; TUI_MON_CHANGED=1; return 0 ;;
    a | A)
      case "$MON_ALIGN" in top) MON_ALIGN=center ;; center) MON_ALIGN=bottom ;; *) MON_ALIGN=top ;; esac
      TUI_MON_CHANGED=1
      return 0
      ;;
    l | L)
      if [[ -n "$(mon_internal)" ]]; then
        if [[ "$MON_LAPTOP_DOCKED" == off ]]; then MON_LAPTOP_DOCKED=on; else MON_LAPTOP_DOCKED=off; fi
        TUI_MON_CHANGED=1
      fi
      return 0
      ;;
  esac
  case "$KEY" in
    up) TUI_SEL=$((TUI_SEL > 0 ? TUI_SEL - 1 : 0)) ;;
    down | tab) TUI_SEL=$((TUI_SEL < n - 1 ? TUI_SEL + 1 : TUI_SEL)) ;;
    left | right)
      if [[ "$KEY" == left ]]; then j=$((TUI_SEL - 1)); else j=$((TUI_SEL + 1)); fi
      if ((j >= 0 && j < n)); then
        t=${MON_ORDER[j]} MON_ORDER[j]=$c MON_ORDER[TUI_SEL]=$t TUI_SEL=$j TUI_MON_CHANGED=1
      fi
      ;;
    space)
      # The last screen that is on stays on.
      local on=0 o
      for o in "${MON_ORDER[@]}"; do [[ -n "${MON_ON[$o]}" ]] && on=$((on + 1)); done
      if [[ -n "${MON_ON[$c]}" ]]; then ((on > 1)) && MON_ON[$c]=""; else MON_ON[$c]=1; fi
      TUI_MON_CHANGED=1
      ;;
    enter) tui_goto $((TUI_PAGE + 1)) ;;
    back) tui_goto $((TUI_PAGE - 1)) ;;
  esac
}

# tui_screen_keys: the keybindings, the same in every compositor. Enter changes one, R restores its default.
tui_screen_keys() {
  local i id r style top=$((TUI_R0 + 2)) bottom=$((TUI_R1 - 2)) rows mark
  tui_frame_begin
  tui_topbar "$(tui_step "$TUI_PAGE")"
  tui_wizard_sidebar "$TUI_PAGE"
  tui_put "$TUI_R0" "$TUI_C0" "$TUI_CW" muted "Keybindings for every compositor. Later: keybinds command."
  rows=$((bottom - top + 1))
  ((TUI_SEL < TUI_TOP)) && TUI_TOP=$TUI_SEL
  ((TUI_SEL >= TUI_TOP + rows)) && TUI_TOP=$((TUI_SEL - rows + 1))
  r=$top
  for ((i = TUI_TOP; i < ${#KB_IDS[@]} && r <= bottom; i++)); do
    id=${KB_IDS[i]}
    mark=" "
    [[ "${KB_KEY[$id]}" != "${KB_DEFAULT[$id]}" ]] && mark="*"
    if ((i == TUI_SEL)); then style="page,accent,b"; else style="fg"; fi
    # Narrow windows leave out the group column, so the keys stay readable.
    if ((TUI_CW >= 70)); then
      tui_put "$r" "$TUI_C0" "$TUI_CW" "$style" "$(printf '%s %-12s %-28s %s' "$mark" "${KB_GROUP[$id]}" "${KB_LABEL[$id]}" "${KB_KEY[$id]}")"
    else
      tui_put "$r" "$TUI_C0" "$TUI_CW" "$style" "$(printf '%s %-24s %s' "$mark" "${KB_LABEL[$id]:0:24}" "${KB_KEY[$id]}")"
    fi
    r=$((r + 1))
  done
  if ((TUI_TOP > 0)); then tui_put $((top - 1)) $((TUI_C0 + TUI_CW - 6)) 6 muted "$G_UP more"; fi
  if ((TUI_TOP + rows < ${#KB_IDS[@]})); then tui_put $((bottom + 1)) $((TUI_C0 + TUI_CW - 6)) 6 muted "$G_DOWN more"; fi
  id=${KB_IDS[TUI_SEL]}
  if [[ -n "${TUI_KB_EDIT:-}" ]]; then
    tui_put "$TUI_R1" "$TUI_C0" "$TUI_CW" "accent,,b" "New keys for ${KB_LABEL[$id]}: ${TUI_KB_INPUT}_"
    tui_footer "" "e.g.|Super+Shift+B" "Enter|save" "Esc|cancel"
  else
    tui_put "$TUI_R1" "$TUI_C0" "$TUI_CW" "${TUI_KB_MSG_STYLE:-muted}" "${TUI_KB_MSG:-* = changed by you. Modifiers: Super, Ctrl, Alt, Shift.}"
    tui_footer "" "$G_UP$G_DOWN|move" "Enter|change" "R|default" "V|review" "Backspace|back" "Esc|quit"
  fi
}

# tui_keys_key: a key on the keybindings page.
tui_keys_key() {
  local id=${KB_IDS[TUI_SEL]} keys other
  if [[ -n "${TUI_KB_EDIT:-}" ]]; then
    case "$KEY" in
      esc) TUI_KB_EDIT="" TUI_KB_MSG="" ;;
      back) TUI_KB_INPUT=${TUI_KB_INPUT%?} ;;
      enter)
        TUI_KB_EDIT=""
        if ! keys=$(kb_normalize "$TUI_KB_INPUT"); then
          TUI_KB_MSG="'$TUI_KB_INPUT' isn't a key combination, e.g. Super+Shift+B." TUI_KB_MSG_STYLE="red,,b"
        elif other=$(kb_conflict "$id" "$keys") && [[ -n "$other" ]]; then
          TUI_KB_MSG="$keys is already ${KB_LABEL[$other]}; change that one first." TUI_KB_MSG_STYLE="red,,b"
        else
          # shellcheck disable=SC2004 # KB_KEY is associative (lib/keybinds.sh)
          KB_KEY[$id]=$keys TUI_KB_MSG="${KB_LABEL[$id]}: $keys" TUI_KB_MSG_STYLE="green,,b"
        fi
        ;;
      *) if [[ -n "$KEY_CHAR" ]]; then TUI_KB_INPUT+=$KEY_CHAR; fi ;;
    esac
    return 0
  fi
  case "$KEY_CHAR" in
    r | R)
      other=$(kb_conflict "$id" "${KB_DEFAULT[$id]}")
      if [[ -n "$other" ]]; then
        TUI_KB_MSG="${KB_DEFAULT[$id]} is now ${KB_LABEL[$other]}; change that one first." TUI_KB_MSG_STYLE="red,,b"
      else
        # shellcheck disable=SC2004 # KB_KEY is associative (lib/keybinds.sh)
        KB_KEY[$id]=${KB_DEFAULT[$id]} TUI_KB_MSG="${KB_LABEL[$id]}: ${KB_DEFAULT[$id]}" TUI_KB_MSG_STYLE="muted"
      fi
      return 0
      ;;
  esac
  case "$KEY" in
    up) TUI_SEL=$((TUI_SEL > 0 ? TUI_SEL - 1 : 0)) ;;
    down | tab) TUI_SEL=$((TUI_SEL < ${#KB_IDS[@]} - 1 ? TUI_SEL + 1 : TUI_SEL)) ;;
    pgup) TUI_SEL=$((TUI_SEL > 10 ? TUI_SEL - 10 : 0)) ;;
    pgdn) TUI_SEL=$((TUI_SEL + 10 < ${#KB_IDS[@]} ? TUI_SEL + 10 : ${#KB_IDS[@]} - 1)) ;;
    home) TUI_SEL=0 ;;
    end) TUI_SEL=$((${#KB_IDS[@]} - 1)) ;;
    enter | space) TUI_KB_EDIT=1 TUI_KB_INPUT="" TUI_KB_MSG="" ;;
    right) tui_goto $((TUI_PAGE + 1)) ;;
    back | left) tui_goto $((TUI_PAGE - 1)) ;;
  esac
}

# tui_keybind_overrides -> every action's keys as "id=Keys;...", for write_keybinds.
tui_keybind_overrides() {
  local id out=""
  for id in "${KB_IDS[@]}"; do out+="$id=${KB_KEY[$id]};"; done
  echo "${out%;}"
}

# --- The controller.

tui_draw() {
  tui_size
  if ((TUI_W < 80 || TUI_H < 24)); then tui_screen_small; else
    # A box on top (help, quit): the page dimmed under it.
    if [[ -n "${TUI_OVERLAY:-}" ]]; then
      TUI_DIM=1
      "tui_screen_$1" "${@:2}"
      TUI_DIM=""
      "tui_overlay_$TUI_OVERLAY"
    else
      "tui_screen_$1" "${@:2}"
    fi
  fi
  tui_flush
}

# tui_screen_page: the current wizard page; the help key in its footer.
tui_screen_page() {
  TUI_FOOT_HELP=1
  case "${TUI_PAGES[TUI_PAGE]}" in
    welcome) tui_screen_welcome ;;
    menu:* | drivers | extras) tui_screen_list ;;
    look) tui_screen_look ;;
    keybinds) TUI_PROGRESS="$((TUI_PAGE + 1)) ${#TUI_WIZARD[@]}"; tui_screen_keys ;;
    monitors) TUI_PROGRESS="$((TUI_PAGE + 1)) ${#TUI_WIZARD[@]}"; tui_screen_monitors ;;
    review) tui_screen_review ;;
  esac
  TUI_FOOT_HELP=""
}

# tui_goto INDEX: opens a wizard page with its cursor reset.
tui_goto() {
  local i
  TUI_PAGE=$1 TUI_SEL=0 TUI_TOP=0 TUI_BTN=0 TUI_JUMP=""
  case "${TUI_PAGES[TUI_PAGE]}" in
    look)
      tui_load_presets
      for i in "${!TUI_PRESETS[@]}"; do [[ "${TUI_PRESETS[i]}" == "$PRESET_CHOICE" ]] && TUI_SEL=$i; done
      ;;
    review) tui_plan ;;
    keybinds) TUI_KB_EDIT="" TUI_KB_MSG="" ;;
  esac
}

# tui_other_session_on ID -> 0 when a compositor other than ID is ticked.
tui_other_session_on() {
  local other
  for other in $(catalog_ids desktop); do
    if [[ "$other" != "$1" && -n "${TUI_ON[$other]:-}" ]]; then return 0; fi
  done
  return 1
}

# tui_list_key: a key on a menu, the drivers or the extras.
tui_list_key() {
  local id role n
  tui_page_ids
  n=${#TUI_IDS[@]}
  if ((n == 0)); then
    case "$KEY" in
      enter | right) tui_goto $((TUI_PAGE + 1)) ;;
      back | left) tui_goto $((TUI_PAGE - 1)) ;;
    esac
    return 0
  fi
  ((TUI_SEL < n)) || TUI_SEL=$((n - 1))
  id=${TUI_IDS[TUI_SEL]}
  case "$KEY" in
    up) TUI_SEL=$((TUI_SEL > 0 ? TUI_SEL - 1 : 0)) ;;
    down | tab) TUI_SEL=$((TUI_SEL < n - 1 ? TUI_SEL + 1 : TUI_SEL)) ;;
    home) TUI_SEL=0 ;;
    end) TUI_SEL=$((n - 1)) ;;
    pgup) TUI_SEL=$((TUI_SEL > 10 ? TUI_SEL - 10 : 0)) ;;
    pgdn) TUI_SEL=$((TUI_SEL + 10 < n ? TUI_SEL + 10 : n - 1)) ;;
    space)
      if [[ -z "${TUI_OFF_WHY[$id]:-}" ]]; then
        if [[ -n "${TUI_ON[$id]:-}" ]]; then
          # The last compositor stays: without one there is no desktop to log in to.
          if [[ "${CAT_ROLE[$id]:-}" == session ]] && ! tui_other_session_on "$id"; then return 0; fi
          TUI_ON[$id]=""
        else
          TUI_ON[$id]=1
        fi
        tui_sync
      fi
      ;;
    d)
      role=${CAT_ROLE[$id]:-}
      if [[ -n "$role" ]]; then
        TUI_ON[$id]=1 TUI_DEFAULT[$role]=$id
        # Next to another desktop only the defaults picked here change (see default_changed).
        [[ " $TUI_DEFAULTS_SET " == *" $role "* ]] || TUI_DEFAULTS_SET+=" $role"
        tui_sync
      fi
      ;;
    enter | right) tui_goto $((TUI_PAGE + 1)) ;;
    back | left) tui_goto $((TUI_PAGE - 1)) ;;
  esac
}

# tui_wizard: the choices, page by page. Returns 0 on "Install now", 1 on quit.
tui_wizard() {
  local pager="" review=$((${#TUI_PAGES[@]} - 1))
  TUI_OVERLAY="" TUI_QUICK=""
  tui_goto 0
  while true; do
    if [[ -n "$pager" ]]; then tui_draw pager; else tui_draw page; fi
    tui_read_key 1
    [[ -z "$KEY" ]] && continue
    if [[ -n "$TUI_OVERLAY" ]]; then
      tui_overlay_key || return 1
      continue
    fi
    if [[ -n "$pager" ]]; then
      local page=$((TUI_R1 - TUI_R0)) max=$((${#TUI_PAGER[@]} - (TUI_R1 - TUI_R0)))
      ((max < 0)) && max=0
      case "$KEY" in
        up) TUI_OFF=$((TUI_OFF > 0 ? TUI_OFF - 1 : 0)) ;;
        down) TUI_OFF=$((TUI_OFF < max ? TUI_OFF + 1 : max)) ;;
        pgup) TUI_OFF=$((TUI_OFF > page ? TUI_OFF - page : 0)) ;;
        pgdn | space) TUI_OFF=$((TUI_OFF + page < max ? TUI_OFF + page : max)) ;;
        home) TUI_OFF=0 ;;
        end) TUI_OFF=$max ;;
        esc | back | left | enter | q | click) pager="" ;;
      esac
      continue
    fi
    # A click acts like the key of what was clicked (a row, a button, a step, a key in the footer).
    if [[ "$KEY" == click ]]; then
      tui_click
      [[ -z "$KEY" && -z "$KEY_CHAR" ]] && continue
    fi
    # On the keybindings page Esc and letters belong to the edit field while it is open.
    if [[ "${TUI_PAGES[TUI_PAGE]}" == keybinds ]] && { [[ -n "${TUI_KB_EDIT:-}" ]] || [[ "$KEY_CHAR" == [rR] ]]; }; then
      tui_keys_key
      continue
    fi
    if [[ "$KEY_CHAR" == "?" ]]; then TUI_OVERLAY=help; continue; fi
    if [[ "$KEY_CHAR" == [vV] ]]; then tui_jump_review; continue; fi
    # The monitors page uses letters (R, S, B, A, L) and the arrows itself.
    if [[ "${TUI_PAGES[TUI_PAGE]}" == monitors && "$KEY" != esc && "$KEY" != q ]]; then
      tui_monitors_key
      continue
    fi
    if [[ "$KEY" == esc || "$KEY" == q ]]; then TUI_OVERLAY=quit TUI_QBTN=1; continue; fi
    case "${TUI_PAGES[TUI_PAGE]}" in
      welcome)
        case "$KEY" in
          tab | right) TUI_BTN=$(((TUI_BTN + 1) % 3)) ;;
          left) TUI_BTN=$(((TUI_BTN + 2) % 3)) ;;
          enter)
            case "$TUI_BTN" in
              0) tui_goto 1 ;;
              1) TUI_QUICK=1; tui_goto "$review" ;;
              2) TUI_OVERLAY=quit TUI_QBTN=1 ;;
            esac
            ;;
        esac
        ;;
      menu:* | drivers | extras) tui_list_key ;;
      keybinds) tui_keys_key ;;
      monitors) tui_monitors_key ;;
      look)
        case "$KEY" in
          up) TUI_SEL=$((TUI_SEL > 0 ? TUI_SEL - 1 : 0)) ;;
          down | tab) TUI_SEL=$((TUI_SEL < ${#TUI_PRESETS[@]} - 1 ? TUI_SEL + 1 : TUI_SEL)) ;;
          space) PRESET_CHOICE=${TUI_PRESETS[TUI_SEL]} ;;
          enter | right) PRESET_CHOICE=${TUI_PRESETS[TUI_SEL]}; tui_goto $((TUI_PAGE + 1)) ;;
          back | left) tui_goto $((TUI_PAGE - 1)) ;;
        esac
        ;;
      review)
        case "$KEY" in
          tab | right) TUI_BTN=$(((TUI_BTN + 1) % 3)) ;;
          left) TUI_BTN=$(((TUI_BTN + 2) % 3)) ;;
          back) tui_review_back ;;
          enter)
            case "$TUI_BTN" in
              0) return 0 ;;
              1) tui_pager_lines; TUI_OFF=0; pager=1 ;;
              2) tui_review_back ;;
            esac
            ;;
        esac
        ;;
    esac
  done
}

# tui_answers: the wizard's choices as the variables the install steps read.
tui_answers() {
  local key
  tui_sync
  export ASSUME=yes DEFER_FINGERPRINT=1 DEFER_MOK=1 APPLY_DEFAULTS=1 PRESET_CHOICE SOFTWARE_ITEMS
  export DEFAULT_TERMINAL DEFAULT_BROWSER DEFAULT_FILES DEFAULT_EDITOR DEFAULT_SESSION DRIVER_ITEMS
  # Next to another desktop: its login screen or Noctalia's, the look shared or not, and only the defaults picked here.
  if alongside; then
    if [[ -n "${TUI_ON[login-screen]:-}" ]]; then LOGIN_SCREEN=noctalia; else LOGIN_SCREEN=keep; fi
    if [[ -n "${TUI_ON[share-look]:-}" ]]; then SHARE_LOOK=yes; else SHARE_LOOK=no; fi
    DEFAULTS_CHANGED=${TUI_DEFAULTS_SET# }
    export LOGIN_SCREEN SHARE_LOOK DEFAULTS_CHANGED
  fi
  KEYBIND_OVERRIDES=$(tui_keybind_overrides)
  export KEYBIND_OVERRIDES
  # The monitor layout is saved only when you changed something, so an earlier layout made while docked stays.
  if [[ -n "${TUI_MON_CHANGED:-}" ]]; then export SAVE_MONITORS=1; fi
  for key in home-snapshots grub-btrfs; do
    if [[ "${TUI_OFF_WHY[$key]:-}" == "already on" ]]; then continue; fi
    if [[ -n "${TUI_ON[$key]:-}" ]]; then export "ANSWER_${key//-/_}=yes"; else export "ANSWER_${key//-/_}=no"; fi
  done
  if [[ -n "${TUI_ON[nvidia]:-}" ]]; then export NVIDIA=yes; else export NVIDIA=no; fi
}

# tui_remember_no: fingerprint login and the NVIDIA driver, offered and left unticked, are a "no" like one given to
# ask_once, so `update` doesn't ask about them; ticked again, the "no" is forgotten. (The other extras' answers are
# remembered when their step runs, see tui_answers.)
tui_remember_no() {
  local key
  mkdir -p "$STATE_DIR"
  for key in fingerprint nvidia; do
    if [[ -n "${TUI_ON[$key]:-}" ]]; then
      rm -f "$STATE_DIR/declined-$key"
    elif [[ "$key" == nvidia && -n "${HW_FOUND[nvidia]:-}" ]] || [[ "$key" == fingerprint && -z "${TUI_OFF_WHY[$key]:-}" ]]; then
      : >"$STATE_DIR/declined-$key"
    fi
  done
}

# tui_install [FROM]: runs STEPS one by one in the background, drawing progress; FROM (default 0) is the step to start
# with, for "Try again". TUI_OK is "yes" when all of them worked, "no"
# when one failed. L switches between the tips and the whole log.
# Call it as a plain command, never as `if tui_install` or `tui_install ||`: in a condition bash ignores set -e in
# everything below it, the steps too, so a failed command would go unnoticed and the step count as done. The drawing is
# the part that may fail without stopping the install, hence its `|| true`.
tui_install() {
  local i pid from=${1:-0} STEP_FN
  if ((from == 0)); then TUI_STATE=() TUI_SPENT=0; fi
  TUI_FULL_LOG="" TUI_OK=no
  for i in "${!STEPS[@]}"; do if ((i >= from)); then TUI_STATE[i]=todo; fi; done
  mkdir -p "$(dirname "$LOG_FILE")"
  : >>"$LOG_FILE"
  SECONDS=$TUI_SPENT # the time on the last page doesn't count
  for i in "${!STEPS[@]}"; do
    if ((i < from)); then continue; fi
    STEP_FN=${STEPS[i]#*|}
    failed_forget "$STEP_FN"
    if [[ "$STEP_FN" == setup_nvidia && "${NVIDIA:-}" == no ]]; then TUI_STATE[i]=skip; continue; fi
    TUI_STEP=$i TUI_STATE[i]=run
    TUI_LOG_START=$(stat -c %s "$LOG_FILE")
    printf '\n==> %s\n' "${STEPS[i]%%|*}" >>"$LOG_FILE"
    ("$STEP_FN") >>"$LOG_FILE" 2>&1 </dev/null &
    pid=$!
    trap 'kill "$pid" 2>/dev/null; tui_stop; echo "Stopped. Run install.sh again to continue; finished steps are skipped."; exit 130' INT TERM
    while kill -0 "$pid" 2>/dev/null; do
      tui_draw install || true
      tui_read_key 0.3 || true
      if [[ "$KEY" == click ]]; then tui_click || true; fi
      if [[ "$KEY_CHAR" == [lL] ]]; then
        if [[ -n "$TUI_FULL_LOG" ]]; then TUI_FULL_LOG=""; else TUI_FULL_LOG=1; fi
      fi
    done
    if ! wait "$pid"; then TUI_STATE[i]=fail TUI_SPENT=$SECONDS; return 0; fi
    TUI_STATE[i]="done"
  done
  TUI_OK=yes TUI_SPENT=$SECONDS
}

# tui_done_buttons OK -> TUI_DONE_BTNS: the last page's buttons, the likeliest first. Next to another desktop whose login
# screen stays, Exit comes before Reboot: logging out is enough.
tui_done_buttons() {
  TUI_DONE_BTNS=()
  if [[ "$1" != yes || -n "$(failed_labels)" ]]; then TUI_DONE_BTNS+=(retry); fi
  if [[ "$1" != yes ]]; then
    TUI_DONE_BTNS+=(exit)
  elif [[ -n "${HOST_LABEL:-}" && -z "${TUI_ON[login-screen]:-}" ]]; then
    TUI_DONE_BTNS+=(exit reboot)
  else
    TUI_DONE_BTNS+=(reboot exit)
  fi
}

# tui_done_page OK: the last page -> TUI_CHOICE: retry, reboot or exit.
tui_done_page() {
  local ok=$1 n
  tui_done_buttons "$ok"
  n=${#TUI_DONE_BTNS[@]} TUI_BTN=0 TUI_CHOICE=exit
  while true; do
    tui_draw "done" "$ok"
    tui_read_key 1
    if [[ "$KEY" == click ]]; then tui_click; fi
    case "$KEY" in
      tab | right) TUI_BTN=$(((TUI_BTN + 1) % n)) ;;
      left) TUI_BTN=$(((TUI_BTN + n - 1) % n)) ;;
      enter) TUI_CHOICE=${TUI_DONE_BTNS[TUI_BTN]}; return 0 ;;
      esc | q) return 0 ;;
    esac
  done
}

# tui_retry_from OK -> the step "Try again" starts with: the one that stopped the install, or, when only apps are missing,
# the package sources (one of them may have been the reason). What is installed already goes by quickly.
tui_retry_from() {
  local i
  if [[ "$1" != yes ]]; then echo "$TUI_STEP"; return 0; fi
  for i in "${!STEPS[@]}"; do
    if [[ "${STEPS[i]#*|}" == setup_repos ]]; then echo "$i"; return 0; fi
  done
  echo 0
}

# tui_finish OK: closes the installer after the last page; what needs the terminal comes now, then the reboot.
tui_finish() {
  local ok=$1
  tui_stop
  if [[ "$ok" != yes ]]; then
    warn "Stopped at ${STEPS[TUI_STEP]%%|*}. Full log: $LOG_FILE"
    return 1
  fi
  if [[ -n "${TUI_ON[fingerprint]:-}" ]]; then ANSWER_fingerprint=yes enroll_fingerprint; fi
  # Secure Boot's one-time password needs the terminal too.
  if [[ "${NVIDIA:-}" == yes ]] || akmod_driver_on; then driver_key_enroll || warn "The driver's key isn't enrolled: run sudo mokutil --import $DRIVER_KEY before you reboot."; fi
  if [[ "$TUI_CHOICE" == reboot ]]; then sudo systemctl reboot; fi
  if [[ -n "${HOST_LABEL:-}" && -z "${TUI_ON[login-screen]:-}" ]]; then
    log "Done. Log out; $(host_session_hint)"
  else
    log "Done. Reboot to start $(session_label): systemctl reboot"
  fi
}

tui_main() {
  preflight_checks
  tui_pages
  kb_load
  mon_scan
  mon_load
  TUI_MODE=$(tui_color_mode "${TERM:-}" "${COLORTERM:-}")
  tui_colors "$TUI_MODE"
  tui_glyphs "${TERM:-}"
  tui_detect
  tui_defaults
  tui_installed_scan
  tui_start
  if ! tui_wizard; then
    tui_stop
    echo "Nothing was changed."
    return 0
  fi
  tui_plan
  tui_answers
  # The password prompt happens on the normal screen, once; then sudo stays fresh for the whole run.
  tui_stop
  echo "The installer needs your password once, for dnf and the system settings."
  sudo_session
  host_remember
  save_choices
  tui_remember_no
  tui_start
  tui_install
  while true; do
    tui_done_page "$TUI_OK"
    if [[ "$TUI_CHOICE" != retry ]]; then break; fi
    # The page may have been open for a while: ask again on the normal screen if sudo forgot the password.
    if ! sudo -n true 2>/dev/null; then tui_stop; sudo -v; tui_start; fi
    tui_install "$(tui_retry_from "$TUI_OK")"
  done
  tui_finish "$TUI_OK"
}

# tui_hit ROW COL WIDTH ACTION: a place the mouse can click (see tui_click).
tui_hit() {
  [[ -z "${TUI_DIM:-}" ]] || return 0
  TUI_HITS+=("$1 $2 $(($2 + $3 - 1)) $4")
}

# tui_click: the action of the clicked place, as a key: "goto N" opens page N, "row I" picks row I (and ticks it),
# "btn I" presses button I, "key NAME" and "char C" act like that key. Nothing clickable there: KEY="".
tui_click() {
  local i row c1 c2 act arg
  for ((i = ${#TUI_HITS[@]} - 1; i >= 0; i--)); do
    read -r row c1 c2 act arg <<<"${TUI_HITS[i]}"
    ((MOUSE_Y == row && MOUSE_X >= c1 && MOUSE_X <= c2)) || continue
    KEY="" KEY_CHAR=""
    case "$act" in
      goto) tui_goto "$arg" ;;
      row) TUI_SEL=$arg KEY=space ;;
      btn) TUI_BTN=$arg KEY=enter ;;
      key) KEY=$arg ;;
      char) KEY=other KEY_CHAR=$arg ;;
    esac
    return 0
  done
  KEY=""
}

# The wizard's steps in groups; the sidebar opens the group of the current step and folds the others into a line.
# "LABEL|first|last" by TUI_WIZARD index (tui_pages fills it).
tui_groups() {
  local n=${#TUI_WIZARD[@]} menus=$((${#CATEGORIES[@]}))
  TUI_GROUPS=("|0|0" "Software|1|$menus" "System|$((menus + 1))|$((menus + 3))" "Look & keys|$((menus + 4))|$((menus + 5))"
    "Review & install|$((menus + 6))|$((n - 1))")
}

# tui_step_count INDEX -> what a step holds, for the sidebar: the apps ticked in a menu, the drivers and extras
# ticked, the monitors on, the look, the keybindings changed.
tui_step_count() {
  local page=${TUI_PAGES[$1]:-} id n=0 c
  case "$page" in
    menu:*) for id in ${TUI_MENU_IDS[${page#menu:}]}; do [[ -n "${TUI_ON[$id]:-}" ]] && n=$((n + 1)); done ;;
    drivers) for id in $TUI_DRIVER_IDS; do [[ -n "${TUI_ON[$id]:-}" ]] && n=$((n + 1)); done ;;
    extras) for id in $TUI_EXTRA_IDS; do [[ -n "${TUI_ON[$id]:-}" ]] && n=$((n + 1)); done ;;
    monitors) for c in "${MON_ORDER[@]}"; do [[ -n "${MON_ON[$c]:-}" ]] && n=$((n + 1)); done ;;
    look) [[ "${PRESET_CHOICE:-off}" != off ]] && echo "$PRESET_CHOICE"; return 0 ;;
    keybinds) for id in "${KB_IDS[@]}"; do [[ "${KB_KEY[$id]}" != "${KB_DEFAULT[$id]}" ]] && n=$((n + 1)); done ;;
    *) return 0 ;;
  esac
  ((n > 0)) && echo "$n"
  return 0
}

# tui_key_action KEY -> the click action of a key shown in the footer.
tui_key_action() {
  case "$1" in
    Enter) echo "key enter" ;; Backspace) echo "key back" ;; Esc) echo "key esc" ;; Space) echo "key space" ;;
    Tab) echo "key tab" ;; D) echo "key d" ;; R) echo "char r" ;; L) echo "char l" ;; V) echo "char v" ;; "?") echo "char ?" ;;
    *) echo "" ;;
  esac
}

# tui_card ROW COL WIDTH HEIGHT TITLE: a filled box (help, quit) on top of a dimmed screen.
tui_card() {
  local r
  for ((r = $1; r < $1 + $4; r++)); do tui_put "$r" "$2" "$3" "fg,surface" "$(printf '%*s' "$3" '')"; done
  tui_put "$1" "$2" "$3" "line,surface" "$G_TL$(tui_repeat "$G_H" $(($3 - 2)))$G_TR"
  for ((r = $1 + 1; r < $1 + $4 - 1; r++)); do
    tui_put "$r" "$2" 1 "line,surface" "$G_V"
    tui_put "$r" $(($2 + $3 - 1)) 1 "line,surface" "$G_V"
  done
  tui_put $(($1 + $4 - 1)) "$2" "$3" "line,surface" "$G_BL$(tui_repeat "$G_H" $(($3 - 2)))$G_BR"
  tui_put "$1" $(($2 + 2)) $(($3 - 4)) "accent,surface,b" " $5 "
}

# tui_overlay_help: the keys and the words the pages use, in plain language.
tui_overlay_help() {
  local w=$((TUI_W - 8 < 76 ? TUI_W - 8 : 76)) h=$((TUI_H - 4 < 24 ? TUI_H - 4 : 24)) r c line k v
  local row=$(((TUI_H - h) / 2 + 1)) col=$(((TUI_W - w) / 2 + 1))
  local -a lines=("KEYS|" "Up Down|move in a list (the mouse wheel too)" "Space|tick or untick, choose" "D|make it the default (★)"
    "Enter|next page (Backspace: previous page)" "V|straight to the review, from any page" "Esc, Q|quit (asks first; nothing has changed yet)"
    "Mouse|click a row, a button or a step in the sidebar" "|" "WORDS|"
    "Compositor|draws your windows; Umbriel is Noctalia's own" "Fallback|a second desktop on the login screen, for emergencies"
    "Terra|a community repository for Fedora with newer apps" "Flathub|sandboxed apps that update on their own"
    "Look|colors, fonts, bar and widgets; switch later any time")
  if [[ -n "${HOST_LABEL:-}" ]]; then lines+=("$HOST_LABEL|stays as it is; Noctalia comes next to it"); fi
  tui_card "$row" "$col" "$w" "$h" "Help"
  r=$((row + 2)) c=$((col + 3))
  for line in "${lines[@]}"; do
    ((r < row + h - 2)) || break
    k=${line%%|*} v=${line#*|}
    if [[ -z "$v" ]]; then tui_put "$r" "$c" 20 "muted,surface,b" "$k"; else
      tui_put "$r" "$c" 13 "bright,surface,b" "$k"
      tui_put "$r" $((c + 14)) $((w - 18)) "fg,surface" "${v//★/$G_STAR}"
    fi
    r=$((r + 1))
  done
  tui_put $((row + h - 2)) "$c" $((w - 6)) "muted,surface" "Press ? or Esc to close."
}

# tui_overlay_quit: asks before throwing the choices away.
tui_overlay_quit() {
  local w=52 h=8 row col
  row=$(((TUI_H - h) / 2 + 1)) col=$(((TUI_W - w) / 2 + 1))
  tui_card "$row" "$col" "$w" "$h" "Quit the installer?"
  tui_put $((row + 2)) $((col + 3)) $((w - 6)) "fg,surface" "Nothing has changed. Run it again any time;"
  tui_put $((row + 3)) $((col + 3)) $((w - 6)) "fg,surface" "your choices so far are not kept."
  local save=$TUI_C0
  TUI_C0=$((col + 3))
  tui_buttons $((row + 5)) "$TUI_QBTN" "Quit" "Stay"
  TUI_C0=$save
}

tui_extras_alongside() {
  local dm=${TUI_DM:-its login screen}
  TUI_EXTRAS+=("login-screen|Noctalia login screen|Replace $dm with Noctalia's login screen. Without it, $dm stays and lists your compositors as sessions."
    "share-look|The look in $HOST_LABEL too|Noctalia's colors, icons and fonts also for GTK and KDE apps in $HOST_LABEL. Without it, $HOST_LABEL keeps its own look and Noctalia styles only its own sessions.")
}

# tui_subtitle PAGE -> one line in plain words: what the page is for.
tui_subtitle() {
  case "$1" in
    menu:desktop) echo "The compositor draws your windows. Tick one or more; $G_STAR is the one the login screen starts." ;;
    menu:fallback)
      if [[ -n "${HOST_LABEL:-}" ]]; then echo "$HOST_LABEL is already your fallback desktop, so nothing is needed here."; else
        echo "A second, minimal desktop on the login screen, for when the compositor breaks. Optional."; fi ;;
    menu:terminal) echo "Tick the terminals you want. $G_STAR opens with Super+Return." ;;
    menu:browser) echo "Tick the browsers you want. $G_STAR is the one your links open in." ;;
    menu:files) echo "File managers. $G_STAR opens your folders (Super+E)." ;;
    menu:office) echo "Documents, PDFs, notes and text. $G_STAR opens text files (Super+T)." ;;
    menu:media) echo "Music, video and pictures." ;;
    menu:creative) echo "Drawing, photos, video editing and screen recording." ;;
    menu:chat) echo "Messengers, calls and mail." ;;
    menu:gaming) echo "Steam, launchers and tools that help games run." ;;
    menu:dev) echo "Editors, IDEs, containers and developer tools." ;;
    menu:langs) echo "Programming languages and their package managers." ;;
    menu:ai) echo "Coding agents for the terminal; they install into your home folder." ;;
    menu:utils) echo "Small tools for every day." ;;
    drivers) echo "What this machine's hardware needs. The recommended ones are ticked." ;;
    extras) echo "Things to set up besides the apps." ;;
    *) echo "" ;;
  esac
}

# tui_source_color LABEL -> the color a source is shown in: Fedora, RPM Fusion, Terra and Flathub each their own,
# the rest (vendors, npm, downloads) muted.
tui_source_color() {
  case "$1" in Fedora) echo blue ;; "RPM Fusion") echo orange ;; Terra) echo purple ;; Flathub) echo green ;; *) echo muted ;; esac
}

# tui_installed_scan: TUI_INSTALLED[id] for apps and drivers already on the machine (their first package, or the
# Flatpak), so a second run shows what is there. One rpm and one flatpak call.
tui_installed_scan() {
  local id pkg name
  local -A first=() have=()
  declare -gA TUI_INSTALLED=()
  for id in "${CAT_IDS[@]}"; do
    case "${CAT_SOURCE[$id]}" in npm | uvtool | script) continue ;; esac
    first[$id]=${CAT_PACKAGES[$id]%% *}
  done
  for id in $TUI_DRIVER_IDS; do first[$id]=${DRV_PACKAGES[$id]%% *}; done
  while read -r name; do [[ -n "$name" ]] && have[$name]=1; done < <(
    rpm -q --qf '%{NAME}\n' "${first[@]}" 2>/dev/null | grep -v ' ' || true
    flatpak list --app --columns=application 2>/dev/null || true
  )
  for id in "${!first[@]}"; do
    pkg=${first[$id]}
    [[ -n "${have[$pkg]:-}" ]] && TUI_INSTALLED[$id]=1
  done
  return 0
}

# tui_step_line N TITLE TEXT: a numbered step of "How it works".
tui_step_line() {
  tui_put "$TUI_ROW" "$TUI_C0" 3 "page,accent,b" " $1 "
  tui_put "$TUI_ROW" $((TUI_C0 + 4)) 8 "bright,,b" "$2"
  tui_put "$TUI_ROW" $((TUI_C0 + 13)) $((${TUI_TW:-$TUI_CW} - 13)) fg "$3"
  TUI_ROW=$((TUI_ROW + 1))
}

# tui_row_label ID -> the name of an app, a driver or an extra.
tui_row_label() {
  if [[ -n "${CAT_LABEL[$1]:-}" ]]; then echo "${CAT_LABEL[$1]}"; elif [[ -n "${DRV_LABEL[$1]:-}" ]]; then echo "${DRV_LABEL[$1]}"; else tui_extra "$1" label; fi
}

# tui_details ID WIDE: what it is, where it comes from, whether it is installed, and the keys for it.
tui_details() {
  local id=$1 wide=$2 role src
  if [[ -n "${CAT_LABEL[$id]:-}" ]]; then
    tui_text fg "${CAT_ABOUT[$id]}"
    ((wide)) || return 0
    tui_recommended "$id"
    tui_gap
    src=$(tui_source_label "$id")
    tui_kv Source "$src" "$(tui_source_color "$src")"
    case "${CAT_SOURCE[$id]}" in
      script) ;;
      *) tui_kv Package "${CAT_PACKAGES[$id]}" cyan ;;
    esac
    if [[ -n "${TUI_INSTALLED[$id]:-}" ]]; then tui_kv Status "already installed" cyan; fi
    role=${CAT_ROLE[$id]:-}
    tui_gap
    tui_keyline Space "tick it"
    if [[ -n "$role" ]]; then
      if [[ "$role" == session ]]; then
        if [[ "${TUI_DEFAULT[$role]:-}" == "$id" ]]; then tui_text accent "$G_STAR the login screen starts it"; else tui_keyline D "the login screen starts it"; fi
      elif [[ "${TUI_DEFAULT[$role]:-}" == "$id" ]]; then
        tui_text accent "$G_STAR the default $role"
      else
        tui_keyline D "make it the default $role"
      fi
    fi
  elif [[ -n "${DRV_LABEL[$id]:-}" ]]; then
    tui_text fg "${DRV_ABOUT[$id]}"
    ((wide)) || return 0
    tui_gap
    tui_kv Found "${HW_FOUND[$id]}" fg
    src=$(tui_source_label "$id")
    tui_kv Source "$src" "$(tui_source_color "$src")"
    tui_kv Package "${DRV_PACKAGES[$id]}" cyan
    if [[ -n "${TUI_INSTALLED[$id]:-}" ]]; then tui_kv Status "already installed" cyan; fi
  else
    tui_text fg "$(tui_extra "$id" about)"
    if ((wide)); then tui_recommended "$id"; fi
    if [[ "$id" == fingerprint && -n "${HW_FOUND[fingerprint-reader]:-}" ]]; then tui_text muted "found: ${HW_FOUND[fingerprint-reader]}"; fi
    if [[ -n "${TUI_OFF_WHY[$id]:-}" ]]; then tui_gap; tui_text muted "${TUI_OFF_WHY[$id]}"; fi
  fi
}

# tui_recommended ID: why it fits Noctalia best, for the few that do.
tui_recommended() {
  if [[ -n "${RECOMMENDED[$1]:-}" ]]; then tui_gap; tui_text green "Recommended: ${RECOMMENDED[$1]}"; fi
}

# tui_kv KEY VALUE COLOR: a "Source  Terra" line in the details.
tui_kv() {
  ((TUI_ROW <= ${TUI_RLIMIT:-$TUI_R1})) || return 0
  tui_put "$TUI_ROW" "$TUI_COL" 9 muted "$1"
  tui_put "$TUI_ROW" $((TUI_COL + 9)) $((TUI_TW - 9)) "$3" "$2"
  TUI_ROW=$((TUI_ROW + 1))
}

# tui_keyline KEY TEXT [WIDTH]: a key cap and what it does, the text WIDTH columns in (at least past the key).
tui_keyline() {
  local kw=${3:-9}
  ((TUI_ROW <= ${TUI_RLIMIT:-$TUI_R1})) || return 0
  ((${#1} + 3 > kw)) && kw=$((${#1} + 3))
  tui_put "$TUI_ROW" "$TUI_COL" $((${#1} + 2)) "bright,line,b" " $1 "
  tui_put "$TUI_ROW" $((TUI_COL + kw)) $((TUI_TW - kw)) fg "$2"
  TUI_ROW=$((TUI_ROW + 1))
}

# tui_legend ROW: what the source colors mean.
tui_legend() {
  local col=$TUI_C0 s
  tui_put "$1" "$col" 22 muted "Where apps come from:"
  col=$((col + 22))
  for s in Fedora "RPM Fusion" Terra Flathub; do
    tui_put "$1" "$col" ${#s} "$(tui_source_color "$s")" "$s"
    col=$((col + ${#s} + 2))
  done
  tui_put "$1" "$col" $((TUI_C0 + TUI_CW - col)) muted "vendor repos $G_DOT $G_INST installed"
}

# tui_group_of INDEX -> the name of the step's group, for the top bar.
tui_group_of() {
  local g label first last
  for g in "${TUI_GROUPS[@]}"; do
    IFS='|' read -r label first last <<<"$g"
    if (($1 >= first && $1 <= last)); then echo "${label:-Welcome}"; return 0; fi
  done
}

# tui_rgb HEX -> REPLY: the escape-code color for the color mode, as "38;2;r;g;b" style digits without the 38/48.
tui_rgb() {
  local r=$((16#${1:0:2})) g=$((16#${1:2:2})) b=$((16#${1:4:2}))
  if [[ "$TUI_MODE" == truecolor ]]; then REPLY="2;$r;$g;$b"; return 0; fi
  if ((r == g && g == b)); then
    if ((r < 8)); then REPLY="5;16"; elif ((r > 248)); then REPLY="5;231"; else REPLY="5;$(((r - 8) * 24 / 247 + 232))"; fi
    return 0
  fi
  REPLY="5;$((16 + 36 * ((r * 5 + 127) / 255) + 6 * ((g * 5 + 127) / 255) + (b * 5 + 127) / 255))"
}

# tui_preview ROW COL WIDTH HEIGHT NAME: NAME's preview in WIDTH x HEIGHT characters (nothing on the console, in a
# dimmed screen or without a preview file).
tui_preview() {
  local row=$1 col=$2 w=$3 h=$4 name=$5 key file pw ph x y py1 py2 px line="" c1 c2 i
  [[ "$TUI_MODE" != 16 && -z "${TUI_DIM:-}" ]] || return 0
  file="$REPO_DIR/config/noctalia/previews/$name.txt"
  [[ -f "$file" ]] || return 0
  declare -gA TUI_PV_CACHE
  key="$name:$w:$h:$TUI_MODE"
  if [[ -z "${TUI_PV_CACHE[$key]:-}" ]]; then
    local -a px_rows
    mapfile -t px_rows <"$file"
    read -r pw ph <<<"${px_rows[0]}"
    local out=""
    for ((y = 0; y < h; y++)); do
      py1=$((1 + (2 * y) * ph / (2 * h))) py2=$((1 + (2 * y + 1) * ph / (2 * h)))
      line=""
      for ((x = 0; x < w; x++)); do
        px=$(((x * pw / w) * 6))
        tui_rgb "${px_rows[py1]:px:6}"; c1=$REPLY
        tui_rgb "${px_rows[py2]:px:6}"; c2=$REPLY
        line+="${E}[38;${c1};48;${c2}m▀"
      done
      out+="$line"$'\n'
    done
    TUI_PV_CACHE[$key]=$out
  fi
  i=0
  while IFS= read -r line; do
    TUI_BUF+="${E}[$((row + i));${col}H$line${E}[0m"
    i=$((i + 1))
  done <<<"${TUI_PV_CACHE[$key]%$'\n'}"
}

# tui_look_colors NAME -> the eight colors of a look's "# colors =" line (surface, card, text, accents), without #.
tui_look_colors() {
  sed -n 's/^# colors = //p' "$REPO_DIR/config/noctalia/presets/$1.toml" 2>/dev/null | tr -d '#'
}

# tui_swatches ROW COL NAME [SMALL]: the palette as blocks (three small dots with SMALL); nothing on the console.
tui_swatches() {
  local hex col=$2 i=0 w=3
  [[ "$TUI_MODE" != 16 && -z "${TUI_DIM:-}" ]] || return 0
  [[ -n "${4:-}" ]] && w=1
  for hex in $(tui_look_colors "$3"); do
    if [[ -n "${4:-}" ]] && ((i != 0 && i != 3 && i != 4)); then i=$((i + 1)); continue; fi
    tui_rgb "$hex"
    if [[ -n "${4:-}" ]]; then
      TUI_BUF+="${E}[$1;${col}H${E}[0m${E}[38;${REPLY}m$G_SWATCH${E}[0m"
    else
      TUI_BUF+="${E}[$1;${col}H${E}[0m${E}[38;${REPLY}m$(tui_repeat "$G_FULL" "$w")${E}[0m"
    fi
    col=$((col + w + 1)) i=$((i + 1))
  done
}

# The install steps in words for people.
tui_step_title() {
  case "$1" in
    "Language, keyboard") echo "Language and keyboard" ;; Repositories) echo "Adding the package sources" ;;
    Packages) echo "Installing packages" ;; "Flatpak apps") echo "Installing Flatpak apps" ;;
    "Other apps") echo "Installing the other apps" ;; "Your configuration") echo "Setting up your desktop" ;;
    System) echo "Setting up the system" ;; NVIDIA) echo "The NVIDIA driver" ;; "Optional steps") echo "Snapshots and extras" ;;
    *) echo "$1" ;;
  esac
}

# The tips while installing, with your own keys.
tui_tips() {
  TUI_TIPS=("${KB_KEY[launcher]:-Super+Space} opens the launcher. Type to find apps, files and emoji, or to work out a sum."
    "${KB_KEY[terminal]:-Super+Return} opens your terminal, ${KB_KEY[browser]:-Super+W} the browser and ${KB_KEY[files]:-Super+E} your files."
    "Switch the look any time: noctalia-preset lists them, noctalia-preset hanami picks one."
    "One command updates everything: update (packages, Flatpaks, firmware, drivers and these defaults)."
    "${KB_KEY[overview]:-Super+O} shows every desk and window at once; type there to start an app."
    "${KB_KEY[clipboard]:-Super+V} brings back what you copied before, pictures too."
    "Change any key later: keybinds lists them, keybinds set ACTION KEYS changes one."
    "${KB_KEY[control-center]:-Super+X} opens the control center: Wi-Fi, Bluetooth, sound, night light."
    "A snapshot is taken before and after every update, so a bad one can be rolled back."
    "Docking a laptop? monitors arranges the screens and remembers the layout."
    "${KB_KEY[screenshot]:-Print} takes a screenshot of an area, ${KB_KEY[record]:-Super+Shift+S} records the screen."
    "The Plasma or GNOME session on the login screen is there for when something breaks.")
}

# tui_overlay_key: a key while the help or the quit question is open. Returns 1 to quit the installer.
tui_overlay_key() {
  local save
  if [[ "$KEY" == click ]]; then
    save=$TUI_BTN
    tui_click
    if [[ "$TUI_OVERLAY" == quit && "$KEY" == enter ]]; then TUI_QBTN=$TUI_BTN; fi
    TUI_BTN=$save
    # A click outside the help box closes it.
    if [[ "$TUI_OVERLAY" == help && -z "$KEY" ]]; then TUI_OVERLAY=""; return 0; fi
  fi
  case "$TUI_OVERLAY" in
    help)
      if [[ "$KEY" == esc || "$KEY" == q || "$KEY" == enter || "$KEY_CHAR" == "?" ]]; then TUI_OVERLAY=""; fi
      ;;
    quit)
      case "$KEY" in
        tab | right | left) TUI_QBTN=$(((TUI_QBTN + 1) % 2)) ;;
        enter) if ((TUI_QBTN == 0)); then return 1; fi; TUI_OVERLAY="" ;;
        esc) TUI_OVERLAY="" ;;
        *) case "$KEY_CHAR" in y | Y) return 1 ;; n | N) TUI_OVERLAY="" ;; esac ;;
      esac
      ;;
  esac
  return 0
}

# tui_review_back: from the review back to where you came from (the welcome screen after a quick install).
tui_review_back() {
  if [[ -n "$TUI_JUMP" ]]; then
    tui_goto "$TUI_JUMP"
  elif [[ -n "$TUI_QUICK" ]]; then
    TUI_QUICK=""; tui_goto 0; TUI_BTN=1
  else
    tui_goto $((TUI_PAGE - 1))
  fi
}

# tui_jump_review: V on any page goes straight to the review; Back returns to that page.
tui_jump_review() {
  local from=$TUI_PAGE review=$((${#TUI_PAGES[@]} - 1))
  if ((from == review)); then return 0; fi
  tui_goto "$review"
  TUI_JUMP=$from
}

tui_pages
