# shellcheck shell=bash
# Looks: a Noctalia preset (config/noctalia/presets/NAME.toml) styles the shell; its header lines name what Noctalia
# doesn't style itself:
#   # icons = Papirus-Dark                                            icon theme of GTK and KDE apps
#   # folders = orange                                                (optional) Papirus' folder color, blue without it
#   # font = Inter 11                                                 (optional) GTK and KDE apps' font, Noto Sans 11 without it
#   # wallpaper-at = 06:00 ~/Pictures/Wallpapers/a.jpg https://...    (optional, repeated) the wallpaper from that time
#                                                                     on, downloaded from the URL; a timer switches them
#   # credit = Key art from ...                                       (optional) who the wallpaper belongs to, shown when
#                                                                     it is downloaded
#   # front = WIDGET 3840x2160 LEFT,TOP,WIDTH,HEIGHT X,Y X,Y X,Y...   (optional) the outline of something in the
#                                                                     wallpaper that stands in front of the clock WIDGET
#   # windows = corners=12 border=1 outer=0 gaps=12 shadow=on blur=on  the compositors' window style
# The window style goes to every compositor that has a config dir, in a file its defaults include:
#   ~/.config/umbriel/look.toml  ~/.config/niri/look.kdl  ~/.config/mango/look.conf  ~/.config/hypr/look.lua
# Your own compositor config is read after these files, so what you set there wins. Without a look ("off") the plain
# style is written, the one the compositors had before looks set it. The palettes the presets name
# (custom_palette = "Studio") are linked into ~/.config/noctalia/palettes from config/noctalia/palettes.

LOOK_PLAIN_WINDOWS="corners=14 border=2 outer=0 gaps=10 shadow=on blur=on"
LOOK_PLAIN_ICONS="Papirus-Dark"
LOOK_PLAIN_FONT="Noto Sans 11"
# The folder colors Papirus ships (the names papirus-folders uses); blue is Papirus' own.
LOOK_FOLDER_COLORS="adwaita black blue bluegrey breeze brown carmine cyan darkcyan deeporange green grey indigo magenta
  nordic orange palebrown paleorange pink red teal violet white yaru yellow"
# Looks that were renamed or replaced, old=new: an active old look moves to its successor on the next update.
LOOK_RENAMED=(waterfall=glass synthwave=neon fuji=daylight alpine=studio meadow=material ridge=terminal sakura=hanami
  pixel=material twilight=yoru aurora=glass dunes=orchard spirit=yoru)

# look_header FILE KEY -> the value of FILE's "# KEY = VALUE" header line.
look_header() { sed -n "s/^# $2 = //p" "$1" 2>/dev/null | head -1; }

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

# The window style in each compositor's terms. Arguments: NAME CORNERS BORDER OUTER GAPS SHADOW BLUR.
# Umbriel's gap is both the gap between windows and the one at the screen edge.
look_umbriel() {
  local tf=(false true)
  cat <<EOF
# Written by fedora-noctalia-setup for the look "$1" (noctalia-preset). Your config.toml wins over it.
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
EOF
}

look_niri() {
  local ring="width $3" shadow=off
  (($3 == 0)) && ring=off
  (($6 == 1)) && shadow=on
  cat <<EOF
// Written by fedora-noctalia-setup for the look "$1" (noctalia-preset). Your config.kdl wins over it.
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
EOF
}

look_mango() {
  cat <<EOF
# Written by fedora-noctalia-setup for the look "$1" (noctalia-preset). Your config.conf wins over it.
border_px=$3
border_radius=$2
gap_inner_horizontal=$(($5 / 2))
gap_inner_vertical=$(($5 / 2))
gap_outer_horizontal=$5
gap_outer_vertical=$5
shadows=$6
blur=$7
EOF
}

look_hypr() {
  local tf=(false true)
  cat <<EOF
-- Written by fedora-noctalia-setup for the look "$1" (noctalia-preset). Your hyprland.lua wins over it.
hl.config({
  general = { gaps_in = $(($5 / 2)), gaps_out = $5, border_size = $3 },
  decoration = {
    rounding = $2,
    shadow = { enabled = ${tf[$6]} },
    blur = { enabled = ${tf[$7]} },
  },
})
EOF
}

# look_schedule FILE -> "HHMM PATH URL" for each "# wallpaper-at = HH:MM PATH URL" line of a look, by time, ~ expanded.
# Lines that aren't a time, a path and a URL are left out.
look_schedule() {
  local t p u rest
  sed -n 's/^# wallpaper-at = //p' "$1" 2>/dev/null | while read -r t p u rest; do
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
# Written by fedora-noctalia-setup for the look "$(basename "$1" .toml)" (noctalia-preset): its wallpaper by the time.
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
# with a config dir. Umbriel, niri and MangoWC reload on their own; Hyprland needs `hyprctl reload`. A look with
# wallpaper-at lines gets its timer in CONFIG_DIR/systemd/user (look-wallpaper.timer and .service); apply_look_timer
# starts or stops it.
write_look_files() {
  local name=off
  local -a w
  [[ -n "${2:-}" ]] && name=$(basename "$2" .toml)
  read -ra w <<<"$(look_windows "${2:-}")"
  if [[ -d "$1/umbriel" ]]; then look_umbriel "$name" "${w[@]}" >"$1/umbriel/look.toml"; fi
  if [[ -d "$1/niri" ]]; then look_niri "$name" "${w[@]}" >"$1/niri/look.kdl"; fi
  if [[ -d "$1/mango" ]]; then look_mango "$name" "${w[@]}" >"$1/mango/look.conf"; fi
  if [[ -d "$1/hypr" ]]; then look_hypr "$name" "${w[@]}" >"$1/hypr/look.lua"; fi
  local units="$1/systemd/user" timer
  timer=$(look_timer "${2:-}")
  if [[ -n "$timer" ]]; then
    mkdir -p "$units"
    echo "$timer" >"$units/look-wallpaper.timer"
    printf '%s\n' "# Written by fedora-noctalia-setup (noctalia-preset)." "[Unit]" \
      "Description=The look's wallpaper for the time of day" "" "[Service]" "Type=oneshot" \
      "ExecStart=\"$REPO_DIR/bin/noctalia-preset\" tick" >"$units/look-wallpaper.service"
  elif grep -qs '^# Written by fedora-noctalia-setup' "$units/look-wallpaper.timer"; then
    rm -f "$units/look-wallpaper.timer" "$units/look-wallpaper.service"
  fi
  return 0
}

# apply_look_timer CONFIG_DIR: starts the look's wallpaper timer write_look_files wrote, or stops the one of the last
# look when this one has none. Nothing happens for looks without one.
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

# apply_look_desktop PRESET_FILE|"": icons, GTK theme and font for GTK apps, the icons and font for KDE apps too. A
# look whose icon theme isn't installed (its download failed) shows the plain icons.
apply_look_desktop() {
  local cmds icons base font
  cmds=$(look_desktop_settings "${1:-}")
  icons=$(look_icon_theme "${1:-}") base=$(look_header "${1:-}" icons)
  if [[ -n "${1:-}" && "$icons" != "${base:-$LOOK_PLAIN_ICONS}" ]]; then
    # The folder colors: their theme is made first; without it the look keeps its plain icons (blue folders).
    if ! make_folder_theme "$base" "${icons#"$base-"}"; then
      echo "Could not make the ${icons#"$base-"} folder icons; the folders stay blue." >&2
      cmds=${cmds/icon-theme $icons/icon-theme $base}
    fi
  fi
  icons=$(sed -n 's/.* icon-theme //p' <<<"$cmds")
  if [[ "$icons" == Hotaru ]] && ! icon_theme_installed Hotaru && icon_theme_installed Colloid-Dark; then
    echo "The Hotaru icons aren't built yet, the look shows Colloid's. Build them with: $REPO_DIR/bin/hotaru-icons on" >&2
    cmds=${cmds/icon-theme Hotaru/icon-theme Colloid-Dark} icons=Colloid-Dark
  fi
  if [[ "$icons" != "$LOOK_PLAIN_ICONS" ]] && ! icon_theme_installed "$icons"; then
    echo "The icon theme $icons isn't installed (the installer gets it); the look shows $LOOK_PLAIN_ICONS." >&2
    cmds=${cmds/icon-theme $icons/icon-theme $LOOK_PLAIN_ICONS}
  fi
  if [[ -n "${DBUS_SESSION_BUS_ADDRESS:-}" ]]; then
    sh -c "$cmds"
  else
    dbus-run-session -- sh -c "$cmds" # from a TTY there is no session bus yet
  fi
  icons=$(sed -n 's/.* icon-theme //p' <<<"$cmds")
  if command -v kwriteconfig6 >/dev/null 2>&1; then
    kwriteconfig6 --file kdeglobals --group Icons --key Theme "$icons"
    font=$(look_font "${1:-}")
    kwriteconfig6 --file kdeglobals --group General --key font "${font% *},${font##* }" # KDE writes "Inter,11"
  fi
  return 0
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
  [[ -n "$out" ]] || out=$(wlr-randr --json 2>/dev/null | jq -r '.[] | select(.enabled) |
    (.modes[] | select(.current)) as $m |
    (if (.transform | test("90|270")) then [$m.height, $m.width] else [$m.width, $m.height] end) as $s |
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

# look_front_toml PRESET_FILE CUTOUT_PNG < look_outputs: the Noctalia config that puts the look's clock behind the
# cutout on each of these screens: the clock (its settings from the preset) and over it the cutout, exactly where the
# wallpaper shows the same thing. A sticker doesn't grow with the screen, hence one pair per screen. The look's other
# desktop widgets stay. Nothing without screens.
look_front_toml() {
  local widget size clock points name w h id cx cy bw bh kind settings order="" body="" out
  local -a xy
  read -r widget size clock points <<<"$(look_header "$1" front)"
  read -ra xy <<<"$(look_front_box "$points")"
  settings=$(awk -v t="[desktop_widgets.widget.$widget.settings]" '/^\[/ { on = ($0 == t); next } on && /=/' "$1")
  while read -r name w h; do
    [[ "$name" =~ ^[A-Za-z0-9._-]+$ && "$w" =~ ^[0-9]+$ && "$h" =~ ^[0-9]+$ ]] || continue
    id=${name//[^A-Za-z0-9]/_}
    for kind in behind front; do
      if [[ $kind == behind ]]; then
        read -r cx cy bw bh <<<"$(look_front_place "${size/x/ }" "$w $h" "${clock//,/ }" fit)"
      else
        read -r cx cy bw bh <<<"$(look_front_place "${size/x/ }" "$w $h" "${xy[*]}")"
      fi
      order+="\"look_${kind}_$id\", "
      printf -v out '\n[desktop_widgets.widget.look_%s_%s]\ntype = "%s"\noutput = "%s"\ncx = %s\ncy = %s\nplacement_width = %s.0\nplacement_height = %s.0\nbox_width = %s\nbox_height = %s\n[desktop_widgets.widget.look_%s_%s.settings]\n%s\n' \
        "$kind" "$id" "$([[ $kind == behind ]] && echo clock || echo sticker)" "$name" "$cx" "$cy" "$w" "$h" "$bw" "$bh" \
        "$kind" "$id" "$([[ $kind == behind ]] && echo "$settings" || printf 'image_path = "%s"\nbackground = false\nopacity = 1.0' "$2")"
      body+=$out
    done
  done
  [[ -n "$order" ]] || return 0
  while read -r id; do
    [[ "$id" == "$widget" ]] || order+="\"$id\", "
  done < <(sed -n 's/^\[desktop_widgets\.widget\.\([A-Za-z0-9_-]*\)\]$/\1/p' "$1")
  echo "# Written by fedora-noctalia-setup for the look \"$(basename "$1" .toml)\" (noctalia-preset): its clock behind a part"
  echo "# of the wallpaper. Made for the screens that were on; after adding one, run noctalia-preset again."
  printf '[desktop_widgets]\nwidget_order = [%s]\n%s' "${order%, }" "$body"
}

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

# write_look_front CONFIG_DIR STATE_DIR [PRESET_FILE]: CONFIG_DIR/noctalia/31-look-front.toml and the cutout it shows,
# for a look with a "# front" line; both go for any other look, or when they can't be made (the look's own clock shows).
write_look_front() {
  local conf="$1/noctalia/31-look-front.toml" png="$2/look-front.png" toml=""
  if [[ -n "${3:-}" && -n "$(look_header "$3" front)" ]] && look_front_cutout "$3" "$png"; then
    toml=$(look_outputs | look_front_toml "$3" "$png")
  fi
  if [[ -n "$toml" ]]; then
    mkdir -p "$(dirname "$conf")"
    echo "$toml" >"$conf"
  else
    rm -f "$conf" "$png"
  fi
  return 0
}

# look_renamed NAME -> the look that replaced NAME, or nothing.
look_renamed() {
  local pair
  for pair in "${LOOK_RENAMED[@]}"; do [[ "${pair%%=*}" == "$1" ]] && { echo "${pair#*=}"; return 0; }; done
  return 1
}

# Desktop widget ids of the looks before these (fedora-hyprland's and the first ones of this repo).
LOOK_OLD_WIDGETS="wf_time wf_cal wf_media nt_clock nt_cal nt_sys dk_clock dk_media dk_sys"

# look_widget_ids PRESET_DIR... -> the desktop widget ids the presets in these dirs define, and the old looks'.
look_widget_ids() {
  local d f
  # shellcheck disable=SC2086 # one id per word
  printf '%s\n' $LOOK_OLD_WIDGETS
  # The clock and cutout of each screen (look_front_toml), named after the screen.
  saved_widget_ids "${LOOK_SETTINGS:-/dev/null}" | grep -E '^look_(behind|front)_' || true
  for d in "$@"; do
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

# lock_widget_ids PRESET_DIR... -> the lock screen widget ids the presets in these dirs define.
lock_widget_ids() {
  local d f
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
    [[ -n "${known[$id]:-}" || "$id" == lockscreen-login-box@* ]] || return 1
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
    [[ -n "${known[$id]:-}" || "$id" == lockscreen-login-box@* ]] || own=1
  done < <(saved_lock_widget_ids "$2")
  ((own)) || skip='^(wallpaper|lockscreen_widgets)\.'
  comm -12 <(toml_keys "$1" | sort -u) <(toml_keys "$2" | sort -u) | { grep -Ev "$skip" || true; } | cut -d. -f1-2 |
    sort -u
}
