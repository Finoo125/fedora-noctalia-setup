# shellcheck shell=bash
# Looks: a Noctalia preset (config/noctalia/presets/NAME.toml) styles the shell; its header lines name what Noctalia
# doesn't style itself:
#   # icons = Papirus-Dark                                            icon theme of GTK and KDE apps
#   # windows = corners=12 border=1 outer=0 gaps=12 shadow=on blur=on  the compositors' window style
# The window style goes to every compositor that has a config dir, in a file its defaults include:
#   ~/.config/umbriel/look.toml  ~/.config/niri/look.kdl  ~/.config/mango/look.conf  ~/.config/hypr/look.lua
# Your own compositor config is read after these files, so what you set there wins. Without a look ("off") the plain
# style is written, the one the compositors had before looks set it. The palettes the presets name
# (custom_palette = "Studio") are linked into ~/.config/noctalia/palettes from config/noctalia/palettes.

LOOK_PLAIN_WINDOWS="corners=14 border=2 outer=0 gaps=10 shadow=on blur=on"
LOOK_PLAIN_ICONS="Papirus-Dark"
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

# write_look_files CONFIG_DIR [PRESET_FILE]: the window style of the look (or the plain one) for every compositor
# with a config dir. Umbriel, niri and MangoWC reload on their own; Hyprland needs `hyprctl reload`.
write_look_files() {
  local name=off
  local -a w
  [[ -n "${2:-}" ]] && name=$(basename "$2" .toml)
  read -ra w <<<"$(look_windows "${2:-}")"
  if [[ -d "$1/umbriel" ]]; then look_umbriel "$name" "${w[@]}" >"$1/umbriel/look.toml"; fi
  if [[ -d "$1/niri" ]]; then look_niri "$name" "${w[@]}" >"$1/niri/look.kdl"; fi
  if [[ -d "$1/mango" ]]; then look_mango "$name" "${w[@]}" >"$1/mango/look.conf"; fi
  if [[ -d "$1/hypr" ]]; then look_hypr "$name" "${w[@]}" >"$1/hypr/look.lua"; fi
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

# look_desktop_settings PRESET_FILE|"" -> the gsettings commands for the look's icons and light or dark GTK theme.
look_desktop_settings() {
  local icons mode gtk=adw-gtk3-dark scheme=prefer-dark
  icons=$LOOK_PLAIN_ICONS mode=dark
  if [[ -n "$1" ]]; then
    icons=$(look_header "$1" icons)
    icons=${icons:-$LOOK_PLAIN_ICONS}
    mode=$(look_mode "$1")
  fi
  if [[ "$mode" == light ]]; then gtk=adw-gtk3 scheme=prefer-light; fi
  printf 'gsettings set org.gnome.desktop.interface %s %s\n' icon-theme "$icons" gtk-theme "$gtk" color-scheme "$scheme"
}

# apply_look_desktop PRESET_FILE|"": icons and GTK theme for GTK apps, the icons for KDE apps too.
apply_look_desktop() {
  local cmds icons
  cmds=$(look_desktop_settings "${1:-}")
  if [[ -n "${DBUS_SESSION_BUS_ADDRESS:-}" ]]; then
    sh -c "$cmds"
  else
    dbus-run-session -- sh -c "$cmds" # from a TTY there is no session bus yet
  fi
  icons=$(sed -n 's/.* icon-theme //p' <<<"$cmds")
  if command -v kwriteconfig6 >/dev/null 2>&1; then kwriteconfig6 --file kdeglobals --group Icons --key Theme "$icons"; fi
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

# forget_look_widgets SETTINGS_TOML PRESET_DIR...: Noctalia saves the desktop widgets to its settings.toml by itself
# whenever the screens change (at start, docking, another resolution), and settings.toml wins over every look, so
# the next look would keep the last one's widgets. When every widget saved there comes from a look, they are
# removed (the grid and everything else stays). Widgets you made yourself in the editor keep all of them as they are.
# Returns 0 when it removed them.
forget_look_widgets() {
  local settings=$1 id
  shift
  local -A known=()
  [[ -f "$settings" ]] || return 1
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
# show. The wallpaper is left out; noctalia-preset sets it through Noctalia itself.
look_overrides() {
  [[ -f "$2" ]] || return 0
  comm -12 <(toml_keys "$1" | sort -u) <(toml_keys "$2" | sort -u) | { grep -v '^wallpaper\.' || true; } | cut -d. -f1-2 |
    sort -u
}
