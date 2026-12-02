#!/usr/bin/env bash
set -uo pipefail
cd "$(dirname "$0")/.." || exit 1
source tests/lib.sh
source lib/common.sh
source lib/looks.sh

tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
presets=(config/noctalia/presets/*.toml)
assert_eq "13" "${#presets[@]}" "thirteen looks ship as presets"
assert_true "the default look's wallpaper is downloaded by the installer" grep -qx 'https://w.wallhaven.cc/full/rq/wallhaven-rq6j57.png' config/wallpapers.txt
assert_eq "1" "$(grep -c 'w.wallhaven.cc' config/wallpapers.txt)" "the other looks' wallpapers are fetched on demand, not at install"
for f in "${presets[@]}"; do
  name=$(basename "$f" .toml)
  assert_true "$name is valid TOML" python3 -I -c 'import sys, tomllib; tomllib.load(open(sys.argv[1], "rb"))' "$f"
  assert_true "$name says what it is" grep -q "^# Preset \"$name\": " "$f"
  assert_true "$name names its wallpaper" grep -q '^# wallpaper = ~/Pictures/Wallpapers/' "$f"
  assert_true "$name says where the wallpaper comes from" grep -qE '^# source = (https://|fedora-(day|night)$)' "$f"
  if grep -q '^# tone = ' "$f"; then
    assert_true "$name's duotone is two colors, dark first" grep -qE '^# tone = #[0-9a-f]{6} #[0-9a-f]{6}$' "$f"
  fi
  assert_true "$name names its icons" grep -qE '^# icons = (Papirus|Papirus-Dark|Papirus-Light|Adwaita)$' "$f"
  assert_true "$name sets every part of the window style" \
    grep -qE '^# windows = corners=[0-9]+ border=[0-9]+ outer=[0-9]+ gaps=[0-9]+ shadow=(on|off) blur=(on|off)$' "$f"
  assert_true "$name sets a font" grep -qE '^font_family *= *"[^"]+"' "$f"
  assert_true "$name lists its eight colors" grep -qE '^# colors = (#[0-9a-f]{6} ){7}#[0-9a-f]{6}$' "$f"
  assert_eq "80 44" "$(head -1 "config/noctalia/previews/$name.txt" 2>/dev/null)" "$name has an installer preview"
  assert_eq "480" "$(sed -n '2,$p' "config/noctalia/previews/$name.txt" | awk '{print length}' | sort -u | paste -sd,)" "of 44 rows of 80 pixels"
  assert_false "$name keeps the template list of the base config" grep -q 'builtin_ids' "$f"
  assert_false "$name's widgets follow the screen that is on, not one connector" grep -q '^output = ' "$f"
  palette=$(sed -n 's/^custom_palette *= *"\(.*\)"/\1/p' "$f")
  if [[ -n "$palette" ]]; then
    assert_true "$name's palette $palette ships" test -f "config/noctalia/palettes/$palette.json"
  fi
  # Noctalia checks keys, value ranges and widget types; only where it is installed (not in CI).
  if have noctalia; then
    assert_eq "" "$(noctalia config validate "$f" 2>&1 | grep -E 'WARN|ERROR')" "Noctalia accepts $name without warnings"
  fi
done

# Palette format 2 (Noctalia 5.6, Fedora 45) spells every role in snake_case. Noctalia ignores camelCase keys in a
# "version": 2 file, and the templates then render those roles as #000000.
roles="primary on_primary secondary on_secondary tertiary on_tertiary error on_error surface on_surface surface_container
  on_surface_variant outline_variant shadow hover on_hover"
for p in config/noctalia/palettes/*.json; do
  name=$(basename "$p" .json)
  assert_true "palette $name is used by a look" grep -q "^custom_palette *= *\"$name\"" config/noctalia/presets/*.toml
  # shellcheck disable=SC2086 # one argument per role
  assert_true "palette $name is format 2 with every role and terminal colors in each mode" python3 -I -c '
import json, sys
d = json.load(open(sys.argv[1])); roles = sys.argv[2:]
assert d["version"] == 2 and "dark" in d
for m in ("dark", "light"):
    if m in d:
        assert all(d[m][r].startswith("#") for r in roles), m
        assert all(k in d[m]["terminal"] for k in ("cursor_text", "selection_fg", "selection_bg")), m
        assert len(d[m]["terminal"]["normal"]) == 8 and len(d[m]["terminal"]["bright"]) == 8, m' "$p" $roles
  if have noctalia; then
    assert_true "Noctalia reads palette $name" sh -c "noctalia theme --theme-json '$p' --dark >/dev/null 2>&1"
  fi
done
for f in config/noctalia/presets/*.toml; do
  if [[ "$(look_mode "$f")" == light ]]; then
    palette=$(sed -n 's/^custom_palette *= *"\(.*\)"/\1/p' "$f")
    assert_true "light look $(basename "$f" .toml) has a light palette" grep -q '"light"' "config/noctalia/palettes/$palette.json"
  fi
done

# The window style in each compositor's terms.
assert_eq "0 1 0 6 0 0" "$(look_windows config/noctalia/presets/terminal.toml)" "terminal: square, thin border, small gaps, no shadow or blur"
assert_eq "14 2 0 10 1 1" "$(look_windows "")" "no look: the plain style"
printf '# windows = corners=4\n' >"$tmp/partial.toml"
assert_eq "4 2 0 10 1 1" "$(look_windows "$tmp/partial.toml")" "keys a look leaves out stay plain"
mkdir -p "$tmp/cfg/umbriel" "$tmp/cfg/niri" "$tmp/cfg/mango" "$tmp/cfg/hypr"
write_look_files "$tmp/cfg" config/noctalia/presets/mocha.toml
assert_true "Umbriel gets the corners"      grep -qx 'corner_radius = 12' "$tmp/cfg/umbriel/look.toml"
assert_true "Umbriel gets the gap"          grep -qx 'gap = 12' "$tmp/cfg/umbriel/look.toml"
assert_true "Umbriel's shadow goes off"     grep -qx 'enabled = false' "$tmp/cfg/umbriel/look.toml"
assert_true "niri gets the corners"         grep -q 'geometry-corner-radius 12' "$tmp/cfg/niri/look.kdl"
assert_true "MangoWC splits the gap"        grep -qx 'gap_inner_horizontal=6' "$tmp/cfg/mango/look.conf"
assert_true "Hyprland gets the border"      grep -q 'border_size = 2' "$tmp/cfg/hypr/look.lua"
write_look_files "$tmp/cfg" config/noctalia/presets/orchard.toml
assert_true "a look without border turns niri's focus ring off" grep -qx '        off' "$tmp/cfg/niri/look.kdl"
rm -rf "$tmp/cfg/niri"; write_look_files "$tmp/cfg"
assert_false "a compositor without a config dir gets no file" test -e "$tmp/cfg/niri/look.kdl"
assert_true "no look writes the plain style" grep -qx 'corner_radius = 14' "$tmp/cfg/umbriel/look.toml"
assert_true "Umbriel's defaults include the look" grep -qF '"~/.config/umbriel/look.toml"' config/umbriel/defaults.toml
assert_false "and set none of it themselves" grep -qE '^(border_width|corner_radius|gap) *=' config/umbriel/defaults.toml
assert_true "niri's defaults include the look" grep -qF 'include optional=true "~/.config/niri/look.kdl"' config/niri/defaults.kdl
assert_true "MangoWC's defaults include the look" grep -qx 'source_optional=~/.config/mango/look.conf' config/mango/defaults.conf
assert_true "Hyprland's defaults load the look" grep -qF '/.config/hypr/look.lua"' config/hypr/look.lua

assert_eq "gsettings set org.gnome.desktop.interface icon-theme Papirus-Light
gsettings set org.gnome.desktop.interface gtk-theme adw-gtk3
gsettings set org.gnome.desktop.interface color-scheme prefer-light" "$(look_desktop_settings config/noctalia/presets/hanami.toml)" "a light look gets light icons and GTK theme"
assert_true "no look: dark Papirus" grep -q 'icon-theme Papirus-Dark' <<<"$(look_desktop_settings "")"
assert_eq "glass" "$(look_renamed waterfall)" "waterfall became glass"
assert_false "a current look isn't renamed" look_renamed glass
for pair in "${LOOK_RENAMED[@]}"; do
  assert_true "${pair%%=*} moves to an existing look" test -f "config/noctalia/presets/${pair#*=}.toml"
done

printf '[bar.default]\nposition = "left"\n[desktop_widgets]\nwidget_order = ["mine"]\n[wallpaper.default]\npath = "x"\n' >"$tmp/settings.toml"
assert_eq "bar.default
desktop_widgets.widget_order" "$(look_overrides config/noctalia/presets/glass.toml "$tmp/settings.toml")" "Settings changes that hide parts of a look are found"
assert_eq "" "$(look_overrides config/noctalia/presets/glass.toml "$tmp/missing.toml")" "no Settings changes, nothing to say"

# Desktop widgets Noctalia saved by itself are dropped when they all come from looks; your own stay.
cat >"$tmp/saved.toml" <<'TOML'
config_version = 20

[desktop_widgets]
schema_version = 2
widget_order = [
    "wf_time",
    "terminal_cpu"
]

    [desktop_widgets.grid]
    cell_size = 16

    [desktop_widgets.widget.wf_time]
    cx = 960.0
    type = "clock"

        [desktop_widgets.widget.wf_time.settings]
        format = "{:%H:%M}"

    [desktop_widgets.widget.terminal_cpu]
    type = "sysmon"

[lockscreen_widgets]
widget_order = [ "lockscreen-login-box@eDP-1" ]

[shell]
avatar_path = "x"
TOML
assert_eq "wf_time terminal_cpu" "$(saved_widget_ids "$tmp/saved.toml" | paste -sd' ')" "the saved widgets are found"
assert_true "widgets that all come from looks are removed" forget_look_widgets "$tmp/saved.toml" config/noctalia/presets
assert_eq "" "$(saved_widget_ids "$tmp/saved.toml")" "no saved widget is left"
assert_false "nor their order" grep -q '"wf_time"' "$tmp/saved.toml"
assert_true "the result is valid TOML" python3 -I -c 'import sys, tomllib; tomllib.load(open(sys.argv[1], "rb"))' "$tmp/saved.toml"
assert_true "the grid stays" grep -q 'cell_size = 16' "$tmp/saved.toml"
assert_true "the lock screen's widgets stay" grep -q 'lockscreen-login-box@eDP-1' "$tmp/saved.toml"
assert_true "other settings stay" grep -q 'avatar_path = "x"' "$tmp/saved.toml"
printf '[desktop_widgets]\nwidget_order = ["glass_time", "desktop-widget-7"]\n[desktop_widgets.widget.glass_time]\ntype = "clock"\n[desktop_widgets.widget.desktop-widget-7]\ntype = "clock"\n' >"$tmp/own.toml"
cp "$tmp/own.toml" "$tmp/own.before"
assert_false "with a widget of your own, nothing is removed" forget_look_widgets "$tmp/own.toml" config/noctalia/presets
assert_eq "$(cat "$tmp/own.before")" "$(cat "$tmp/own.toml")" "the file stays as it was"
assert_false "no saved widgets, nothing to do" forget_look_widgets "$tmp/missing.toml" config/noctalia/presets

# noctalia-preset against a fake noctalia that remembers the wallpaper, a fake curl and a fake gsettings.
mkdir -p "$tmp/bin" "$tmp/home/.config/noctalia-presets" "$tmp/home/.config/umbriel"
cat >"$tmp/bin/noctalia" <<'FAKE'
#!/usr/bin/env bash
state="$HOME/wallpaper"
case "$2" in
  wallpaper-get) cat "$state" ;;
  wallpaper-set) echo "$3" >"$state" ;;
esac
FAKE
cat >"$tmp/bin/curl" <<'FAKE'
#!/usr/bin/env bash
while [[ $# -gt 0 ]]; do case "$1" in -o) out="$2"; shift 2 ;; *) shift ;; esac; done
echo image >"$out"
FAKE
cat >"$tmp/bin/gsettings" <<'FAKE'
#!/usr/bin/env bash
echo "$3 $4" >>"$HOME/gsettings"
FAKE
chmod +x "$tmp/bin/noctalia" "$tmp/bin/curl" "$tmp/bin/gsettings"
echo /walls/old.jpg >"$tmp/home/wallpaper"
run() { HOME="$tmp/home" XDG_CONFIG_HOME="$tmp/home/.config" XDG_STATE_HOME="$tmp/home/.local/state" HOST_SESSION_DIRS="$tmp/none" \
  DBUS_SESSION_BUS_ADDRESS=fake PATH="$tmp/bin:$PATH" bin/noctalia-preset "$@"; }
active="$tmp/home/.config/noctalia/30-preset.toml"

assert_true "the list shows glass" grep -q ' glass ' <<<"$(run)"
run glass >/dev/null
assert_eq "$PWD/config/noctalia/presets/glass.toml" "$(readlink "$active")" "glass links the repo's preset"
assert_eq "$tmp/home/Pictures/Wallpapers/wallhaven-rq6j57.png" "$(cat "$tmp/home/wallpaper")" "glass sets its wallpaper"
assert_eq "$PWD/config/noctalia/palettes/Glass.json" "$(readlink "$tmp/home/.config/noctalia/palettes/Glass.json")" "its palette is linked where Noctalia looks"
assert_true "its window style is written" grep -qx 'corner_radius = 16' "$tmp/home/.config/umbriel/look.toml"
assert_true "its icons are set" grep -qx 'icon-theme Papirus-Dark' "$tmp/home/gsettings"
assert_true "the list marks glass active" grep -q '^\* glass ' <<<"$(run)"
run hanami >/dev/null 2>&1
assert_true "a look's wallpaper is downloaded the first time" test -f "$tmp/home/Pictures/Wallpapers/wallhaven-9o6py8.png"
assert_eq "$tmp/home/Pictures/Wallpapers/wallhaven-9o6py8.png" "$(cat "$tmp/home/wallpaper")" "and then set"
assert_true "a light look sets the light GTK theme" grep -qx 'gtk-theme adw-gtk3' "$tmp/home/gsettings"
run fetch studio 2>/dev/null
assert_true "fetch only downloads"            test -f "$tmp/home/Pictures/Wallpapers/wallhaven-1qqwq3.jpg"
assert_eq "$tmp/home/Pictures/Wallpapers/wallhaven-9o6py8.png" "$(cat "$tmp/home/wallpaper")" "fetch doesn't switch the look"
mkdir -p "$tmp/home/.local/state/noctalia"
printf '[wallpaper.default]\npath = "x"\n' >"$tmp/home/.local/state/noctalia/settings.toml"
assert_eq "preset hanami active" "$(run hanami 2>&1)" "Settings that don't touch the look: nothing to say"
printf '[desktop_widgets]\nwidget_order = ["terminal_time"]\n[desktop_widgets.widget.terminal_time]\ntype = "clock"\n' >"$tmp/home/.local/state/noctalia/settings.toml"
assert_true "a look's widgets Noctalia saved are removed when switching" grep -q 'Removed the desktop widgets' <<<"$(run hanami 2>&1)"
assert_eq "" "$(saved_widget_ids "$tmp/home/.local/state/noctalia/settings.toml")" "and are gone from settings.toml"
printf '[desktop_widgets]\nwidget_order = ["mine"]\n' >"$tmp/home/.local/state/noctalia/settings.toml"
assert_true "Settings changes that hide the look are pointed out" grep -q 'desktop_widgets.widget_order' <<<"$(run hanami 2>&1)"
run off >/dev/null
assert_false "off removes the preset" test -e "$active"
assert_eq "/walls/old.jpg" "$(cat "$tmp/home/wallpaper")" "off brings back the wallpaper from before the first preset"
assert_true "off writes the plain window style" grep -qx 'corner_radius = 14' "$tmp/home/.config/umbriel/look.toml"
printf '# Preset "glass": mine.\n[theme]\nsource = "builtin"\n' >"$tmp/home/.config/noctalia-presets/glass.toml"
run glass >/dev/null
assert_eq "$tmp/home/.config/noctalia-presets/glass.toml" "$(readlink "$active")" "your own preset wins over the repo's"
assert_false "an unknown preset is refused" run nope
finish
