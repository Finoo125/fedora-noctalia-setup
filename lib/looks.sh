# shellcheck shell=bash
# Looks: a Noctalia preset (config/noctalia/presets/NAME.toml) styles the shell; its header lines name what Noctalia
# doesn't style itself:
#   # icons = Papirus-Dark                                            icon theme of GTK and KDE apps
#   # folders = orange                                                (optional) Papirus' folder color, blue without it
#   # font = Inter 11                                                 (optional) GTK and KDE apps' font, Noto Sans 11 without it
#   # wallpaper-at = 06:00 ~/Pictures/Wallpapers/a.jpg https://...    (optional, repeated) the wallpaper from that time
#                                                                     on, downloaded from the URL; a timer switches them
#   # label = noctalia (standard)                                     (optional) the name the installer shows
#   # credit = Key art from ...                                       (optional) who the wallpaper belongs to, shown when
#                                                                     it is downloaded
#   # front = WIDGET 3840x2160 LEFT,TOP,WIDTH,HEIGHT X,Y X,Y X,Y...   (optional) the outline of something in the
#                                                                     wallpaper that stands in front of the clock WIDGET
#   # cursor = Hotaru-pointer                                         (optional) the pointer, Classic Pointer without it
#   # motion = popin 92 220                                           (optional) how windows open and close: popin, slide
#                                                                     or fade, from 92 % of their size, in 220 ms
#   # front-lock = WIDGET                                             (optional) the lock screen's clock WIDGET behind the
#                                                                     same outline
#   # fit = screen                                                    (optional) the look's widgets are made for a screen
#                                                                     of 1920x1080: on every screen they get bigger or
#                                                                     smaller with it and keep their places
#   # login = pill                                                    (optional) a slim login box at the bottom of the
#                                                                     lock screen
#   # login = pill 960,599 484x72                                     the same with its middle at this place of a 1920x1080
#                                                                     screen, this big and see-through, for a card the
#                                                                     look draws
#   # windows = corners=12 border=1 outer=0 gaps=12 shadow=on blur=on  the compositors' window style
# The window style goes to every compositor that has a config dir, in a file its defaults include:
#   ~/.config/umbriel/look.toml  ~/.config/niri/look.kdl  ~/.config/hypr/look.lua
# Your own compositor config is read after these files, so what you set there wins. Without a look ("off") the plain
# style is written, the one the compositors had before looks set it. The palettes the presets name
# (custom_palette = "Graphite") are linked into ~/.config/noctalia/palettes from config/noctalia/palettes.

LOOK_PLAIN_WINDOWS="corners=14 border=2 outer=0 gaps=10 shadow=on blur=on"
LOOK_PLAIN_ICONS="Papirus-Dark"
LOOK_PLAIN_FONT="Noto Sans 11"
LOOK_PLAIN_CURSOR="Classic-pointer"
# The folder colors Papirus ships (the names papirus-folders uses); blue is Papirus' own.
LOOK_FOLDER_COLORS="adwaita black blue bluegrey breeze brown carmine cyan darkcyan deeporange green grey indigo magenta
  nordic orange palebrown paleorange pink red teal violet white yaru yellow"
# Looks that were renamed or replaced, old=new: an active old look moves to its successor on the next update.
LOOK_RENAMED=(studio=graphite penguin=graphite orchard-deepsea=graphite orchard=golden-hour comet=golden-hour
  daylight=hanami terminal=hearth material=mocha neon=mocha yoru=mocha
  waterfall=glass synthwave=mocha fuji=hanami alpine=graphite meadow=mocha ridge=hearth sakura=hanami
  pixel=mocha twilight=mocha aurora=glass dunes=golden-hour spirit=mocha)
# The wallpapers of release 1.1's looks that are gone: while one still shows, the successor's takes its place.
declare -A LOOK_OLD_WALLPAPERS=([studio]=wallhaven-1qqwq3.jpg [penguin]=gnome-adwaita-d.jxl [orchard]=wallhaven-qrpygl.jpg
  [orchard-deepsea]=wallhaven-qrpygl-deepsea.jpg [comet]=Comets-of-that-night.jpg [daylight]=wallhaven-5ymyz7.jpg
  [terminal]=wallhaven-lyz3d2.png [material]=wallhaven-gw5ypd.jpg [neon]=wallhaven-k82jl6.png [yoru]=wallhaven-wy6vqx.jpg)

# The icon sets made on this PC (extras/icons), each with the ready-made one a look shows when that fails.
declare -A LOOK_OWN_ICONS=([Hotaru]=Colloid-Dark [Hanami]=Colloid-Light [Mocha]=Colloid-Dark [Hearth]=Colloid-Dark
  [GoldenHour]=Colloid-Dark [Glass]=Colloid-Dark [Graphite]=Colloid-Dark)
# The pointers drawn on this PC (extras/looks/pointer.py).
LOOK_OWN_CURSORS="Hotaru-pointer Hanami-pointer Mocha-pointer Hearth-pointer GoldenHour-pointer Glass-pointer Graphite-pointer"
# Makes those icons; the tests put their own here.
LOOK_ICON_BUILDER=${LOOK_ICON_BUILDER:-${REPO_DIR:-.}/bin/look-icons}

# look_header FILE KEY -> the value of FILE's "# KEY = VALUE" header line.
look_header() {
  [[ -f "$1" ]] || return 0
  sed -n "s/^# $2 = //p" "$1" | head -1
}

# look_label NAME -> the name people see: the look's "# label", else NAME.
look_label() {
  local label
  label=$(look_header "${REPO_DIR:-.}/config/noctalia/presets/$1.toml" label)
  echo "${label:-$1}"
}

# look_mode FILE -> dark or light, from the preset's [theme] mode (dark when it has none).
look_mode() {
  local mode
  mode=$(awk '/^\[/ { t = ($0 == "[theme]") } t && /^mode[[:space:]]*=/ { gsub(/[" ]/, "", $0); sub(/^mode=/, ""); print; exit }' \
    "$1" 2>/dev/null)
  [[ "$mode" == light ]] && echo light || echo dark
}

# look_windows FILE|"" -> "CORNERS BORDER OUTER GAPS SHADOW BLUR" (numbers; shadow and blur 1 or 0). Keys a preset
# leaves out keep the plain style.
look_windows() {
  local kv key val
  local -A w=()
  for kv in $LOOK_PLAIN_WINDOWS ${1:+$(look_header "$1" windows)}; do
    key=${kv%%=*} val=${kv#*=}
    case "$val" in on) val=1 ;; off) val=0 ;; esac
    [[ "$val" =~ ^[0-9]+$ ]] && w[$key]=$val
  done
  echo "${w[corners]} ${w[border]} ${w[outer]} ${w[gaps]} ${w[shadow]} ${w[blur]}"
}

# look_motion FILE|"" -> "STYLE SCALE MS" from the look's "# motion" line; nothing without one, or when it isn't a style
# (popin, slide, fade), a size in percent (10-100) and a time (50-1000 ms).
look_motion() {
  local style scale ms
  read -r style scale ms <<<"$(look_header "${1:-}" motion)"
  [[ "$style" =~ ^(popin|slide|fade)$ && "$scale" =~ ^[1-9][0-9]{1,2}$ && "$ms" =~ ^[1-9][0-9]{1,3}$ ]] || return 0
  if ((scale <= 100 && ms >= 50 && ms <= 1000)); then echo "$style $scale $ms"; fi
}

# look_cursor FILE|"" -> the look's pointer: its "# cursor" when that theme is installed, else the plain one.
look_cursor() {
  local cursor
  cursor=$(look_header "${1:-}" cursor)
  if [[ "$cursor" =~ ^[A-Za-z0-9][A-Za-z0-9._-]*$ ]] && icon_theme_installed "$cursor"; then echo "$cursor"; else echo "$LOOK_PLAIN_CURSOR"; fi
}

# look_own_cursor FILE|"" -> the same, but nothing for a look that has none.
look_own_cursor() {
  local want
  want=$(look_header "${1:-}" cursor)
  if [[ -n "$want" && "$(look_cursor "$1")" == "$want" ]]; then echo "$want"; fi
}

# hypr_cursor OLD_LOOK_LUA PRESET_FILE|"" -> the pointer a running Hyprland should change to, or nothing when it stays:
# the look's own, or, when OLD_LOOK_LUA (the last look's file) had one, yours again: the apps' when the look reaches
# them (apply_look_desktop has just restored it), else the one in ~/.config/uwsm/env.
hypr_cursor() {
  local own yours=""
  own=$(look_own_cursor "$2")
  if [[ -n "$own" ]]; then echo "$own"; return 0; fi
  grep -q '^hl.env("XCURSOR_THEME"' <<<"$1" || return 0
  if look_shared; then yours=$(gsettings get org.gnome.desktop.interface cursor-theme 2>/dev/null | tr -d "'") || yours=""; fi
  [[ -n "$yours" ]] || yours=$(sed -n 's/^export XCURSOR_THEME=//p' "$HOME/.config/uwsm/env" 2>/dev/null | tr -d "\"'" | tail -1) || yours=""
  echo "${yours:-$LOOK_PLAIN_CURSOR}"
}

# build_look_cursor FILE|"": draws the pointer of a look that has one of ours, when it is missing or its generator
# changed in an update (the generator's checksum is kept in the theme).
build_look_cursor() {
  local icons="${XDG_DATA_HOME:-$HOME/.local/share}/icons" script="${REPO_DIR:-.}/extras/looks/pointer.py" name sum
  name=$(look_header "${1:-}" cursor)
  [[ -n "$name" && " $LOOK_OWN_CURSORS " == *" $name "* ]] || return 0
  sum=$(sha256sum "$script" | cut -d' ' -f1)
  [[ "$(cat "$icons/$name/.generator" 2>/dev/null)" == "$sum" ]] && return 0
  mkdir -p "$icons"
  if python3 "$script" "$name" "$icons" 2>/dev/null; then
    echo "$sum" >"$icons/$name/.generator"
  else
    echo "Could not draw the pointer $name (needs python3-cairo), so the pointer stays as it is." >&2
  fi
}

# The window style, pointer and motion in each compositor's terms. Arguments: NAME CORNERS BORDER OUTER GAPS SHADOW BLUR
# CURSOR "STYLE SCALE MS"|"" (Hyprland: CURSOR only when it is the look's own, else empty). Umbriel's gap is both the gap between windows and the one at the screen edge. Windows
# close in two thirds of the time they take to open.
look_umbriel() {
  local tf=(false true)
  cat <<EOF
# Written by Noctalia Starter for the look "$1" (noctalia-preset). Your config.toml wins over it.
[appearance]
border_width = $3
outer_border_width = $4
corner_radius = $2

[appearance.shadow]
enabled = ${tf[$6]}

[appearance.blur]
enabled = ${tf[$7]}
radius = 3

[layout]
gap = $5

[input.cursor]
theme = "$8"
EOF
  local style scale ms
  read -r style scale ms <<<"${9:-}"
  [[ -n "$style" ]] || return 0
  printf '\n[animation.%s]\nstyle = "%s"\nscale = %s\nduration_ms = %s\ncurve = "easeout"\n' \
    windows_in "$style" "$(look_percent "$scale")" "$ms" windows_out "$style" "$(look_percent "$scale")" $((ms * 2 / 3))
}

# look_percent 92 -> 0.92, whatever the decimal sign of your language.
look_percent() { printf '%d.%02d\n' $(($1 / 100)) $(($1 % 100)); }

look_niri() {
  local ring="width $3" shadow=off
  (($3 == 0)) && ring=off
  (($6 == 1)) && shadow=on
  cat <<EOF
// Written by Noctalia Starter for the look "$1" (noctalia-preset). Your config.kdl wins over it.
layout {
    gaps $5
    focus-ring {
        $ring
    }
    shadow {
        $shadow
    }
}

window-rule {
    geometry-corner-radius $2
    clip-to-geometry true
}

cursor {
    xcursor-theme "$8"
}
EOF
  local ms
  read -r _ _ ms <<<"${9:-}"
  [[ -n "$ms" ]] || return 0
  # niri draws its own opening and closing; only the time and the curve are the look's.
  cat <<EOF

animations {
    window-open {
        duration-ms $ms
        curve "ease-out-cubic"
    }
    window-close {
        duration-ms $((ms * 2 / 3))
        curve "ease-out-quad"
    }
}
EOF
}

look_hypr() {
  local tf=(false true)
  cat <<EOF
-- Written by Noctalia Starter for the look "$1" (noctalia-preset). Your hyprland.lua wins over it.
hl.config({
  general = { gaps_in = $(($5 / 2)), gaps_out = $5, border_size = $3 },
  decoration = {
    rounding = $2,
    shadow = { enabled = ${tf[$6]} },
    blur = { enabled = ${tf[$7]} },
  },
})
EOF
  # Hyprland's pointer is yours (~/.config/uwsm/env), so only a look with its own names one. What your hyprland.lua sets
  # with hl.env comes later and wins, also at the start.
  if [[ -n "${8:-}" ]]; then
    cat <<EOF
hl.env("XCURSOR_THEME", "$8")
hl.on("hyprland.start", function() hl.exec_cmd('hyprctl setcursor "\$XCURSOR_THEME" "\${XCURSOR_SIZE:-32}"') end)
EOF
  fi
  local style scale ms leaf
  read -r style scale ms <<<"${9:-}"
  [[ -n "$style" ]] || return 0
  case "$style" in popin) style="popin $scale%" ;; fade) style="popin 100%" ;; esac # windows always fade there too
  for leaf in windowsIn windowsOut; do
    # Hyprland counts in tenths of a second.
    printf 'hl.animation({ leaf = "%s", enabled = true, speed = %s, bezier = "quick", style = "%s" })\n' \
      "$leaf" "$(look_percent "$ms")" "$style"
    ms=$((ms * 2 / 3))
  done
}

# look_schedule FILE -> "HHMM PATH URL" for each "# wallpaper-at = HH:MM PATH URL" line of a look, by time, ~ expanded.
# Lines that aren't a time, a path and a URL are left out.
look_schedule() {
  local t p u rest
  [[ -f "$1" ]] || return 0
  sed -n 's/^# wallpaper-at = //p' "$1" | while read -r t p u rest; do
    [[ "$t" =~ ^([01][0-9]|2[0-3]):[0-5][0-9]$ && -n "$p" && "$u" == https://* && -z "$rest" ]] || continue
    echo "${t/:/} ${p/#\~/$HOME} $u"
  done | sort -n
}

# look_wallpaper_at FILE HHMM -> the wallpaper a look shows at that time: the last of its wallpaper-at lines not after
# it (before the first one, the last of the day before). A look without them has its "# wallpaper".
look_wallpaper_at() {
  local t p u want="" last=""
  while read -r t p u; do
    last=$p
    if ((10#$t <= 10#$2)); then want=$p; fi
  done < <(look_schedule "$1")
  if [[ -n "$last" ]]; then echo "${want:-$last}"; return 0; fi
  p=$(look_header "$1" wallpaper)
  [[ -n "$p" ]] && echo "${p/#\~/$HOME}"
  return 0
}

# look_wallpapers FILE -> every wallpaper of a look: its "# wallpaper" and its wallpaper-at ones.
look_wallpapers() {
  local p
  p=$(look_header "$1" wallpaper)
  [[ -n "$p" ]] && echo "${p/#\~/$HOME}"
  look_schedule "$1" | cut -d' ' -f2
  return 0
}

# look_timer FILE -> the systemd user timer that runs `noctalia-preset tick` at each wallpaper-at time; nothing for a
# look without them. It starts with the graphical session and ticks once then too, so a switch missed while the
# laptop slept or was off happens at login.
look_timer() {
  local times
  times=$(look_schedule "$1" | cut -c1-4 | sed 's/^\(..\)\(..\)$/OnCalendar=*-*-* \1:\2:00/')
  [[ -n "$times" ]] || return 0
  cat <<EOF
# Written by Noctalia Starter for the look "$(basename "$1" .toml)" (noctalia-preset): its wallpaper by the time.
[Unit]
Description=The look's wallpaper for the time of day

[Timer]
$times
OnActiveSec=20
AccuracySec=30s
Persistent=true

[Install]
WantedBy=graphical-session.target
EOF
}

# write_look_files CONFIG_DIR [PRESET_FILE]: the window style of the look (or the plain one) for every compositor
# with a config dir. Umbriel and niri reload on their own; Hyprland needs `hyprctl reload`. A look with
# wallpaper-at lines gets its timer in CONFIG_DIR/systemd/user (look-wallpaper.timer and .service); apply_look_timer
# starts or stops it. A look with parts for each screen gets look-screens.service there, which runs at login.
write_look_files() {
  local name=off own
  local -a win
  [[ -n "${2:-}" ]] && name=$(basename "$2" .toml)
  build_look_cursor "${2:-}" || true
  read -ra win <<<"$(look_windows "${2:-}")"
  win+=("$(look_cursor "${2:-}")" "$(look_motion "${2:-}")")
  if [[ -d "$1/umbriel" ]]; then look_umbriel "$name" "${win[@]}" >"$1/umbriel/look.toml"; fi
  if [[ -d "$1/niri" ]]; then look_niri "$name" "${win[@]}" >"$1/niri/look.kdl"; fi
  own=$(look_own_cursor "${2:-}")
  if [[ -d "$1/hypr" ]]; then look_hypr "$name" "${win[@]:0:6}" "$own" "${win[7]}" >"$1/hypr/look.lua"; fi
  local units="$1/systemd/user" timer
  timer=$(look_timer "${2:-}")
  if [[ -n "$timer" ]]; then
    mkdir -p "$units"
    echo "$timer" >"$units/look-wallpaper.timer"
    printf '%s\n' "# Written by Noctalia Starter (noctalia-preset)." "[Unit]" \
      "Description=The look's wallpaper for the time of day" "" "[Service]" "Type=oneshot" \
      "ExecStart=\"$REPO_DIR/bin/noctalia-preset\" tick" >"$units/look-wallpaper.service"
  elif grep -qs '^# Written by \(Noctalia Starter\|fedora-noctalia-setup\)' "$units/look-wallpaper.timer"; then
    rm -f "$units/look-wallpaper.timer" "$units/look-wallpaper.service"
  fi
  if look_has_screens "${2:-}"; then
    mkdir -p "$units"
    printf '%s\n' "# Written by Noctalia Starter (noctalia-preset)." "[Unit]" \
      "Description=The look's parts for the screens that are on" "After=graphical-session.target" "" "[Service]" \
      "Type=oneshot" "ExecStart=\"$REPO_DIR/bin/noctalia-preset\" screens" "" "[Install]" \
      "WantedBy=graphical-session.target" >"$units/look-screens.service"
  elif grep -qs '^# Written by \(Noctalia Starter\|fedora-noctalia-setup\)' "$units/look-screens.service"; then
    rm -f "$units/look-screens.service"
  fi
  return 0
}

# apply_look_timer CONFIG_DIR: starts the look's wallpaper timer write_look_files wrote, or stops the one of the last
# look when this one has none; look-screens.service likewise. Nothing happens for looks without them.
apply_look_timer() {
  local units="$1/systemd/user" wants="$1/systemd/user/graphical-session.target.wants/look-wallpaper.timer"
  command -v systemctl >/dev/null 2>&1 || return 0
  if [[ -f "$units/look-wallpaper.timer" ]]; then
    systemctl --user daemon-reload >/dev/null 2>&1 || return 0
    systemctl --user enable look-wallpaper.timer >/dev/null 2>&1 || true
    systemctl --user restart look-wallpaper.timer >/dev/null 2>&1 || true
  elif [[ -L "$wants" ]]; then
    systemctl --user stop look-wallpaper.timer >/dev/null 2>&1 || true
    rm -f "$wants"
    systemctl --user daemon-reload >/dev/null 2>&1 || true
  fi
  # Only enabled: it is for the next login, noctalia-preset has just done its work for this one.
  wants="$units/graphical-session.target.wants/look-screens.service"
  if [[ -f "$units/look-screens.service" ]]; then
    systemctl --user daemon-reload >/dev/null 2>&1 || true
    systemctl --user enable look-screens.service >/dev/null 2>&1 || true
  elif [[ -L "$wants" ]]; then
    rm -f "$wants"
    systemctl --user daemon-reload >/dev/null 2>&1 || true
  fi
  return 0
}

# link_palettes CONFIG_DIR: the repo's palettes in Noctalia's palette folder, next to any you saved yourself.
# Links to palettes the repo no longer has are removed.
link_palettes() {
  local dir="$1/noctalia/palettes" f
  mkdir -p "$dir"
  for f in "$REPO_DIR"/config/noctalia/palettes/*.json; do ln -sfn "$f" "$dir/$(basename "$f")"; done
  for f in "$dir"/*.json; do
    if [[ -L "$f" && ! -e "$f" && "$(readlink "$f")" == "$REPO_DIR"/config/noctalia/palettes/* ]]; then rm -f "$f"; fi
  done
  return 0
}

# link_sounds DATA_DIR: the looks' sound themes (config/noctalia/sounds) where Noctalia looks for them. A folder or
# link of yours with the same name stays; links to themes the repo no longer has are removed.
link_sounds() {
  local dir="$1/sounds" d to
  mkdir -p "$dir"
  for d in "$REPO_DIR"/config/noctalia/sounds/*/; do
    d=${d%/} to="$dir/${d##*/}"
    if [[ ! -e "$to" || (-L "$to" && "$(readlink "$to")" == */config/noctalia/sounds/*) ]]; then ln -sfn "$d" "$to"; fi
  done
  for d in "$dir"/*; do
    if [[ -L "$d" && ! -e "$d" && "$(readlink "$d")" == "$REPO_DIR"/config/noctalia/sounds/* ]]; then rm -f "$d"; fi
  done
  return 0
}

# link_art CONFIG_DIR DATA_DIR: the pictures the looks' widgets show (config/noctalia/art) in Noctalia's config folder, and
# the looks' own small fonts where apps find them. A folder of yours with the same name stays; links to art the repo no
# longer has are removed.
link_art() {
  local dir="$1/noctalia/art" fonts="$2/fonts/fedora-noctalia-setup" f to new=0
  mkdir -p "$dir" "$fonts"
  for f in "$REPO_DIR"/config/noctalia/art/*/; do
    f=${f%/} to="$dir/${f##*/}"
    if [[ ! -e "$to" || (-L "$to" && "$(readlink "$to")" == */config/noctalia/art/*) ]]; then ln -sfn "$f" "$to"; fi
  done
  for f in "$REPO_DIR"/config/noctalia/art/*/*.ttf; do
    to="$fonts/${f##*/}"
    if [[ "$(readlink "$to")" != "$f" ]]; then ln -sfn "$f" "$to"; new=1; fi
  done
  for f in "$dir"/* "$fonts"/*; do
    if [[ -L "$f" && ! -e "$f" && "$(readlink "$f")" == */config/noctalia/art/* ]]; then rm -f "$f"; fi
  done
  if ((new)); then fc-cache "$fonts" >/dev/null 2>&1 || true; fi
}

# look_fonts_wait DATA_DIR PRESET_FILE -> 0 when the look uses one of those small fonts and the running Noctalia started
# before it was there: it reads the fonts at its start only.
look_fonts_wait() {
  local f name pid started
  pid=$(pgrep -o -x noctalia 2>/dev/null) || return 1
  started=$(ps -o etimes= -p "$pid" 2>/dev/null) || return 1
  started=$(($(date +%s) - started))
  for f in "$1"/fonts/fedora-noctalia-setup/*.ttf; do
    name=$(basename "$f" .ttf | sed 's/\([a-z]\)\([A-Z0-9]\)/\1 \2/g')
    if grep -qF "\"$name\"" "$2" && (($(stat -c %Y "$f") > started)); then return 0; fi
  done
  return 1
}

# look_icon_theme PRESET_FILE|"" -> the look's icon theme: its "# icons", or with "# folders = COLOR" (other than
# blue, on a Papirus theme) ICONS-COLOR, the theme make_folder_theme makes.
look_icon_theme() {
  local icons folders
  icons=$(look_header "$1" icons)
  icons=${icons:-$LOOK_PLAIN_ICONS}
  folders=$(look_header "$1" folders)
  if [[ -n "$folders" && "$folders" != blue && "$icons" == Papirus* ]]; then icons+="-$folders"; fi
  echo "$icons"
}

# make_folder_theme BASE COLOR [ICONS_DIR] [SYSTEM_ICONS_DIR]: makes ICONS_DIR/BASE-COLOR (ICONS_DIR defaults to
# ~/.local/share/icons), an icon theme that is BASE with COLOR folders. It holds only links to Papirus' own COLOR
# folder icons where BASE links to the blue ones, and inherits everything else from BASE: what papirus-folders does,
# without root and without changing the system theme. Made anew each time, so a Papirus update's new folders come too.
make_folder_theme() {
  local base=$1 color=$2 dir=${3:-${XDG_DATA_HOME:-$HOME/.local/share}/icons} sys=${4:-/usr/share/icons}
  local src="$sys/$1" places real rel tmp name target t
  [[ -f "$src/index.theme" && " ${LOOK_FOLDER_COLORS//$'\n'/ } " == *" $color "* ]] || return 1
  mkdir -p "$dir" || return 1
  tmp=$(mktemp -d "$dir/.$base-$color.XXXXXX") || return 1
  sed -e "s/^Name=.*/Name=$base ($color folders)/" -e "s/^Inherits=.*/Inherits=$base/" "$src/index.theme" >"$tmp/index.theme"
  for places in "$src"/*/places; do
    real=$(cd "$places" && pwd -P) rel=${places#"$src/"}
    mkdir -p "$tmp/$rel"
    local -A link=()
    while IFS=$'\t' read -r name target; do link[$name]=$target; done \
      < <(find "$real/" -maxdepth 1 -type l -printf '%f\t%l\n')
    for name in "${!link[@]}"; do
      t=${link[$name]}
      while [[ -n "${link[$t]:-}" ]]; do t=${link[$t]}; done # inode-directory -> folder -> folder-blue
      [[ "$t" =~ ^(folder|user)-blue(-.+)?\.svg$ ]] || continue
      t="${BASH_REMATCH[1]}-$color${BASH_REMATCH[2]}.svg"
      [[ -e "$real/$t" ]] && ln -s "$real/$t" "$tmp/$rel/$name"
    done
    unset link
  done
  rm -rf "${dir:?}/$base-$color" && mv "$tmp" "$dir/$base-$color"
}

# look_font FILE|"" -> the apps' font of a look, "FAMILY SIZE": its "# font" line, else the plain Noto Sans 11. A line
# that isn't a family and a size is ignored.
look_font() {
  local font
  font=$(look_header "${1:-}" font)
  [[ "$font" =~ ^[A-Za-z0-9][A-Za-z0-9\ ]*\ [0-9]+$ ]] && echo "$font" || echo "$LOOK_PLAIN_FONT"
}

# look_desktop_settings PRESET_FILE|"" -> the gsettings commands for the look's icons, light or dark GTK theme and font.
look_desktop_settings() {
  local icons mode gtk=adw-gtk3-dark scheme=prefer-dark font
  icons=$LOOK_PLAIN_ICONS mode=dark
  if [[ -n "$1" ]]; then
    icons=$(look_icon_theme "$1")
    mode=$(look_mode "$1")
  fi
  font=$(look_font "$1")
  if [[ "$mode" == light ]]; then gtk=adw-gtk3 scheme=prefer-light; fi
  printf 'gsettings set org.gnome.desktop.interface %s %s\n' icon-theme "$icons" gtk-theme "$gtk" color-scheme "$scheme"
  printf "gsettings set org.gnome.desktop.interface %s '%s'\\n" font-name "$font" document-font-name "$font"
}

# icon_theme_installed NAME -> 0 when an icon theme of that name is installed: in ~/.local/share/icons, ~/.icons or the
# icons of XDG_DATA_DIRS.
icon_theme_installed() {
  local d
  local -a dirs=("${XDG_DATA_HOME:-$HOME/.local/share}/icons" "$HOME/.icons")
  IFS=: read -ra d <<<"${XDG_DATA_DIRS:-/usr/local/share:/usr/share}"
  for d in "${dirs[@]}" "${d[@]/%//icons}"; do [[ -f "$d/$1/index.theme" ]] && return 0; done
  return 1
}

# build_look_icons PRESET_FILE|"": makes the icons no package has (Hotaru's, Hanami's, Mocha's) for a look that uses them, when they
# are missing or their generator changed in an update.
build_look_icons() {
  local icons
  icons=$(look_header "${1:-}" icons)
  [[ -n "$icons" && -n "${LOOK_OWN_ICONS[$icons]:-}" ]] || return 0
  if ! icon_theme_installed "$icons"; then echo "Making the $icons icons; this takes about a minute, once..." >&2; fi
  "$LOOK_ICON_BUILDER" "$icons" make >/dev/null
}

# update_look_icons PRESET_FILE|"": the same, and icons for the apps installed since.
update_look_icons() {
  local icons
  icons=$(look_header "${1:-}" icons)
  [[ -n "$icons" && -n "${LOOK_OWN_ICONS[$icons]:-}" ]] || return 0
  "$LOOK_ICON_BUILDER" "$icons" update >/dev/null
}

# look_cursor_change PRESET_FILE|"" STATE_DIR -> the pointer to set for GTK and KDE apps, or nothing when it stays. A look
# with a pointer remembers the one from before in STATE_DIR/look-cursor (two lines: the look's, yours), and the next look
# without one brings yours back. A pointer you picked in the meantime stays.
look_cursor_change() {
  local file="$2/look-cursor" now want ours="" yours=""
  now=$(gsettings get org.gnome.desktop.interface cursor-theme 2>/dev/null | tr -d "'") || now=""
  if [[ -f "$file" ]]; then { read -r ours; read -r yours; } <"$file" || true; fi
  want=$(look_own_cursor "${1:-}")
  if [[ -n "$want" ]]; then
    if [[ "$now" != "$ours" ]]; then yours=$now; fi
    [[ "$yours" == "$want" ]] && yours=""
    mkdir -p "$2"
    printf '%s\n%s\n' "$want" "$yours" >"$file"
    echo "$want"
  elif [[ -n "$ours" ]]; then
    rm -f "$file"
    if [[ "$now" == "$ours" ]]; then echo "${yours:-$LOOK_PLAIN_CURSOR}"; fi
  fi
}

# apply_look_desktop PRESET_FILE|"": icons, GTK theme and font for GTK apps, the icons and font for KDE apps too. A
# look whose icon theme isn't installed (its download failed) shows the plain icons.
apply_look_desktop() {
  local cmds icons other base font cursor want before="" rc=0
  build_look_icons "${1:-}" || true # what is missing then is said below
  cmds=$(look_desktop_settings "${1:-}")
  want=$(look_icon_theme "${1:-}") base=$(look_header "${1:-}" icons)
  icons=$want
  base=${base:-$LOOK_PLAIN_ICONS}
  if [[ -n "${1:-}" && "$icons" != "$base" ]]; then
    # The folder colors: their theme is made first; without it the look keeps its plain icons (blue folders).
    if ! make_folder_theme "$base" "${icons#"$base-"}"; then
      echo "Could not make the ${icons#"$base-"} folder icons; the folders stay blue." >&2
      cmds=${cmds/icon-theme $icons/icon-theme $base}
    fi
  fi
  icons=$(sed -n 's/.* icon-theme //p' <<<"$cmds")
  other=${LOOK_OWN_ICONS[$icons]:-}
  if [[ -n "$other" ]] && ! icon_theme_installed "$icons" && icon_theme_installed "$other"; then
    echo "The $icons icons could not be made, so the look shows Colloid's. Try again with: noctalia-preset $(basename "$1" .toml)" >&2
    cmds=${cmds/icon-theme $icons/icon-theme $other} icons=$other
  fi
  if [[ "$icons" != "$LOOK_PLAIN_ICONS" ]] && ! icon_theme_installed "$icons"; then
    echo "The icon theme $icons isn't installed (the installer gets it); the look shows $LOOK_PLAIN_ICONS." >&2
    cmds=${cmds/icon-theme $icons/icon-theme $LOOK_PLAIN_ICONS}
  fi
  if [[ -f "$STATE_DIR/look-cursor" ]]; then before=$(cat "$STATE_DIR/look-cursor"); fi
  cursor=$(look_cursor_change "${1:-}" "$STATE_DIR")
  # As an argument, not in the text: pointer names may have any sign ("Capitaine Cursors (Gruvbox)").
  # shellcheck disable=SC2016 # expanded by the sh below
  if [[ -n "$cursor" ]]; then cmds+=$'\n''gsettings set org.gnome.desktop.interface cursor-theme "$1"'; fi
  if [[ -n "${DBUS_SESSION_BUS_ADDRESS:-}" ]]; then
    sh -c "$cmds" sh "$cursor" || rc=1
  else
    dbus-run-session -- sh -c "$cmds" sh "$cursor" || rc=1 # from a TTY there is no session bus yet
  fi
  icons=$(sed -n 's/.* icon-theme //p' <<<"$cmds")
  # A set that was turned on by hand (look-icons NAME on) renamed the games' icons to its own; no other set has those.
  for other in "${!LOOK_OWN_ICONS[@]}"; do
    if [[ "$other" != "$icons" && -s "$HOME/.local/share/${other,,}-icons/before.launchers" ]]; then
      "$LOOK_ICON_BUILDER" "$other" launchers-off || true
    fi
  done
  if ((rc == 0)); then
    mkdir -p "$STATE_DIR" && look_mark "${1:-}" >"$STATE_DIR/look-applied"
    # Not all of it could be made: refresh_look tries again while the icons set here instead are still in use.
    cursor=$(look_header "${1:-}" cursor)
    if [[ "$icons" != "$want" || (-n "$cursor" && -z "$(look_own_cursor "$1")") ]]; then echo "again $icons" >>"$STATE_DIR/look-applied"; fi
  fi
  # Not set: remember your pointer for the next time.
  if ((rc)) && [[ -n "$before" ]]; then echo "$before" >"$STATE_DIR/look-cursor"; fi
  if command -v kwriteconfig6 >/dev/null 2>&1; then
    kwriteconfig6 --file kdeglobals --group Icons --key Theme "$icons"
    font=$(look_font "${1:-}")
    kwriteconfig6 --file kdeglobals --group General --key font "${font% *},${font##* }" # KDE writes "Inter,11"
    if [[ -n "$cursor" ]]; then kwriteconfig6 --file kcminputrc --group Mouse --key cursorTheme "$cursor"; fi
  fi
  return $rc
}

# look_outputs -> "NAME WIDTH HEIGHT" (logical pixels) for each screen that is on, asked from the running compositor.
look_outputs() {
  local out
  out=$(umbriel outputs --json 2>/dev/null | jq -r '(if type == "object" then .ok else . end)[] |
    select(.enabled) | "\(.name) \(.logical_size.width) \(.logical_size.height)"' 2>/dev/null) || out=""
  [[ -n "$out" ]] || out=$(niri msg --json outputs 2>/dev/null |
    jq -r '.[] | select(.logical) | "\(.name) \(.logical.width) \(.logical.height)"' 2>/dev/null) || out=""
  [[ -n "$out" ]] || out=$(hyprctl monitors -j 2>/dev/null | jq -r '.[] | select(.disabled != true) |
    (if .transform % 2 == 1 then [.height, .width] else [.width, .height] end) as $s |
    "\(.name) \($s[0] / .scale | round) \($s[1] / .scale | round)"' 2>/dev/null) || out=""
  [[ -n "$out" ]] && echo "$out"
  return 0
}

# look_front_place "PICTURE_W PICTURE_H" "W H" "LEFT TOP WIDTH HEIGHT" [FIT] -> "CX CY WIDTH HEIGHT" on a screen of
# W x H for a box of the wallpaper, which fills the screen and is cropped evenly (fill_mode "crop"). With FIT a box
# wider than the screen shrinks, its bottom edge staying where it is.
look_front_place() {
  awk -v p="$1" -v o="$2" -v b="$3" -v fit="${4:-}" 'BEGIN {
    split(p, P, " "); split(o, O, " "); split(b, B, " ")
    s = O[1] / P[1]; if (O[2] / P[2] > s) s = O[2] / P[2]
    w = B[3] * s; h = B[4] * s
    cx = (B[1] + B[3] / 2 - P[1] / 2) * s + O[1] / 2; cy = (B[2] + B[4] / 2 - P[2] / 2) * s + O[2] / 2
    if (fit && w > O[1] * 0.97) { n = h * O[1] * 0.97 / w; cy += (h - n) / 2; h = n; w = O[1] * 0.97 }
    printf "%.1f %.1f %.1f %.1f\n", cx, cy, w, h }'
}

# look_widget_settings PRESET_FILE TABLE WIDGET -> the settings lines of a widget in the preset (TABLE desktop_widgets or
# lockscreen_widgets).
look_widget_settings() {
  awk -v t="[$2.widget.$3.settings]" '/^\[/ { on = ($0 == t); next } on && /=/' "$1"
}

# look_widget_order PRESET_FILE TABLE SKIP -> the preset's widgets of TABLE except SKIP, as the end of a widget_order list.
look_widget_order() {
  local id
  while read -r id; do
    [[ "$id" == "$3" ]] || printf '"%s", ' "$id"
  done < <(sed -n "s/^\[$2\.widget\.\([A-Za-z0-9_-]*\)\]\$/\1/p" "$1")
}

# look_fit_widgets PRESET_FILE TABLE OUTPUT W H -> with "# fit = screen": the preset's widgets of TABLE for one screen,
# scaled to it (in height on a portrait one). A widget keeps its distance to the side it is near (left or right third) or
# to the middle; one that touches a widget before it, or is less than 20 away, moves with that one, so a card, a clock in two
# parts or a row of cards stays together. One that would run into another on a narrow screen goes below it.
# Their ids start with look_fit_ or look_lock_fit_. "~/" in a picture's path becomes the home folder, which Noctalia doesn't
# do. With "ids" as a sixth argument only the ids.
look_fit_widgets() {
  local prefix=look_fit
  [[ "$2" == lockscreen_widgets ]] && prefix=look_lock_fit
  awk -v t="$2" -v out="$3" -v w="$4" -v h="$5" -v only="${6:-}" -v home="$HOME" -v prefix="$prefix" '
    function place(v, full, size) {
      if (v < full / 3) return v * k
      if (v > full * 2 / 3) return size - (full - v) * k
      return size / 2 + (v - full / 2) * k }
    function flush_widget(  i, x, y, l, r, o, u) {
      if (name == "") return
      if (only) { print name; name = ""; return }
      x = place(g["cx"], 1920, w); y = place(g["cy"], 1080, h)
      l = g["cx"] - g["box_width"] / 2; r = g["cx"] + g["box_width"] / 2
      o = g["cy"] - g["box_height"] / 2; u = g["cy"] + g["box_height"] / 2
      for (i = 1; i <= n; i++)
        if (l < R[i] + 20 && r > L[i] - 20 && o < B[i] + 20 && u > T[i] - 20) {
          x = X[i] + (g["cx"] - (L[i] + R[i]) / 2) * k; y = Y[i] + (g["cy"] - (T[i] + B[i]) / 2) * k; break }
      if (i > n) # near none: below those it would run into, which happens on a portrait screen only
        for (i = 1; i <= n; i++)
          if (x - (r - l) / 2 * k < X[i] + (R[i] - L[i]) / 2 * k && x + (r - l) / 2 * k > X[i] - (R[i] - L[i]) / 2 * k &&
              y - (u - o) / 2 * k < Y[i] + (B[i] - T[i]) / 2 * k && y + (u - o) / 2 * k > Y[i] - (B[i] - T[i]) / 2 * k)
            y = Y[i] + ((B[i] - T[i]) / 2 + 20 + (u - o) / 2) * k
      n++; X[n] = x; Y[n] = y; L[n] = l; R[n] = r; T[n] = o; B[n] = u
      printf "\n[%s.widget.%s]\ntype = %s\noutput = \"%s\"\nplacement_width = %d.0\nplacement_height = %d.0\n", t, name, type, out, w, h
      printf "cx = %.1f\ncy = %.1f\n", x, y
      if (g["box_width"]) printf "box_width = %.1f\n", g["box_width"] * k
      if (g["box_height"]) printf "box_height = %.1f\n", g["box_height"] * k
      printf "%s%s", more, set
      name = "" }
    BEGIN { a = w < h ? w : h; b = w < h ? h : w; k = a / 1080; if (b / 1920 < k) k = b / 1920
      tail = out; gsub(/[^A-Za-z0-9]/, "_", tail) }
    /^\[/ { on = 0
      if (index($0, "[" t ".widget.") != 1) next
      id = substr($0, length(t) + 10); sub(/\]$/, "", id)
      if (sub(/\.settings$/, "", id)) { on = 2; set = "[" t ".widget." name ".settings]\n"; next }
      if (id !~ /^[A-Za-z0-9_-]+$/) next
      flush_widget()
      on = 1; name = prefix "_" id "_" tail; type = set = more = ""; delete g; next }
    !on || !/^[a-z_]+ *=/ { next }
    { key = $1; sub(/=.*/, "", key); val = $0; sub(/^[^=]*= */, "", val) }
    on == 1 && key == "type" { type = val; next }
    on == 1 && key ~ /^(cx|cy|box_width|box_height)$/ { g[key] = val + 0; next }
    on == 1 { if (key !~ /^(output|placement_width|placement_height)$/) more = more key " = " val "\n"; next } # rotation, enabled
    key == "background_radius" { r = val * k; val = sprintf("%d", (r > 32 ? 32 : r) + 0.5) } # whole numbers up to 32 only
    key == "image_path" && substr(val, 1, 3) == "\"~/" { val = "\"" home substr(val, 3) }
    { set = set key " = " val "\n" }
    END { flush_widget() }' "$1"
}

# look_fit_toml PRESET_FILE < look_outputs: the look's desktop widgets for each of these screens. Nothing without screens.
look_fit_toml() {
  local name w h id order="" body=""
  while read -r name w h; do
    look_is_output "$name" "$w" "$h" || continue
    while read -r id; do order+="\"$id\", "; done < <(look_fit_widgets "$1" desktop_widgets "$name" "$w" "$h" ids)
    body+=$(look_fit_widgets "$1" desktop_widgets "$name" "$w" "$h")$'\n'
  done
  [[ -n "$order" ]] || return 0
  printf '[desktop_widgets]\nwidget_order = [%s]\n%s' "${order%, }" "$body"
}

# look_front_pair PRESET_FILE TABLE WIDGET CUTOUT_PNG OUTPUT W H -> two widgets for one screen: the clock (its settings from
# the preset's WIDGET) and over it the cutout, exactly where the wallpaper shows the same thing. Their ids start with
# look_ on the desktop and look_lock_ on the lock screen.
look_front_pair() {
  local size clock points id=${5//[^A-Za-z0-9]/_} prefix=look cx cy bw bh kind type settings
  local -a xy
  [[ "$2" == lockscreen_widgets ]] && prefix=look_lock
  read -r _ size clock points <<<"$(look_header "$1" front)"
  read -ra xy <<<"$(look_front_box "$points")"
  for kind in behind front; do
    if [[ $kind == behind ]]; then
      type=clock settings=$(look_widget_settings "$1" "$2" "$3")
      read -r cx cy bw bh <<<"$(look_front_place "${size/x/ }" "$6 $7" "${clock//,/ }" fit)"
    else
      type=sticker
      printf -v settings 'image_path = "%s"\nbackground = false\nopacity = 1.0' "$4"
      read -r cx cy bw bh <<<"$(look_front_place "${size/x/ }" "$6 $7" "${xy[*]}")"
    fi
    printf '\n[%s.widget.%s_%s_%s]\ntype = "%s"\noutput = "%s"\ncx = %s\ncy = %s\nplacement_width = %s.0\nplacement_height = %s.0\nbox_width = %s\nbox_height = %s\n[%s.widget.%s_%s_%s.settings]\n%s\n' \
      "$2" "$prefix" "$kind" "$id" "$type" "$5" "$cx" "$cy" "$6" "$7" "$bw" "$bh" "$2" "$prefix" "$kind" "$id" "$settings"
  done
}

# look_front_toml PRESET_FILE CUTOUT_PNG < look_outputs: the Noctalia config that puts the look's desktop clock behind the
# cutout on each of these screens. A sticker doesn't grow with the screen, hence one pair per screen. The look's other
# desktop widgets stay. Nothing without screens.
look_front_toml() {
  local widget name w h id order="" body=""
  read -r widget _ <<<"$(look_header "$1" front)"
  while read -r name w h; do
    look_is_output "$name" "$w" "$h" || continue
    id=${name//[^A-Za-z0-9]/_}
    order+="\"look_behind_$id\", \"look_front_$id\", "
    body+=$(look_front_pair "$1" desktop_widgets "$widget" "$2" "$name" "$w" "$h")$'\n'
  done
  [[ -n "$order" ]] || return 0
  order+=$(look_widget_order "$1" desktop_widgets "$widget")
  printf '[desktop_widgets]\nwidget_order = [%s]\n%s' "${order%, }" "$body"
}

# look_lock_toml PRESET_FILE CUTOUT_PNG|"" < look_outputs: the same for the lock screen's clock ("# front-lock") and, with
# "# login = pill", a slim login box at the bottom of each screen or where the look has it. Without a cutout the preset's own clock stays.
look_lock_toml() {
  local widget login fit name w h id order="" body=""
  widget=$(look_header "$1" front-lock) login=$(look_header "$1" login) fit=$(look_header "$1" fit)
  [[ -n "$2" ]] || widget=""
  while read -r name w h; do
    look_is_output "$name" "$w" "$h" || continue
    id=${name//[^A-Za-z0-9]/_}
    if [[ -n "$widget" ]]; then
      order+="\"look_lock_behind_$id\", \"look_lock_front_$id\", "
      body+=$(look_front_pair "$1" lockscreen_widgets "$widget" "$2" "$name" "$w" "$h")$'\n'
    fi
    if [[ -n "$fit" ]]; then
      while read -r id; do order+="\"$id\", "; done < <(look_fit_widgets "$1" lockscreen_widgets "$name" "$w" "$h" ids)
      body+=$(look_fit_widgets "$1" lockscreen_widgets "$name" "$w" "$h")$'\n'
    fi
    if [[ "$login" == pill* ]]; then
      order+="\"lockscreen-login-box@$name\", "
      if [[ "$login" =~ ^pill\ [0-9]+,[0-9]+\ [0-9]+x[0-9]+$ ]]; then
        body+=$(look_login_field "$1" "$name" "$w" "$h")$'\n'
      else
        body+=$(look_login_pill "$name" "$w" "$h")$'\n'
      fi
    fi
  done
  [[ -n "$order" ]] || return 0
  [[ -n "$fit" ]] || order+=$(look_widget_order "$1" lockscreen_widgets "$widget")
  printf '[lockscreen_widgets]\nwidget_order = [%s]\n%s' "${order%, }" "$body"
}

# look_login_pill OUTPUT W H -> Noctalia's login box as one slim rounded field.
look_login_pill() {
  cat <<EOF

[lockscreen_widgets.widget."lockscreen-login-box@$1"]
type = "login_box"
output = "$1"
cx = $(($2 / 2)).0
cy = $(($3 * 91 / 100)).0
placement_width = $2.0
placement_height = $3.0
[lockscreen_widgets.widget."lockscreen-login-box@$1".settings]
layout = "compact"
show_session_buttons = false
show_media = false
show_weather = false
show_unlock_hint = false
show_password_reveal = false
center_password_text = true
background_radius = 28
background_opacity = 0.9
input_radius = 20
input_opacity = 0.0
EOF
}

# look_login_field PRESET_FILE OUTPUT W H -> the see-through login box of "# login = pill CX,CY WxH": as one more widget of the
# look for look_fit_widgets, so it stays on the card it lies on.
look_login_field() {
  local cx cy bw bh id=look_lock_fit_look_login_${2//[^A-Za-z0-9]/_}
  read -r _ cx cy bw bh <<<"$(look_header "$1" login | tr ',x' '  ')"
  {
    cat "$1"
    cat <<EOF

[lockscreen_widgets.widget.look_login]
type = "login_box"
cx = $cx.0
cy = $cy.0
box_width = $bw.0
box_height = $bh.0
[lockscreen_widgets.widget.look_login.settings]
layout = "compact"
show_session_buttons = false
show_media = false
show_weather = false
show_unlock_hint = false
show_password_reveal = false
center_password_text = true
background_opacity = 0.0
input_radius = 14
input_opacity = 0.6
EOF
  } | look_fit_widgets /dev/stdin lockscreen_widgets "$2" "$3" "$4" |
    awk -v id="$id" -v box="\"lockscreen-login-box@$2\"" '
      index($0, "[lockscreen_widgets.widget." id) == 1 { on = 1; sub(id, box); print; next }
      /^\[/ { on = 0 }
      on && NF'
}

# look_is_output NAME W H -> 0 for a screen's name and size in whole pixels.
look_is_output() { [[ "$1" =~ ^[A-Za-z0-9._-]+$ && "$2" =~ ^[0-9]+$ && "$3" =~ ^[0-9]+$ ]]; }

# look_front_box "X,Y X,Y..." -> "LEFT TOP WIDTH HEIGHT" around an outline, with a small margin for its soft edge.
look_front_box() {
  tr ' ' '\n' <<<"$1" | awk -F, 'NR == 1 { l = r = $1; t = b = $2 }
    { if ($1 < l) l = $1; if ($1 > r) r = $1; if ($2 < t) t = $2; if ($2 > b) b = $2 }
    END { print l - 8, t - 8, r - l + 16, b - t + 16 }'
}

# look_front_cutout PRESET_FILE OUT_PNG: cuts the outlined part out of the look's wallpaper, with a soft edge. Fails
# when the wallpaper isn't there or isn't the picture the outline was made for (another size).
look_front_cutout() {
  local wall widget size clock points shifted p
  local -a b
  wall=$(look_header "$1" wallpaper) wall=${wall/#\~/$HOME}
  read -r widget size clock points <<<"$(look_header "$1" front)"
  [[ -f "$wall" && "$(magick identify -format '%wx%h' "$wall" 2>/dev/null)" == "$size" ]] || return 1
  read -ra b <<<"$(look_front_box "$points")"
  for p in $points; do shifted+="$((${p%,*} - b[0])),$((${p#*,} - b[1])) "; done
  mkdir -p "$(dirname "$2")"
  magick "$wall" -crop "${b[2]}x${b[3]}+${b[0]}+${b[1]}" +repage \
    \( -size "${b[2]}x${b[3]}" xc:black -fill white -draw "polygon $shifted" -blur 0x0.8 \) \
    -alpha off -compose CopyOpacity -composite "PNG32:$2" 2>/dev/null
}

# look_has_screens PRESET_FILE|"" -> 0 when a look has parts made for each screen (write_look_front).
look_has_screens() { [[ -n "$(look_header "${1:-}" front)$(look_header "${1:-}" login)$(look_header "${1:-}" fit)" ]]; }

# look_screens STATE_DIR -> the screens that are on and, from STATE_DIR/look-screens, those seen before (a dock's), so their
# parts are there when they come back. Nothing when no compositor answers.
look_screens() {
  local now
  now=$(look_outputs)
  [[ -n "$now" ]] || return 0
  { echo "$now"; cat "$1/look-screens" 2>/dev/null || true; } | awk 'NF == 3 && !seen[$1]++' | sort
}

# write_look_front CONFIG_DIR STATE_DIR [PRESET_FILE]: CONFIG_DIR/noctalia/31-look-front.toml, the parts of a look that are
# made for each screen, and the cutout they show. Both go for a look without such parts, or when they can't be made (the
# look's own clocks show).
write_look_front() {
  local conf="$1/noctalia/31-look-front.toml" png="$2/look-front.png" toml="" screens
  rm -f "$2/look-preset.toml"
  if look_has_screens "${3:-}"; then
    mkdir -p "$2"
    cp -L "$3" "$2/look-preset.toml" # for look_widgets.py, once an update has changed the look
    screens=$(look_screens "$2")
    rm -f "$2/look-front.failed"
    if [[ -n "$(look_header "$3" fit)" ]]; then
      rm -f "$png"
      toml=$(look_fit_toml "$3" <<<"$screens")$'\n\n'$(look_lock_toml "$3" "" <<<"$screens")
    elif [[ -n "$(look_header "$3" front)" ]] && look_front_cutout "$3" "$png"; then
      toml=$(look_front_toml "$3" "$png" <<<"$screens")$'\n\n'$(look_lock_toml "$3" "$png" <<<"$screens")
    else
      rm -f "$png"
      look_wallpaper_stamp "$3" >"$2/look-front.failed" # so it isn't tried at every login
      toml=$(look_lock_toml "$3" "" <<<"$screens")
    fi
  fi
  if [[ "$toml" == *[![:space:]]* ]]; then
    mkdir -p "$(dirname "$conf")" "$2"
    echo "$screens" >"$2/look-screens"
    {
      echo "# Written by Noctalia Starter for the look \"$(basename "$3" .toml)\" (noctalia-preset): the parts that are made for each"
      echo "# screen. A new screen gets them at the next login, or with: noctalia-preset screens"
      echo "# version $(look_front_version "$3")"
      echo "$toml"
    } >"$conf"
  else
    rm -f "$conf" "$png"
  fi
  return 0
}

# look_wallpaper_stamp PRESET_FILE -> size and time of the look's wallpaper, or "none".
look_wallpaper_stamp() {
  local wall
  wall=$(look_header "$1" wallpaper)
  stat -c '%s %Y' "${wall/#\~/$HOME}" 2>/dev/null || echo none
}

# look_front_version PRESET_FILE -> changes with the look, and with the way the parts are made (count LOOK_FRONT_FORMAT up).
LOOK_FRONT_FORMAT=2
look_front_version() { { echo "$LOOK_FRONT_FORMAT"; cat "$1"; } | sha256sum | cut -c1-16; }

# look_front_fits CONFIG_DIR STATE_DIR PRESET_FILE -> 0 when those parts were made for this look as it is now and every
# screen that is on.
look_front_fits() {
  local conf="$1/noctalia/31-look-front.toml" screen
  grep -qsF "for the look \"$(basename "$3" .toml)\"" "$conf" || return 1
  grep -qxF "# version $(look_front_version "$3")" "$conf" || return 1
  # The wallpaper came later than the look: its cutout is still to be made.
  if [[ -n "$(look_header "$3" front)" && ! -f "$2/look-front.png" &&
    "$(look_wallpaper_stamp "$3")" != "$(cat "$2/look-front.failed" 2>/dev/null)" ]]; then return 1; fi
  while read -r screen; do
    [[ -z "$screen" ]] || grep -qxF "$screen" "$2/look-screens" 2>/dev/null || return 1
  done < <(look_outputs)
}

# refresh_look CONFIG_DIR PRESET_FILE: after an update, what the look you already have gained: the icons and pointer of a look
# that brings its own (once for each change of its header lines, so what you picked since stays; again when they could not
# be made), and its parts for each screen. In a running Noctalia those come now, otherwise at the next login.
refresh_look() {
  local now last again
  apply_look_timer "$1"
  if look_shared && [[ -n "$(look_header "$2" cursor)" ]]; then
    now=$(look_mark "$2")
    last=$(cat "$STATE_DIR/look-applied" 2>/dev/null) || last=""
    again=$(sed -n 's/^again //p' <<<"$last")
    if [[ -n "$again" && "$(gsettings get org.gnome.desktop.interface icon-theme 2>/dev/null | tr -d "'")" != "$again" ]]; then
      last=${last%$'\n'again *} # you picked other icons since
    fi
    if [[ "$last" != "$now" ]]; then apply_look_desktop "$2" || return 1; fi
  fi
  pgrep -x noctalia >/dev/null 2>&1 || return 0
  # It has read the updated look at once, before a new palette of it was linked.
  noctalia msg config-reload >/dev/null 2>&1 || true
  if look_has_screens "$2"; then "$REPO_DIR/bin/noctalia-preset" screens || return 1; fi
}

# look_mark PRESET_FILE|"" -> a look's name and the header lines apply_look_desktop sets.
look_mark() {
  basename "${1:-off}" .toml
  if [[ -n "${1:-}" ]]; then grep -E '^# (icons|folders|font|cursor) = ' "$1" || true; fi
}

# look_renamed NAME -> the look that replaced NAME, or nothing.
look_renamed() {
  local pair
  for pair in "${LOOK_RENAMED[@]}"; do [[ "${pair%%=*}" == "$1" ]] && { echo "${pair#*=}"; return 0; }; done
  return 1
}

# Desktop widget ids of the looks before these (fedora-hyprland's, the first ones of this repo and release 1.1's).
LOOK_OLD_WIDGETS="wf_time wf_cal wf_media nt_clock nt_cal nt_sys dk_clock dk_media dk_sys
  daylight_time daylight_date material_time material_weather terminal_time terminal_date terminal_cpu terminal_ram
  neon_time neon_date neon_media orchard_cal orchard_weather orchard_media deepsea_cal deepsea_media
  yoru_time yoru_date yoru_media comet_cal comet_media"
LOOK_OLD_LOCK_WIDGETS="comet_lock_date comet_lock_time"

# look_widget_ids PRESET_DIR... -> the desktop widget ids the presets in these dirs define, and the old looks'.
look_widget_ids() {
  local d f
  # shellcheck disable=SC2086 # one id per word
  printf '%s\n' $LOOK_OLD_WIDGETS
  # The widgets made for each screen (look_front_toml, look_fit_toml), named after the screen.
  saved_widget_ids "${LOOK_SETTINGS:-/dev/null}" | grep -E '^look_(behind|front|fit)_' || true
  # presets-before: the widgets release 1.0 had, of looks that got others since.
  for d in "$@" "$REPO_DIR/config/noctalia/presets-before"; do
    for f in "$d"/*.toml; do
      [[ -f "$f" ]] && sed -n 's/^\[desktop_widgets\.widget\.\([A-Za-z0-9_-]*\)\]$/\1/p' "$f"
    done
  done
  return 0
}

# saved_widget_ids SETTINGS_TOML -> the ids of the desktop widgets saved in Noctalia's settings.toml.
saved_widget_ids() {
  sed -n 's/^[[:space:]]*\[desktop_widgets\.widget\."\{0,1\}\([^]."]*\)"\{0,1\}\]$/\1/p' "$1" 2>/dev/null
}

# lock_widget_ids PRESET_DIR... -> the lock screen widget ids the presets in these dirs define, and the old looks'.
lock_widget_ids() {
  local d f
  # shellcheck disable=SC2086 # one id per word
  printf '%s\n' $LOOK_OLD_LOCK_WIDGETS
  for d in "$@"; do
    for f in "$d"/*.toml; do
      [[ -f "$f" ]] && sed -n 's/^\[lockscreen_widgets\.widget\.\([A-Za-z0-9_-]*\)\]$/\1/p' "$f"
    done
  done
  return 0
}

# saved_lock_widget_ids SETTINGS_TOML -> the ids of the lock screen widgets saved in Noctalia's settings.toml.
saved_lock_widget_ids() {
  sed -n 's/^[[:space:]]*\[lockscreen_widgets\.widget\."\{0,1\}\([^]."]*\)"\{0,1\}\]$/\1/p' "$1" 2>/dev/null
}

# forget_look_lock_widgets SETTINGS_TOML PRESET_DIR...: the lock screen's widgets are saved the same way, all of
# [lockscreen_widgets] with them (whether they show, their order), so a look's clock would never show and the last
# look's would stay. When every widget saved there is a look's or a login box Noctalia placed by itself, the whole
# section goes: the look's widgets show, and the login boxes come back where Noctalia puts them. Returns 0 when it
# removed them.
forget_look_lock_widgets() {
  local settings=$1 id
  shift
  local -A known=()
  [[ -f "$settings" ]] && grep -q '^[[:space:]]*\[lockscreen_widgets' "$settings" || return 1
  while read -r id; do known[$id]=1; done < <(lock_widget_ids "$@")
  while read -r id; do
    [[ -n "${known[$id]:-}" || "$id" == lockscreen-login-box@* || "$id" == look_lock_* ]] || return 1
  done < <(saved_lock_widget_ids "$settings")
  awk '
    /^[[:space:]]*\[/ { h = $0; gsub(/[[:space:]]/, "", h); lock = (h ~ /^\[lockscreen_widgets[].]/) }
    lock { next }
    { print }' "$settings" >"$settings.tmp" && mv "$settings.tmp" "$settings"
}

# forget_look_widgets SETTINGS_TOML PRESET_DIR...: Noctalia saves the desktop widgets to its settings.toml by itself
# whenever the screens change (at start, docking, another resolution), and settings.toml wins over every look, so
# the next look would keep the last one's widgets. When every widget saved there comes from a look, they are
# removed (the grid and everything else stays). Widgets you made yourself in the editor keep all of them as they are.
# Returns 0 when it removed them.
# The lock screen's widgets are forgotten first, in the same way (forget_look_lock_widgets).
forget_look_widgets() {
  local settings=$1 id LOOK_SETTINGS=$1
  shift
  local -A known=()
  [[ -f "$settings" ]] || return 1
  forget_look_lock_widgets "$settings" "$@" || true
  while read -r id; do known[$id]=1; done < <(look_widget_ids "$@")
  [[ -n "$(saved_widget_ids "$settings")" ]] || return 1
  while read -r id; do [[ -n "${known[$id]:-}" ]] || return 1; done < <(saved_widget_ids "$settings")
  awk '
    /^[[:space:]]*\[/ { h = $0; gsub(/[[:space:]]/, "", h); widget = (h ~ /^\[desktop_widgets\.widget\./)
      top = (h == "[desktop_widgets]"); array = 0 }
    widget { next }
    top && /^[[:space:]]*widget_order[[:space:]]*=/ { if ($0 !~ /\]/) array = 1; next }
    array { if ($0 ~ /\]/) array = 0; next }
    { print }' "$settings" >"$settings.tmp" && mv "$settings.tmp" "$settings"
}

# look_widgets_shown CONFIG_DIR PRESET_FILE|"" SETTINGS_TOML -> 0 when the widgets Noctalia saved are the ones this look has
# now (its own, or the parts made for each screen in 31-look-front.toml), or when it saved none.
look_widgets_shown() {
  local front="$1/noctalia/31-look-front.toml" table saved want
  for table in desktop_widgets lockscreen_widgets; do
    if [[ $table == desktop_widgets ]]; then saved=$(saved_widget_ids "$3"); else saved=$(saved_lock_widget_ids "$3"); fi
    saved=$(grep -v '^lockscreen-login-box@' <<<"$saved" | sort)
    [[ -n "$saved" ]] || continue
    want=$(awk -v t="[$table]" '/^\[/ { on = ($0 == t) } on && /^widget_order/' "$front" 2>/dev/null | grep -o '"[^"]*"' | tr -d '"') || want=""
    if [[ -z "$want" && -n "${2:-}" ]]; then want=$(sed -n "s/^\[$table\.widget\.\([A-Za-z0-9_-]*\)\]\$/\1/p" "$2"); fi
    [[ "$saved" == "$(grep -v '^lockscreen-login-box@' <<<"$want" | sort)" ]] || return 1
  done
}

# show_look_widgets CONFIG_DIR PRESET_FILE|"" SETTINGS_TOML PRESET_DIR...: after a switch, forgets the widgets Noctalia
# saved (forget_look_widgets). It saves them by itself while it reads the new look, sometimes a moment later and from
# before the switch, so this looks again for a second and a half. Returns 0 when it removed some.
show_look_widgets() {
  local dir=$1 file=$2 settings=$3 i rc=1
  shift 3
  for ((i = 0; i < 6; i++)); do
    if ((i == 0)) || ! look_widgets_shown "$dir" "$file" "$settings"; then
      if forget_look_widgets "$settings" "$@"; then rc=0; elif ((i > 0)); then break; fi
    fi
    if ((i < 5)); then sleep "${LOOK_SETTLE:-0.3}"; fi
  done
  return $rc
}

# toml_keys FILE -> every key of a TOML file as a dotted path (table.key), for the simple TOML Noctalia writes.
toml_keys() {
  awk '
    /^[[:space:]]*\[/ { t = $0; gsub(/[][" ]/, "", t); next }
    /^[[:space:]]*[A-Za-z0-9_-]+[[:space:]]*=/ { k = $0; sub(/^[[:space:]]*/, "", k); sub(/[[:space:]]*=.*/, "", k)
      print (t == "" ? k : t "." k) }' "$1"
}

# look_overrides PRESET_FILE SETTINGS_TOML -> the parts of the look (like bar.default or desktop_widgets) that
# Noctalia's Settings window has saved its own values for: settings.toml wins over every config file, so they don't
# show. The wallpaper is left out; noctalia-preset sets it through Noctalia itself. So are the lock screen's widgets
# while they are only the look's and the login boxes: Noctalia saves those by itself as soon as the look is loaded.
look_overrides() {
  local skip='^wallpaper\.' id own=0
  local -A known=()
  [[ -f "$2" ]] || return 0
  while read -r id; do known[$id]=1; done < <(sed -n 's/^\[lockscreen_widgets\.widget\.\([A-Za-z0-9_-]*\)\]$/\1/p' "$1")
  while read -r id; do
    [[ -n "${known[$id]:-}" || "$id" == lockscreen-login-box@* || "$id" == look_lock_* ]] || own=1
  done < <(saved_lock_widget_ids "$2")
  ((own)) || skip='^(wallpaper|lockscreen_widgets)\.'
  comm -12 <(toml_keys "$1" | sort -u) <(toml_keys "$2" | sort -u) | { grep -Ev "$skip" || true; } | cut -d. -f1-2 |
    sort -u
}
