#!/usr/bin/env bash
set -uo pipefail
cd "$(dirname "$0")/.." || exit 1
source tests/lib.sh
source lib/common.sh
source lib/looks.sh

tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
export XDG_DATA_HOME="$tmp/xdgdata" # a look's pointer is drawn there, never into your own icons
presets=(config/noctalia/presets/*.toml)
assert_eq "8" "${#presets[@]}" "seven looks and plain Noctalia ship as presets"
assert_true "the default look's wallpaper is downloaded by the installer" grep -qx 'https://w.wallhaven.cc/full/rq/wallhaven-rq6j57.png' config/wallpapers.txt
assert_eq "1" "$(grep -c 'w.wallhaven.cc' config/wallpapers.txt)" "the other looks' wallpapers are fetched on demand, not at install"
for f in "${presets[@]}"; do
  name=$(basename "$f" .toml)
  assert_true "$name is valid TOML" python3 -I -c 'import sys, tomllib; tomllib.load(open(sys.argv[1], "rb"))' "$f"
  assert_true "$name says what it is" grep -q "^# Preset \"$name\": " "$f"
  assert_true "$name names its wallpaper" grep -q '^# wallpaper = ~/Pictures/Wallpapers/' "$f"
  assert_true "$name says where the wallpaper comes from" grep -qE '^# source = (https://|fedora-(day|night)$|noctalia$|art/[a-z-]+/[a-z-]+\.jpg$)' "$f"
  if grep -q '^# tone = ' "$f"; then
    assert_true "$name's duotone is two colors, dark first" grep -qE '^# tone = #[0-9a-f]{6} #[0-9a-f]{6}$' "$f"
  fi
  assert_true "$name names its icons" grep -qE '^# icons = (Papirus|Papirus-Dark|Papirus-Light|Adwaita|Colloid|Colloid-Dark|Colloid-Light|Hotaru|Hanami|Mocha|Hearth|GoldenHour|Glass|Graphite)$' "$f"
  assert_true "$name sets every part of the window style" \
    grep -qE '^# windows = corners=[0-9]+ border=[0-9]+ outer=[0-9]+ gaps=[0-9]+ shadow=(on|off) blur=(on|off)$' "$f"
  if [[ "$name" != noctalia ]]; then assert_true "$name sets a font" grep -qE '^font_family *= *"[^"]+"' "$f"; fi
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

# noctalia is Noctalia as it comes: its own colors, bar and wallpaper, the plain window style, nothing of ours on top.
std=config/noctalia/presets/noctalia.toml
assert_eq "noctalia (standard)" "$(look_label noctalia)" "plain Noctalia has a name to show"
assert_eq "hanami" "$(look_label hanami)" "a look without a label shows its own name"
assert_eq "builtin Noctalia 100 12 12 crop" "$(python3 -I -c '
import sys, tomllib
d = tomllib.load(open(sys.argv[1], "rb")); t, b = d["theme"], d["bar"]["default"]
print(t["source"], t["builtin"], b["margin_ends"], b["radius_top_left"], b["radius_top_right"], d["wallpaper"]["fill_mode"])' "$std")" "its palette, bar and wallpaper are Noctalia's"
assert_eq "bar theme wallpaper" "$(python3 -I -c 'import sys, tomllib; print(*sorted(tomllib.load(open(sys.argv[1], "rb"))))' "$std")" "and it sets nothing else"
assert_eq "$(look_windows "")" "$(look_windows "$std")" "its windows have the plain style"
assert_eq "$LOOK_PLAIN_ICONS|$LOOK_PLAIN_FONT|$LOOK_PLAIN_CURSOR|" "$(look_icon_theme "$std")|$(look_font "$std")|$(look_cursor "$std")|$(look_motion "$std")" "icons, font and pointer too"
if have noctalia; then
  # What the preset sets is what Noctalia has without any config; when Noctalia changes its defaults, change it too.
  mkdir -p "$tmp/none/noctalia" "$tmp/std/noctalia"; cp "$std" "$tmp/std/noctalia/"
  effective() { env -u NOCTALIA_CONFIG_HOME XDG_CONFIG_HOME="$1" XDG_STATE_HOME="$tmp/nostate" noctalia config export full 2>/dev/null; }
  assert_eq "$(effective "$tmp/none")" "$(effective "$tmp/std")" "it is what Noctalia shows with no config at all"
fi

# The window style in each compositor's terms.
assert_eq "0 3 0 12 0 0" "$(look_windows config/noctalia/presets/hearth.toml)" "hearth: square, thick border, no shadow or blur"
assert_eq "14 2 0 10 1 1" "$(look_windows "")" "no look: the plain style"
printf '# windows = corners=4\n' >"$tmp/partial.toml"
assert_eq "4 2 0 10 1 1" "$(look_windows "$tmp/partial.toml")" "keys a look leaves out stay plain"
mkdir -p "$tmp/cfg/umbriel" "$tmp/cfg/niri" "$tmp/cfg/hypr"
write_look_files "$tmp/cfg" config/noctalia/presets/mocha.toml
assert_true "Umbriel gets the corners"      grep -qx 'corner_radius = 16' "$tmp/cfg/umbriel/look.toml"
assert_true "Umbriel gets the gap"          grep -qx 'gap = 12' "$tmp/cfg/umbriel/look.toml"
assert_true "niri gets the corners"         grep -q 'geometry-corner-radius 16' "$tmp/cfg/niri/look.kdl"
assert_true "Hyprland splits the gap"       grep -q 'gaps_in = 6, gaps_out = 12' "$tmp/cfg/hypr/look.lua"
assert_true "Hyprland gets the border"      grep -q 'border_size = 2' "$tmp/cfg/hypr/look.lua"
write_look_files "$tmp/cfg" config/noctalia/presets/hearth.toml
assert_true "Umbriel's shadow goes off"     grep -qx 'enabled = false' "$tmp/cfg/umbriel/look.toml"
write_look_files "$tmp/cfg" config/noctalia/presets/graphite.toml
assert_true "a look without border turns niri's focus ring off" grep -qx '        off' "$tmp/cfg/niri/look.kdl"
rm -rf "$tmp/cfg/niri"; write_look_files "$tmp/cfg"
# install.sh's ERR trap reaches into every helper, so a missing look must not count as a failed command.
assert_eq "" "$(bash -c 'set -Eeuo pipefail; trap "echo stopped at \$LINENO" ERR; source lib/common.sh; source lib/looks.sh; write_look_files "$1"' _ "$tmp/cfg" 2>&1)" "no look: nothing fails on the way"
assert_false "a compositor without a config dir gets no file" test -e "$tmp/cfg/niri/look.kdl"
assert_true "no look writes the plain style" grep -qx 'corner_radius = 14' "$tmp/cfg/umbriel/look.toml"
assert_true "Umbriel's defaults include the look" grep -qF '"~/.config/umbriel/look.toml"' config/umbriel/defaults.toml
assert_false "and set none of it themselves" grep -qE '^(border_width|corner_radius|gap) *=' config/umbriel/defaults.toml
assert_true "niri's defaults include the look" grep -qF 'include optional=true "~/.config/niri/look.kdl"' config/niri/defaults.kdl
assert_true "Hyprland's defaults load the look" grep -qF '/.config/hypr/look.lua"' config/hypr/look.lua

printf '# icons = Papirus-Light\n[theme]\nmode = "light"\n' >"$tmp/light.toml"
assert_eq "gsettings set org.gnome.desktop.interface icon-theme Papirus-Light
gsettings set org.gnome.desktop.interface gtk-theme adw-gtk3
gsettings set org.gnome.desktop.interface color-scheme prefer-light
gsettings set org.gnome.desktop.interface font-name 'Noto Sans 11'
gsettings set org.gnome.desktop.interface document-font-name 'Noto Sans 11'" "$(look_desktop_settings "$tmp/light.toml")" "a light look gets light icons and GTK theme"
assert_eq "Inter 11" "$(look_font config/noctalia/presets/golden-hour.toml)" "golden-hour's apps use Inter"
assert_true "and its gsettings set it" grep -qF "font-name 'Inter 11'" <<<"$(look_desktop_settings config/noctalia/presets/golden-hour.toml)"
assert_eq "Noto Sans 11" "$(look_font tests/plain-look.toml)" "a look without a font line keeps Noto Sans"
assert_eq "Noto Sans 11" "$(look_font "")" "and so does no look"
printf '# font = Inter; rm -rf x 11\n' >"$tmp/badfont.toml"
assert_eq "Noto Sans 11" "$(look_font "$tmp/badfont.toml")" "a font line that isn't a family and a size is ignored"

# The pointer: a look's own, else Classic Pointer; yours comes back after a look that had one.
XDG_DATA_HOME="$tmp/ptrdata"; mkdir -p "$tmp/ptrdata/icons/Hotaru-pointer" "$tmp/ptrfakes"
assert_eq Classic-pointer "$(look_cursor config/noctalia/presets/hotaru.toml)" "a pointer that isn't there isn't named"
: >"$tmp/ptrdata/icons/Hotaru-pointer/index.theme"
assert_eq Hotaru-pointer "$(look_cursor config/noctalia/presets/hotaru.toml)" "hotaru has its own pointer"
assert_eq Classic-pointer "$(look_cursor tests/plain-look.toml)" "a look without one has the plain one"
# shellcheck disable=SC2016 # expanded by the fake gsettings
printf '#!/usr/bin/env bash\n[[ "$1" == get ]] && echo "'"'"'$(cat "%s/ptr")'"'"'"\n' "$tmp" >"$tmp/ptrfakes/gsettings"; chmod +x "$tmp/ptrfakes/gsettings"
ptr_change() {
  local f=${1:+config/noctalia/presets/$1.toml}
  [[ "$1" == plain ]] && f=tests/plain-look.toml
  PATH="$tmp/ptrfakes:$PATH" look_cursor_change "$f" "$tmp/ptrstate"
}
echo Bibata >"$tmp/ptr"
assert_eq "" "$(ptr_change plain)" "a look without a pointer leaves yours alone"
assert_eq Hotaru-pointer "$(ptr_change hotaru)" "hotaru sets its own"
echo Hotaru-pointer >"$tmp/ptr"
assert_eq Hotaru-pointer "$(ptr_change hotaru)" "picking it again changes nothing"
assert_eq Bibata "$(ptr_change plain)" "the next look brings yours back"
echo Hotaru-pointer >"$tmp/ptr"; ptr_change hotaru >/dev/null
assert_eq Classic-pointer "$(ptr_change "")" "or Classic Pointer, when yours isn't known"
echo Bibata >"$tmp/ptr"; ptr_change hotaru >/dev/null; echo Mine >"$tmp/ptr"
assert_eq "" "$(ptr_change plain)" "one you picked while hotaru was on stays"
XDG_DATA_HOME="$tmp/xdgdata"
if python3 -c 'import cairo' 2>/dev/null; then
  XDG_DATA_HOME="$tmp/drawn" build_look_cursor config/noctalia/presets/hotaru.toml
  assert_true "the pointer is drawn when it is missing" test -f "$tmp/drawn/icons/Hotaru-pointer/cursors/left_ptr"
  : >"$tmp/drawn/icons/Hotaru-pointer/kept"; XDG_DATA_HOME="$tmp/drawn" build_look_cursor config/noctalia/presets/hotaru.toml
  assert_true "and not again" test -e "$tmp/drawn/icons/Hotaru-pointer/kept"
  echo old >"$tmp/drawn/icons/Hotaru-pointer/.generator"; XDG_DATA_HOME="$tmp/drawn" build_look_cursor config/noctalia/presets/hotaru.toml
  assert_false "but once its generator changed" test -e "$tmp/drawn/icons/Hotaru-pointer/kept"
fi

# Motion and pointer in each compositor's terms.
assert_eq "popin 92 220" "$(look_motion config/noctalia/presets/hotaru.toml)" "hotaru's windows grow in"
assert_eq "" "$(look_motion tests/plain-look.toml)$(look_motion "")" "a look without a motion line keeps the compositor's"
for bad in "spin 92 220" "popin 5 220" "popin 101 220" "popin 92 20" "popin 92 2000" "popin 92" "popin 92 2;0"; do
  echo "# motion = $bad" >"$tmp/motion.toml"
  assert_eq "" "$(look_motion "$tmp/motion.toml")" "motion \"$bad\" is ignored"
done
assert_eq "easeout 0.92 220 146 Hotaru-pointer" "$(look_umbriel x 1 0 0 5 1 1 Hotaru-pointer "popin 92 220" | python3 -I -c '
import sys, tomllib
d = tomllib.load(sys.stdin.buffer); a = d["animation"]["windows_in"]
print(a["curve"], a["scale"], a["duration_ms"], d["animation"]["windows_out"]["duration_ms"], d["input"]["cursor"]["theme"])')" "Umbriel's"
assert_true "Hyprland's" grep -qxF 'hl.animation({ leaf = "windowsIn", enabled = true, speed = 2.20, bezier = "quick", style = "popin 92%" })' \
  <<<"$(look_hypr x 1 0 0 5 1 1 Hotaru-pointer "popin 92 220")"
assert_true "with its pointer" grep -qxF 'hl.env("XCURSOR_THEME", "Hotaru-pointer")' <<<"$(look_hypr x 1 0 0 5 1 1 Hotaru-pointer "")"
assert_false "a look without one leaves Hyprland's to you" grep -qi cursor <<<"$(look_hypr x 1 0 0 5 1 1 "" "")"
mkdir -p "$tmp/hyprcfg/hypr"; write_look_files "$tmp/hyprcfg" tests/plain-look.toml
assert_false "also when its file is written" grep -qi cursor "$tmp/hyprcfg/hypr/look.lua"
assert_true "niri's" grep -q 'duration-ms 220' <<<"$(look_niri x 1 0 0 5 1 1 Hotaru-pointer "popin 92 220")"
assert_true "with its pointer" grep -q 'xcursor-theme "Hotaru-pointer"' <<<"$(look_niri x 1 0 0 5 1 1 Hotaru-pointer "")"
assert_false "no motion line, no animations" grep -q anim <<<"$(look_niri x 1 0 0 5 1 1 C ""; look_hypr x 1 0 0 5 1 1 C ""; look_umbriel x 1 0 0 5 1 1 C "")"
assert_false "Umbriel's defaults leave the pointer to the look" grep -q '^theme *=' config/umbriel/defaults.toml

# Sounds: a look's sound theme ships with every sound Noctalia plays, and is linked where Noctalia looks for it.
for f in "${presets[@]}"; do
  sounds=$(sed -n 's/^sound_theme *= *"\(.*\)"/\1/p' "$f")
  [[ -z "$sounds" ]] && continue
  for event in message-new-instant audio-volume-change power-plug power-unplug screen-capture; do
    assert_eq OggS "$(head -c4 "config/noctalia/sounds/$sounds/stereo/$event.oga")" "$sounds has $event"
  done
done
mkdir -p "$tmp/snd/sounds"; ln -s "$REPO_DIR/config/noctalia/sounds/Gone" "$tmp/snd/sounds/Gone"
link_sounds "$tmp/snd"
assert_true "the sounds are linked" test -f "$tmp/snd/sounds/Hotaru/index.theme"
assert_false "a link to a theme the repo no longer has goes" test -L "$tmp/snd/sounds/Gone"
mkdir "$tmp/mysounds"; ln -sfn "$tmp/mysounds" "$tmp/snd/sounds/Hotaru"; link_sounds "$tmp/snd"
assert_eq "$tmp/mysounds" "$(readlink "$tmp/snd/sounds/Hotaru")" "a link of yours stays"
rm "$tmp/snd/sounds/Hotaru"; mkdir "$tmp/snd/sounds/Hotaru"; link_sounds "$tmp/snd"
assert_false "a folder of yours stays" test -L "$tmp/snd/sounds/Hotaru"

# Wallpapers by the time of day.
gh=config/noctalia/presets/golden-hour.toml
assert_eq "0600 1000 1700 2000" "$(look_schedule "$gh" | cut -d' ' -f1 | paste -sd' ')" "golden-hour has four wallpapers in the day"
assert_eq "$HOME/Pictures/Wallpapers/niko_p-3423825.jpg" "$(look_wallpaper_at "$gh" 0600)" "the morning one from 06:00"
assert_eq "$HOME/Pictures/Wallpapers/niko_p-3149673.jpg" "$(look_wallpaper_at "$gh" 1959)" "the sunset one until 20:00"
assert_eq "$HOME/Pictures/Wallpapers/niko_p-3149671.jpg" "$(look_wallpaper_at "$gh" 0300)" "before the first, the last of the day before"
assert_eq "$(look_header tests/plain-look.toml wallpaper | sed "s|^~|$HOME|")" "$(look_wallpaper_at tests/plain-look.toml 0300)" \
  "a look without them has its one wallpaper"
assert_eq "4" "$(look_wallpapers "$gh" | sort -u | wc -l)" "its wallpapers, the main one counted once"
printf '# wallpaper-at = 25:00 /a.jpg https://x\n# wallpaper-at = 07:00 /b.jpg\n# wallpaper-at = 08:00 /c.jpg https://x\n' >"$tmp/sched.toml"
assert_eq "0800 /c.jpg https://x" "$(look_schedule "$tmp/sched.toml")" "lines without a real time or a URL are left out"
assert_eq "4" "$(look_timer "$gh" | grep -c '^OnCalendar=\*-\*-\* [0-9][0-9]:[0-9][0-9]:00$')" "its timer fires at each time"
assert_eq "" "$(look_timer tests/plain-look.toml)" "a look without them has no timer"
assert_true "no look: dark Papirus" grep -q 'icon-theme Papirus-Dark' <<<"$(look_desktop_settings "")"

# Folder colors: "# folders = COLOR" makes a Papirus theme with COLOR folders in ~/.local/share/icons.
for f in "${presets[@]}"; do
  folders=$(look_header "$f" folders)
  [[ -z "$folders" ]] && continue
  assert_true "$(basename "$f" .toml)'s folder color $folders is one of Papirus'" grep -qw -- "$folders" <<<"$LOOK_FOLDER_COLORS"
  assert_true "$(basename "$f" .toml)'s folder color goes with Papirus" grep -q '^# icons = Papirus' "$f"
done
printf '# icons = Papirus-Dark\n# folders = nordic\n' >"$tmp/nordic.toml"
assert_eq "Papirus-Dark-nordic" "$(look_icon_theme "$tmp/nordic.toml")" "a look with nordic (soft blue) folders"
assert_eq "GoldenHour" "$(look_icon_theme config/noctalia/presets/golden-hour.toml)" "golden-hour has its own icons"
mkdir -p "$tmp/data/icons/Foo" "$tmp/sysdata/icons/Bar"; : >"$tmp/data/icons/Foo/index.theme"; : >"$tmp/sysdata/icons/Bar/index.theme"
assert_true "an icon theme in your own folder is installed" env XDG_DATA_HOME="$tmp/data" XDG_DATA_DIRS="$tmp/sysdata" bash -c \
  'source lib/looks.sh; icon_theme_installed Foo'
assert_true "so is one in XDG_DATA_DIRS" env XDG_DATA_HOME="$tmp/data" XDG_DATA_DIRS="$tmp/sysdata" bash -c \
  'source lib/looks.sh; icon_theme_installed Bar'
assert_false "one in neither isn't" env XDG_DATA_HOME="$tmp/data" XDG_DATA_DIRS="$tmp/sysdata" bash -c \
  'source lib/looks.sh; icon_theme_installed Baz'
# Hotaru's icons are made on this PC when the look is picked; when that fails the look shows Colloid's.
hot="$tmp/hoticons"; mkdir -p "$hot/bin" "$hot/home/.local/share/icons/Colloid-Dark"
: >"$hot/home/.local/share/icons/Colloid-Dark/index.theme"
printf '#!/usr/bin/env bash\necho "$*" >>"%s/set"\n' "$hot" >"$hot/bin/gsettings"
printf '#!/usr/bin/env bash\nexit 0\n' >"$hot/bin/kwriteconfig6"
# shellcheck disable=SC2016 # expanded by the fake builder
printf '#!/usr/bin/env bash\necho "$*" >>"%s/built"\n[[ -e "%s/fail" ]] && exit 1\nmkdir -p "$HOME/.local/share/icons/Hotaru" && : >"$HOME/.local/share/icons/Hotaru/index.theme"\n' "$hot" "$hot" >"$hot/bin/builder"
chmod +x "$hot/bin/"*
hot_apply() {
  # shellcheck disable=SC2016 # expanded by that bash
  env HOME="$hot/home" XDG_DATA_HOME="$hot/home/.local/share" XDG_DATA_DIRS="$tmp/none" LOOK_ICON_BUILDER="$hot/bin/builder" \
    DBUS_SESSION_BUS_ADDRESS=none PATH="$hot/bin:$PATH" bash -c \
    'source lib/common.sh; source lib/looks.sh; "$1" "config/noctalia/presets/$2.toml"' _ "$1" "$2" 2>"$hot/err"
}
: >"$hot/fail"; hot_apply apply_look_desktop hotaru
assert_true "without the Hotaru icons the look shows Colloid's" grep -q 'icon-theme Colloid-Dark$' "$hot/set"
assert_true "and says how to get them" grep -q 'noctalia-preset hotaru' "$hot/err"
rm "$hot/fail" "$hot/set" "$hot/built"; hot_apply apply_look_desktop hotaru
assert_true "picking hotaru makes its icons" grep -qx 'Hotaru make' "$hot/built"
assert_true "and shows them" grep -q 'icon-theme Hotaru$' "$hot/set"
rm "$hot/built"; hot_apply apply_look_desktop ../../../tests/plain-look; hot_apply update_look_icons ../../../tests/plain-look
assert_false "a look with other icons makes none" test -e "$hot/built"
hot_apply update_look_icons hotaru
assert_eq "Hotaru update" "$(cat "$hot/built")" "an update makes squares for new apps"
# bin/look-icons itself, through its old name: built once, and again only when the generator changed. python3 is a fake that builds nothing.
# shellcheck disable=SC2016 # expanded by the fake python3
printf '#!/usr/bin/env bash\n[[ "$1" == -c ]] && exit 0\necho "build${3:+ $3}" >>"%s/py"\n: >"$HOME/.local/share/icons/Hotaru/index.theme"\n' "$hot" >"$hot/bin/python3"
chmod +x "$hot/bin/python3"; mkdir -p "$hot/home/.local/share/icons/Colloid-Dark/apps/scalable"; : >"$hot/py"
if [[ -d /usr/share/icons/Papirus-Dark ]]; then
  hot_icons() { env HOME="$hot/home" PATH="$hot/bin:$PATH" bin/hotaru-icons "$@"; }
  hot_icons make; hot_icons make
  assert_eq build "$(paste -sd, "$hot/py")" "made once"
  hot_icons update
  assert_eq "build,build update" "$(paste -sd, "$hot/py")" "an update only adds"
  mkdir -p "$hot/home/.config/gtk-3.0"; echo 'gtk-icon-theme-name=Mine' >"$hot/home/.config/gtk-3.0/settings.ini"
  # shellcheck disable=SC2016 # expanded by the fake gsettings
  printf '#!/usr/bin/env bash\n[[ "$1" == get ]] && echo "'"'Hotaru'"'"\nexit 0\n' >"$hot/bin/gsettings"
  printf '#!/usr/bin/env bash\nexit 1\n' >"$hot/bin/dbus-send"; chmod +x "$hot/bin/dbus-send"
  assert_true "without a session to tell, an update still succeeds" hot_icons update
  assert_eq gtk-icon-theme-name=Mine "$(cat "$hot/home/.config/gtk-3.0/settings.ini")" "and leaves your GTK settings alone"
  : >"$hot/py"; echo build >"$hot/py"; echo "build update" >>"$hot/py"
  echo old >"$hot/home/.local/share/icons/Hotaru/.generator"; hot_icons make
  assert_eq "build,build update,build" "$(paste -sd, "$hot/py")" "a new generator makes them again"
fi
assert_eq "Papirus-Dark" "$(look_icon_theme tests/plain-look.toml)" "a look without folder color keeps Papirus"
assert_true "the nordic look's gsettings name its theme" grep -q 'icon-theme Papirus-Dark-nordic' \
  <<<"$(look_desktop_settings "$tmp/nordic.toml")"
printf '# icons = Adwaita\n# folders = orange\n' >"$tmp/adwaita.toml"
assert_eq "Adwaita" "$(look_icon_theme "$tmp/adwaita.toml")" "folder colors are for Papirus only"
sys="$tmp/sys/Papirus-Dark" && mkdir -p "$sys/48x48/places"
printf '[Icon Theme]\nName=Papirus-Dark\nInherits=breeze-dark,hicolor\n' >"$sys/index.theme"
touch "$sys/48x48/places/"{folder-blue,folder-orange,folder-blue-documents,user-blue-home,user-orange-home}.svg
ln -s folder-blue.svg "$sys/48x48/places/folder.svg"
ln -s folder.svg "$sys/48x48/places/inode-directory.svg"
ln -s folder-blue-documents.svg "$sys/48x48/places/folder-documents.svg"
ln -s user-blue-home.svg "$sys/48x48/places/user-home.svg"
ln -s 48x48 "$sys/48x48@2x"
assert_true "the folder theme is made" make_folder_theme Papirus-Dark orange "$tmp/icons" "$tmp/sys"
out="$tmp/icons/Papirus-Dark-orange"
assert_true "it inherits the theme it colors" grep -qx 'Inherits=Papirus-Dark' "$out/index.theme"
assert_eq "$sys/48x48/places/folder-orange.svg" "$(readlink "$out/48x48/places/folder.svg")" "folder is orange"
assert_eq "$sys/48x48/places/folder-orange.svg" "$(readlink "$out/48x48@2x/places/inode-directory.svg")" "a link to a link to blue too, in every size"
assert_eq "$sys/48x48/places/user-orange-home.svg" "$(readlink "$out/48x48/places/user-home.svg")" "the home folder too"
assert_false "a folder without an orange icon stays blue (inherited)" test -e "$out/48x48/places/folder-documents.svg"
assert_false "a color Papirus doesn't have is refused" make_folder_theme Papirus-Dark plaid "$tmp/icons" "$tmp/sys"
assert_eq "glass" "$(look_renamed waterfall)" "waterfall became glass"
assert_false "a current look isn't renamed" look_renamed glass
for old in studio daylight material terminal neon orchard orchard-deepsea penguin yoru comet; do
  assert_false "$old is gone" test -e "config/noctalia/presets/$old.toml"
  assert_true "and has a successor" look_renamed "$old"
done
# What Noctalia saved of the looks that are gone is still known as a look's, not as yours.
for id in daylight_time daylight_date material_time material_weather terminal_time terminal_date terminal_cpu terminal_ram neon_time neon_date \
  neon_media orchard_cal orchard_weather orchard_media deepsea_cal deepsea_media yoru_time yoru_date yoru_media comet_cal comet_media; do
  printf '[desktop_widgets]\nwidget_order = ["%s"]\n[desktop_widgets.widget.%s]\ntype = "clock"\n' "$id" "$id" >"$tmp/gone.toml"
  assert_true "$id is forgotten" forget_look_widgets "$tmp/gone.toml" config/noctalia/presets
  assert_eq "" "$(saved_widget_ids "$tmp/gone.toml")" "and gone from settings.toml"
done
printf '[lockscreen_widgets]\nenabled = true\n[lockscreen_widgets.widget.comet_lock_time]\ntype = "clock"\n[lockscreen_widgets.widget.comet_lock_date]\ntype = "clock"\n' >"$tmp/gone.toml"
assert_true "comet's lock screen too" forget_look_lock_widgets "$tmp/gone.toml" config/noctalia/presets
assert_eq "" "$(saved_lock_widget_ids "$tmp/gone.toml")" "all of it"
for pair in "${LOOK_RENAMED[@]}"; do
  assert_true "${pair%%=*} moves to an existing look" test -f "config/noctalia/presets/${pair#*=}.toml"
done

printf '[bar.default]\nposition = "left"\n[desktop_widgets]\nwidget_order = ["mine"]\n[wallpaper.default]\npath = "x"\n' >"$tmp/settings.toml"
assert_eq "bar.default
desktop_widgets.widget_order" "$(look_overrides config/noctalia/presets/glass.toml "$tmp/settings.toml")" "Settings changes that hide parts of a look are found"
assert_eq "" "$(look_overrides config/noctalia/presets/glass.toml "$tmp/missing.toml")" "no Settings changes, nothing to say"

# A clock behind a part of the wallpaper (hotaru's, behind the hat): one pair of widgets per screen.
hotaru=config/noctalia/presets/hotaru.toml
assert_true "hotaru says whose picture it shows" grep -q '^# credit = .*GAME FREAK' "$hotaru"
assert_eq "960.0 540.0 100.0 50.0" "$(look_front_place "3840 2160" "1920 1080" "1820 1030 200 100")" "a box of the wallpaper on a screen of the same shape"
assert_eq "900.0 600.0 111.1 55.6" "$(look_front_place "3840 2160" "1800 1200" "1820 1030 200 100")" "on a 3:2 screen the picture is cropped at the sides"
assert_eq "720.0 1442.2 1396.8 465.6" "$(look_front_place "3840 2160" "1440 2560" "1120 880 1600 533.3" fit)" "a box too wide for a portrait screen shrinks onto its bottom edge"
assert_eq "2 12 26 26" "$(look_front_box "10,20 20,30 15,25")" "the box around an outline has a margin"
mkdir -p "$tmp/fakes"
printf '#!/usr/bin/env bash\necho '"'"'[{"name":"eDP-1","enabled":true,"logical_size":{"width":1800,"height":1200}},{"name":"DP-5","enabled":false,"logical_size":{"width":1,"height":1}}]'"'"'\n' >"$tmp/fakes/umbriel"
chmod +x "$tmp/fakes/umbriel"
assert_eq "eDP-1 1800 1200" "$(PATH="$tmp/fakes:$PATH" look_outputs)" "the screens that are on, from Umbriel"
printf '#!/usr/bin/env bash\nexit 1\n' >"$tmp/fakes/umbriel"
printf '#!/usr/bin/env bash\necho '"'"'{"DP-1":{"name":"DP-1","logical":{"width":2560,"height":1440}},"DP-2":{"name":"DP-2","logical":null}}'"'"'\n' >"$tmp/fakes/niri"
chmod +x "$tmp/fakes/niri"
assert_eq "DP-1 2560 1440" "$(PATH="$tmp/fakes:$PATH" look_outputs)" "from niri"
printf '#!/usr/bin/env bash\nexit 1\n' >"$tmp/fakes/niri"
printf '#!/usr/bin/env bash\necho '"'"'[{"name":"DP-8","width":2560,"height":1440,"scale":1.0,"transform":1,"disabled":false}]'"'"'\n' >"$tmp/fakes/hyprctl"
chmod +x "$tmp/fakes/hyprctl"
assert_eq "DP-8 1440 2560" "$(PATH="$tmp/fakes:$PATH" look_outputs)" "from Hyprland, a turned one with its sides swapped"
printf 'eDP-1 1800 1200\nDP-8 1440 2560\n' | look_front_toml "$hotaru" /x/look-front.png >"$tmp/front.toml"
assert_eq "look_behind_eDP_1 look_front_eDP_1 look_behind_DP_8 look_front_DP_8 hotaru_media" "$(python3 -I -c '
import sys, tomllib
d = tomllib.load(open(sys.argv[1], "rb"))["desktop_widgets"]
w = d["widget"]
assert w["look_behind_eDP_1"]["type"] == "clock" and w["look_behind_eDP_1"]["settings"]["font_family"] == "Marcellus"
assert w["look_front_DP_8"]["type"] == "sticker" and w["look_front_DP_8"]["output"] == "DP-8"
assert w["look_front_DP_8"]["settings"]["image_path"] == "/x/look-front.png"
print(*d["widget_order"])' "$tmp/front.toml")" "each screen gets the clock and over it the cutout, the other widgets stay"
assert_eq "" "$(look_front_toml "$hotaru" /x.png </dev/null)" "no screens, no file: the look's own clock shows"
# The lock screen: its clock behind the hat too, and a slim login box.
printf 'eDP-1 1800 1200\nDP-8 1440 2560\n' | look_lock_toml "$hotaru" /x/look-front.png >"$tmp/lock.toml"
assert_eq "look_lock_behind_eDP_1 look_lock_front_eDP_1 lockscreen-login-box@eDP-1 look_lock_behind_DP_8 look_lock_front_DP_8 lockscreen-login-box@DP-8 hotaru_lock_date" "$(python3 -I -c '
import sys, tomllib
d = tomllib.load(open(sys.argv[1], "rb"))["lockscreen_widgets"]
w = d["widget"]
assert w["look_lock_behind_eDP_1"]["settings"]["font_family"] == "Marcellus"
assert w["look_lock_front_eDP_1"]["type"] == "sticker"
for o, width, height in (("eDP-1", 1800, 1200), ("DP-8", 1440, 2560)):
    box = w["lockscreen-login-box@" + o]
    assert box["output"] == o and box["cx"] == width / 2 and .9 * height <= box["cy"] <= .92 * height
    assert box["settings"]["layout"] == "compact" and not box["settings"]["show_session_buttons"]
print(*d["widget_order"])' "$tmp/lock.toml")" "each lock screen gets the clock, over it the hat, and the login box"
assert_eq '"lockscreen-login-box@eDP-1", "hotaru_lock_date", "hotaru_lock_time"' \
  "$(echo 'eDP-1 1800 1200' | look_lock_toml "$hotaru" "" | sed -n 's/^widget_order = \[\(.*\)\]$/\1/p')" "without a cutout its own clock stays"
assert_eq "" "$(echo 'eDP-1 1800 1200' | look_lock_toml tests/plain-look.toml "")" "a look without these lines gets none of it"
printf '[lockscreen_widgets]\nenabled = true\n[lockscreen_widgets.widget.look_lock_front_eDP_1]\ntype = "sticker"\n[lockscreen_widgets.widget."lockscreen-login-box@eDP-1"]\ntype = "login_box"\n[bar]\nx = 1\n' >"$tmp/locksaved.toml"
assert_eq "" "$(look_overrides "$hotaru" "$tmp/locksaved.toml")" "saved by Noctalia, they aren't taken for your own changes"
assert_true "and the next look forgets them" forget_look_lock_widgets "$tmp/locksaved.toml" config/noctalia/presets
assert_eq "[bar] x = 1" "$(paste -sd' ' "$tmp/locksaved.toml")" "the rest stays"
mkdir -p "$tmp/fronthome/Pictures/Wallpapers" "$tmp/frontcfg/noctalia"
echo old >"$tmp/frontcfg/noctalia/31-look-front.toml"
HOME="$tmp/fronthome" write_look_front "$tmp/frontcfg" "$tmp/frontstate" "$hotaru"
assert_false "without the wallpaper there is no cutout, and an old one goes" grep -qsE 'old|look_front_' "$tmp/frontcfg/noctalia/31-look-front.toml"
if have magick; then
  magick -size 3840x2160 xc:orange "$tmp/fronthome/Pictures/Wallpapers/beast-of-reincarnation.jpg"
  printf '#!/usr/bin/env bash\necho '"'"'[{"name":"eDP-1","enabled":true,"logical_size":{"width":1800,"height":1200}}]'"'"'\n' >"$tmp/fakes/umbriel"
  HOME="$tmp/fronthome" PATH="$tmp/fakes:$PATH" write_look_front "$tmp/frontcfg" "$tmp/frontstate" "$hotaru"
  assert_true "with it the clock goes behind the hat" grep -q 'look_front_eDP_1' "$tmp/frontcfg/noctalia/31-look-front.toml"
  assert_eq "297x255 0 1" "$(magick "$tmp/frontstate/look-front.png" -format '%wx%h %[fx:p{0,0}.a] %[fx:p{100,60}.a]' info:)" "the cutout is clear outside the outline, solid inside"
  write_look_front "$tmp/frontcfg" "$tmp/frontstate" tests/plain-look.toml
  assert_false "the next look removes the file" test -e "$tmp/frontcfg/noctalia/31-look-front.toml"
  assert_false "and the cutout" test -e "$tmp/frontstate/look-front.png"
  magick -size 1920x1080 xc:orange "$tmp/fronthome/Pictures/Wallpapers/beast-of-reincarnation.jpg"
  HOME="$tmp/fronthome" PATH="$tmp/fakes:$PATH" write_look_front "$tmp/frontcfg" "$tmp/frontstate" "$hotaru"
  assert_false "another picture under that name isn't cut" grep -q 'look_front_\|look_lock_front_' "$tmp/frontcfg/noctalia/31-look-front.toml"
  assert_true "the login box is still slim" grep -q 'layout = "compact"' "$tmp/frontcfg/noctalia/31-look-front.toml"
fi
printf '[desktop_widgets]\nwidget_order = ["look_behind_eDP_1", "look_front_eDP_1", "hotaru_media"]\n[desktop_widgets.widget.look_behind_eDP_1]\ntype = "clock"\n[desktop_widgets.widget.look_front_eDP_1]\ntype = "sticker"\n[desktop_widgets.widget.hotaru_media]\ntype = "media_player"\n' >"$tmp/frontsaved.toml"
assert_true "saved by Noctalia, they are forgotten like a look's other widgets" forget_look_widgets "$tmp/frontsaved.toml" config/noctalia/presets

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
assert_false "the login box Noctalia placed on the lock screen goes too" grep -q 'lockscreen' "$tmp/saved.toml"
assert_true "other settings stay" grep -q 'avatar_path = "x"' "$tmp/saved.toml"
printf '[desktop_widgets]\nwidget_order = ["glass_time", "desktop-widget-7"]\n[desktop_widgets.widget.glass_time]\ntype = "clock"\n[desktop_widgets.widget.desktop-widget-7]\ntype = "clock"\n' >"$tmp/own.toml"
cp "$tmp/own.toml" "$tmp/own.before"
assert_false "with a widget of your own, nothing is removed" forget_look_widgets "$tmp/own.toml" config/noctalia/presets
assert_eq "$(cat "$tmp/own.before")" "$(cat "$tmp/own.toml")" "the file stays as it was"
assert_false "no saved widgets, nothing to do" forget_look_widgets "$tmp/missing.toml" config/noctalia/presets

# The lock screen's widgets: a look's and the login boxes are forgotten with the whole section, your own keep it.
assert_true "golden-hour has a lock screen clock" grep -qx golden_lock_time <<<"$(lock_widget_ids config/noctalia/presets)"
cat >"$tmp/lock.toml" <<'TOML'
[lockscreen_widgets]
enabled = false
widget_order = [
    "lockscreen-login-box@eDP-1",
    "golden_lock_time"
]

    [lockscreen_widgets.grid]
    cell_size = 16

    [lockscreen_widgets.widget."lockscreen-login-box@eDP-1"]
    type = "login_box"

        [lockscreen_widgets.widget."lockscreen-login-box@eDP-1".settings]
        layout = "regular"

    [lockscreen_widgets.widget.golden_lock_time]
    type = "clock"

[shell]
avatar_path = "x"
TOML
assert_eq "lockscreen-login-box@eDP-1 golden_lock_time" "$(saved_lock_widget_ids "$tmp/lock.toml" | paste -sd' ')" "the saved lock screen widgets are found"
assert_true "a look's lock screen widgets are removed" forget_look_lock_widgets "$tmp/lock.toml" config/noctalia/presets
assert_false "with the whole section" grep -q 'lockscreen' "$tmp/lock.toml"
assert_true "other settings stay" grep -q 'avatar_path = "x"' "$tmp/lock.toml"
assert_true "the result is valid TOML" python3 -I -c 'import sys, tomllib; tomllib.load(open(sys.argv[1], "rb"))' "$tmp/lock.toml"
printf '[lockscreen_widgets]\nenabled = true\n[lockscreen_widgets.widget.lockscreen-widget-3]\ntype = "clock"\n' >"$tmp/ownlock.toml"
cp "$tmp/ownlock.toml" "$tmp/ownlock.before"
assert_false "with a lock screen widget of your own, nothing is removed" forget_look_lock_widgets "$tmp/ownlock.toml" config/noctalia/presets
assert_eq "$(cat "$tmp/ownlock.before")" "$(cat "$tmp/ownlock.toml")" "that file stays as it was"
printf '[lockscreen_widgets]\nenabled = true\n[lockscreen_widgets.widget.golden_lock_time]\ntype = "clock"\n[lockscreen_widgets.widget."lockscreen-login-box@eDP-1"]\ntype = "login_box"\n' >"$tmp/savedlock.toml"
assert_eq "" "$(look_overrides config/noctalia/presets/golden-hour.toml "$tmp/savedlock.toml")" \
  "the lock screen widgets Noctalia saved from the look aren't reported as your own"
assert_eq "lockscreen_widgets.enabled" "$(look_overrides config/noctalia/presets/golden-hour.toml "$tmp/ownlock.toml")" \
  "with a lock screen widget of your own they are"
printf '[shell]\navatar_path = "x"\n' >"$tmp/nolock.toml"
assert_false "no lock screen section, nothing to do" forget_look_lock_widgets "$tmp/nolock.toml" config/noctalia/presets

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
cat >"$tmp/bin/date" <<'FAKE'
#!/usr/bin/env bash
if [[ "$1" == +%H%M ]]; then echo "${FAKE_TIME:-1200}"; else exec /usr/bin/date "$@"; fi
FAKE
cat >"$tmp/bin/systemctl" <<'FAKE'
#!/usr/bin/env bash
echo "$*" >>"$HOME/systemctl"
FAKE
chmod +x "$tmp/bin/noctalia" "$tmp/bin/curl" "$tmp/bin/gsettings" "$tmp/bin/date" "$tmp/bin/systemctl"
echo /walls/old.jpg >"$tmp/home/wallpaper"
run() { HOME="$tmp/home" XDG_CONFIG_HOME="$tmp/home/.config" XDG_STATE_HOME="$tmp/home/.local/state" HOST_SESSION_DIRS="$tmp/none" \
  LOOK_SETTLE=0 DBUS_SESSION_BUS_ADDRESS=fake PATH="$tmp/bin:$PATH" bin/noctalia-preset "$@"; }
active="$tmp/home/.config/noctalia/30-preset.toml"

# Two looks of your own: a light one, and one that is only fetched.
printf '# Preset "bright": mine.\n# wallpaper = ~/Pictures/Wallpapers/bright.jpg\n# source = https://example.org/bright.jpg\n# icons = Papirus-Light\n[theme]\nmode = "light"\n[desktop_widgets]\nwidget_order = []\n' >"$tmp/home/.config/noctalia-presets/bright.toml"
sed 's/bright/quiet/g; s/"light"/"dark"/' "$tmp/home/.config/noctalia-presets/bright.toml" >"$tmp/home/.config/noctalia-presets/quiet.toml"
assert_true "the list shows glass" grep -q ' glass ' <<<"$(run)"
run glass >/dev/null
assert_eq "$PWD/config/noctalia/presets/glass.toml" "$(readlink "$active")" "glass links the repo's preset"
assert_eq "$tmp/home/Pictures/Wallpapers/wallhaven-rq6j57.png" "$(cat "$tmp/home/wallpaper")" "glass sets its wallpaper"
assert_eq "$PWD/config/noctalia/palettes/Glass.json" "$(readlink "$tmp/home/.config/noctalia/palettes/Glass.json")" "its palette is linked where Noctalia looks"
assert_true "its window style is written" grep -qx 'corner_radius = 16' "$tmp/home/.config/umbriel/look.toml"
assert_true "its icons are set" grep -qx 'icon-theme Papirus-Dark' "$tmp/home/gsettings"
assert_true "and the apps' font" grep -qx 'font-name Red Hat Text 11' "$tmp/home/gsettings"
assert_true "the list marks glass active" grep -q '^\* glass ' <<<"$(run)"
run bright >/dev/null 2>&1
assert_true "a look's wallpaper is downloaded the first time" test -f "$tmp/home/Pictures/Wallpapers/bright.jpg"
assert_eq "$tmp/home/Pictures/Wallpapers/bright.jpg" "$(cat "$tmp/home/wallpaper")" "and then set"
assert_true "a light look sets the light GTK theme" grep -qx 'gtk-theme adw-gtk3' "$tmp/home/gsettings"
run fetch graphite 2>/dev/null
assert_true "a wallpaper of the repo's own is copied, not downloaded" cmp -s config/noctalia/art/graphite/dunes.jpg "$tmp/home/Pictures/Wallpapers/graphite-dunes.jpg"
run fetch quiet 2>/dev/null
assert_true "fetch only downloads"            test -f "$tmp/home/Pictures/Wallpapers/quiet.jpg"
assert_eq "$tmp/home/Pictures/Wallpapers/bright.jpg" "$(cat "$tmp/home/wallpaper")" "fetch doesn't switch the look"
# Its icon theme, so a PC without Papirus (GitHub's) doesn't get the note that it is missing.
mkdir -p "$XDG_DATA_HOME/icons/Papirus-Light"; : >"$XDG_DATA_HOME/icons/Papirus-Light/index.theme"
mkdir -p "$tmp/home/.local/state/noctalia"
printf '[wallpaper.default]\npath = "x"\n' >"$tmp/home/.local/state/noctalia/settings.toml"
assert_eq "preset bright active" "$(run bright 2>&1)" "Settings that don't touch the look: nothing to say"
printf '[desktop_widgets]\nwidget_order = ["terminal_time"]\n[desktop_widgets.widget.terminal_time]\ntype = "clock"\n' >"$tmp/home/.local/state/noctalia/settings.toml"
assert_true "a look's widgets Noctalia saved are removed when switching" grep -q 'Removed the desktop widgets' <<<"$(run bright 2>&1)"
assert_eq "" "$(saved_widget_ids "$tmp/home/.local/state/noctalia/settings.toml")" "and are gone from settings.toml"
printf '[desktop_widgets]\nwidget_order = ["mine"]\n' >"$tmp/home/.local/state/noctalia/settings.toml"
assert_true "Settings changes that hide the look are pointed out" grep -q 'desktop_widgets.widget_order' <<<"$(run bright 2>&1)"
rm -f "$tmp/home/.local/state/noctalia/settings.toml"
units="$tmp/home/.config/systemd/user" walls="$tmp/home/Pictures/Wallpapers"
assert_false "a look without wallpapers by the time starts no timer" grep -qs look-wallpaper.timer "$tmp/home/systemctl"
FAKE_TIME=0700 run golden-hour >/dev/null 2>&1
assert_eq "4" "$(find "$walls" -name 'niko_p-*.jpg' | wc -l)" "a look's wallpapers for the day are all downloaded"
assert_eq "$walls/niko_p-3423825.jpg" "$(cat "$tmp/home/wallpaper")" "the one for the time is set"
assert_true "its timer is written" grep -q '^OnCalendar=\*-\*-\* 17:00:00$' "$units/look-wallpaper.timer"
assert_true "with a service that ticks" grep -qF "ExecStart=\"$PWD/bin/noctalia-preset\" tick" "$units/look-wallpaper.service"
assert_true "and started" grep -qx -- '--user enable look-wallpaper.timer' "$tmp/home/systemctl"
FAKE_TIME=1800 run tick
assert_eq "$walls/niko_p-3149673.jpg" "$(cat "$tmp/home/wallpaper")" "a tick sets the wallpaper for the time"
echo /walls/mine.jpg >"$tmp/home/wallpaper"
FAKE_TIME=2100 run tick
assert_eq "/walls/mine.jpg" "$(cat "$tmp/home/wallpaper")" "a wallpaper you picked yourself stays"
mkdir -p "$units/graphical-session.target.wants"
ln -sfn "$units/look-wallpaper.timer" "$units/graphical-session.target.wants/look-wallpaper.timer"
sed -i 's/Written by Noctalia Starter/Written by fedora-noctalia-setup/' "$units"/look-wallpaper.* # as before 1.2
assert_true "a timer from before the new name" grep -q fedora-noctalia-setup "$units/look-wallpaper.timer"
run bright >/dev/null 2>&1
assert_false "the next look removes the timer" test -e "$units/look-wallpaper.timer"
assert_false "and its service" test -e "$units/look-wallpaper.service"
assert_false "and the link that started it" test -L "$units/graphical-session.target.wants/look-wallpaper.timer"
assert_true "and stops it" grep -qx -- '--user stop look-wallpaper.timer' "$tmp/home/systemctl"
FAKE_TIME=2100 run tick
assert_eq "$walls/bright.jpg" "$(cat "$tmp/home/wallpaper")" "a tick does nothing for a look without them"
run off >/dev/null
assert_false "off removes the preset" test -e "$active"
assert_eq "/walls/old.jpg" "$(cat "$tmp/home/wallpaper")" "off brings back the wallpaper from before the first preset"
assert_true "off writes the plain window style" grep -qx 'corner_radius = 14' "$tmp/home/.config/umbriel/look.toml"
printf '# Preset "glass": mine.\n[theme]\nsource = "builtin"\n' >"$tmp/home/.config/noctalia-presets/glass.toml"
run glass >/dev/null
assert_eq "$tmp/home/.config/noctalia-presets/glass.toml" "$(readlink "$active")" "your own preset wins over the repo's"
assert_false "an unknown preset is refused" run nope
# After a switch the widgets Noctalia saved are the new look's.
mkdir -p "$tmp/shown/noctalia"
printf '[desktop_widgets.widget.hotaru_time]\n[desktop_widgets.widget.hotaru_media]\n[lockscreen_widgets.widget.hotaru_lock_time]\n[lockscreen_widgets.widget.hotaru_lock_date]\n[lockscreen_widgets.widget."lockscreen-login-box@DP-1"]\n' >"$tmp/shown.toml"
assert_true "the look's own widgets are right" look_widgets_shown "$tmp/shown" "$hotaru" "$tmp/shown.toml"
assert_false "not for another look" look_widgets_shown "$tmp/shown" tests/plain-look.toml "$tmp/shown.toml"
assert_false "nor for none" look_widgets_shown "$tmp/shown" "" "$tmp/shown.toml"
{ echo 'DP-1 1920 1080' | look_front_toml "$hotaru" /x.png; echo 'DP-1 1920 1080' | look_lock_toml "$hotaru" /x.png; } >"$tmp/shown/noctalia/31-look-front.toml"
assert_false "nor once there are parts made for the screen" look_widgets_shown "$tmp/shown" "$hotaru" "$tmp/shown.toml"
{ cat "$tmp/shown/noctalia/31-look-front.toml"; printf '[desktop_widgets.widget.hotaru_media]\n[lockscreen_widgets.widget.hotaru_lock_date]\n'; } >"$tmp/shown2.toml"
assert_true "which are right themselves" look_widgets_shown "$tmp/shown" "$hotaru" "$tmp/shown2.toml"
assert_true "nothing saved is right too" look_widgets_shown "$tmp/shown" "$hotaru" "$tmp/missing.toml"

# At login: the parts made for each screen, when they don't fit the screens that are on.
scr="$tmp/scr"; mkdir -p "$scr/bin" "$scr/.config/noctalia" "$scr/.config/umbriel" "$scr/.local/state/noctalia"
printf '#!/usr/bin/env bash\ncat "%s/outputs"\n' "$scr" >"$scr/bin/umbriel"
printf '#!/usr/bin/env bash\nexit 0\n' | tee "$scr/bin/noctalia" >"$scr/bin/systemctl"; chmod +x "$scr/bin/"*
scr_out() { printf '[{"name":"%s","enabled":true,"logical_size":{"width":%s,"height":%s}}]' "$@" >"$scr/outputs"; }
scr_run() { env -u XDG_CONFIG_HOME -u XDG_STATE_HOME -u XDG_DATA_HOME LOOK_SETTLE=0 HOME="$scr" PATH="$scr/bin:$PATH" bin/noctalia-preset screens; }
# A look that got another wallpaper in an update: at the next login (or in the update) it comes, once, for the old one only.
cp "$tmp/bin/noctalia" "$scr/bin/walls"; mv "$scr/bin/noctalia" "$scr/bin/none"; mv "$scr/bin/walls" "$scr/bin/noctalia"
ln -sfn "$PWD/config/noctalia/presets/graphite.toml" "$scr/.config/noctalia/30-preset.toml"; scr_out eDP-1 1800 1200
old_wall="$scr/Pictures/Wallpapers/anime-4-dao_dao-2838235.png" moved="$scr/.local/state/fedora-noctalia-setup/look-wallpapers-moved"
echo /walls/mine.jpg >"$scr/wallpaper"; scr_run
assert_eq /walls/mine.jpg "$(cat "$scr/wallpaper")" "a wallpaper of yours stays when the look gets a new one"
rm -f "$moved"; echo "$old_wall" >"$scr/wallpaper"; scr_run
assert_eq "$scr/Pictures/Wallpapers/graphite-dunes.jpg" "$(cat "$scr/wallpaper")" "the look's old wallpaper gives way to the new one"
assert_true "which is there" test -s "$scr/Pictures/Wallpapers/graphite-dunes.jpg"
echo "$old_wall" >"$scr/wallpaper"; scr_run
assert_eq "$old_wall" "$(cat "$scr/wallpaper")" "the old one picked again stays"
# A look that is gone: its successor's wallpaper comes with it, unless you picked one yourself.
ms="$scr/.local/state/fedora-noctalia-setup/look-moved"
echo studio >"$ms"; echo /walls/mine.jpg >"$scr/wallpaper"; scr_run
assert_eq /walls/mine.jpg "$(cat "$scr/wallpaper")" "moved from a look that is gone, your wallpaper stays"
assert_false "asked once" test -e "$ms"
echo studio >"$ms"; echo "$scr/Pictures/Wallpapers/wallhaven-1qqwq3.jpg" >"$scr/wallpaper"; scr_run
assert_eq "$scr/Pictures/Wallpapers/graphite-dunes.jpg" "$(cat "$scr/wallpaper")" "the gone look's gives way to its successor's"
assert_false "once" test -e "$ms"
mv "$scr/bin/none" "$scr/bin/noctalia"; rm -rf "$scr/.config/noctalia/"* "$scr/.local/state/noctalia/"* "$scr/.local/state/fedora-noctalia-setup"
front="$scr/.config/noctalia/31-look-front.toml" saved="$scr/.local/state/noctalia/settings.toml"
ln -s "$PWD/tests/plain-look.toml" "$scr/.config/noctalia/30-preset.toml"
scr_out eDP-1 1800 1200; scr_run
assert_false "a look without such parts gets none" test -e "$front"
ln -sfn "$PWD/config/noctalia/presets/hotaru.toml" "$scr/.config/noctalia/30-preset.toml"
sed -n '/^\[desktop_widgets\]/,$p' "$hotaru" >"$saved"
scr_run
assert_true "the first login makes them" grep -q 'lockscreen-login-box@eDP-1' "$front"
assert_false "and forgets the plain ones Noctalia saved at its start" grep -q hotaru_time "$saved"
echo '# mine' >>"$front"; scr_run
assert_true "the same screen again: nothing is written" grep -qx '# mine' "$front"
scr_out DP-3 2560 1440; scr_run
assert_true "a new screen gets them" grep -q 'lockscreen-login-box@DP-3' "$front"
assert_true "the one that is off keeps them" grep -q 'lockscreen-login-box@eDP-1' "$front"
scr_out eDP-1 1800 1200; echo '# mine' >>"$front"; scr_run
assert_true "so nothing changes when it is back" grep -qx '# mine' "$front"
scr_out eDP-1 1440 960; scr_run
assert_true "another scale makes them anew" grep -q 'placement_width = 1440.0' "$front"
printf '[desktop_widgets.widget.my_own]\ntype = "clock"\n' >"$saved"; scr_out DP-9 1920 1080; scr_run
assert_true "widgets you placed yourself stay" grep -q my_own "$saved"
write_look_files "$scr/.config" "$hotaru"
assert_true "it runs at login" grep -q 'noctalia-preset" screens$' "$scr/.config/systemd/user/look-screens.service"
write_look_files "$scr/.config" tests/plain-look.toml
assert_false "but not for other looks" test -e "$scr/.config/systemd/user/look-screens.service"
write_look_files "$scr/.config" "$hotaru"

# Widgets changed since: at login everything stays as it is; a wallpaper that can't be cut isn't tried again and again.
wfront="$tmp/w/front.toml" wsaved="$tmp/w/saved.toml"; mkdir -p "$tmp/w"
wmade() { echo 'DP-1 1920 1080' | look_lock_toml "$hotaru" /x.png; }
wmade >"$wfront"
wsave() { { wmade | sed "$@"; printf '[lockscreen_widgets.widget.hotaru_lock_date]\ntype = "clock"\ncx = 960.0\ncy = 117.0\nplacement_width = 1920.0\nplacement_height = 1080.0\n'; } >"$wsaved"; }
wcheck() { python3 -I lib/look_widgets.py "$hotaru" "$wfront" "$wsaved"; }
wsave ''; assert_true "widgets as the look made them may be replaced" wcheck
wsave 's/^cy = 982.0/cy = 500.0/'; assert_false "a moved login box stays" wcheck
wsave 's/^show_media = false/show_media = true/'; assert_false "a restyled one too" wcheck
wsave 's/^\[lockscreen_widgets\]/&\nenabled = false/'; assert_false "and switched off widgets" wcheck
wsave ''; sed -i 's/look_lock_front_DP_1/my_own/' "$wsaved"; assert_false "and your own" wcheck
rm "$wsaved"; assert_true "nothing saved, nothing to keep" wcheck
echo '= broken' >"$wsaved"; assert_false "a file that can't be read is left alone" wcheck
printf '[desktop_widgets.widget.hotaru_media]\ntype = "media_player"\ncx = 222.0\ncy = 600.0\nplacement_width = 1800.0\nplacement_height = 1200.0\n' >"$saved"
rm -f "$front"; scr_run
assert_true "a music player you moved stays at login" grep -q 'cx = 222' "$saved"
: >"$saved"; mkdir -p "$scr/Pictures/Wallpapers"; echo 'not a picture' >"$scr/Pictures/Wallpapers/beast-of-reincarnation.jpg"
scr_run; echo '# mine' >>"$front"; scr_run
assert_true "a wallpaper that can't be cut is tried once" grep -qx '# mine' "$front"
echo 'another picture' >"$scr/Pictures/Wallpapers/beast-of-reincarnation.jpg"; scr_run
assert_false "and again when it is another" grep -qx '# mine' "$front"

# A whole switch with a pointer of yours, through noctalia-preset's own steps, and an update with hotaru already active.
upd="$tmp/upd"; mkdir -p "$upd/bin" "$upd/state" "$upd/data/icons/"{Hotaru,Hotaru-pointer,Papirus-Dark} "$upd/.config/noctalia" "$upd/.config/hypr"
for t in Hotaru Hotaru-pointer Papirus-Dark; do : >"$upd/data/icons/$t/index.theme"; done
sha256sum extras/looks/pointer.py | cut -d' ' -f1 >"$upd/data/icons/Hotaru-pointer/.generator"
# shellcheck disable=SC2016 # expanded by the fakes
{
  printf '#!/usr/bin/env bash\nif [[ "$1" == get ]]; then echo "'"'"'$(cat "%s/$3" 2>/dev/null)'"'"'"; else echo "$4" >"%s/$3"; fi\n' "$upd" "$upd" >"$upd/bin/gsettings"
  printf '#!/usr/bin/env bash\necho "$*" >>"%s/systemctl"\n' "$upd" >"$upd/bin/systemctl"
}
printf '#!/usr/bin/env bash\nexit 1\n' | tee "$upd/bin/pgrep" >"$upd/bin/umbriel"
printf '#!/usr/bin/env bash\nexit 0\n' | tee "$upd/bin/kwriteconfig6" >"$upd/bin/builder"; chmod +x "$upd/bin/"*
upd_do() {
  # shellcheck disable=SC2016 # expanded by that bash
  env -u XDG_CONFIG_HOME HOME="$upd" XDG_DATA_HOME="$upd/data" XDG_STATE_HOME="$upd/state" XDG_DATA_DIRS="$tmp/none" LOOK_ICON_BUILDER="$upd/bin/builder" \
    DBUS_SESSION_BUS_ADDRESS=fake PATH="$upd/bin:$PATH" bash -c 'set -Eeuo pipefail; trap "echo stopped at \$LINENO" ERR
      source lib/common.sh; source lib/looks.sh; source lib/host.sh; '"$1" _ "$hotaru" tests/plain-look.toml
}
echo 'Capitaine Cursors (Gruvbox)' >"$upd/cursor-theme"; echo Colloid-Dark >"$upd/icon-theme"
# shellcheck disable=SC2016 # expanded by upd_do's bash
assert_eq "" "$(upd_do 'write_look_files "$HOME/.config" "$1"; refresh_look "$HOME/.config" "$1"' 2>&1)" "an update with hotaru active runs through"
assert_eq "Hotaru Hotaru-pointer" "$(cat "$upd/icon-theme" "$upd/cursor-theme" | paste -sd' ')" "it brings the look's icons and pointer"
assert_true "and what makes its parts at login" grep -q 'enable look-screens.service' "$upd/systemctl"
echo MyIcons >"$upd/icon-theme"
# shellcheck disable=SC2016 # expanded by upd_do's bash
upd_do 'refresh_look "$HOME/.config" "$1"'
assert_eq MyIcons "$(cat "$upd/icon-theme")" "icons you picked since stay at the next one"
# The icons could not be made at the install (no network): the next update that can make them shows them.
rm -r "$upd/data/icons/Hotaru" "$upd/state/fedora-noctalia-setup/look-applied"
# shellcheck disable=SC2016 # expanded by upd_do's bash
upd_do 'refresh_look "$HOME/.config" "$1"' 2>/dev/null
assert_eq Papirus-Dark "$(cat "$upd/icon-theme")" "without its icons a look shows the plain ones"
mkdir "$upd/data/icons/Hotaru"; : >"$upd/data/icons/Hotaru/index.theme"; echo MyIcons >"$upd/icon-theme"
# shellcheck disable=SC2016 # expanded by upd_do's bash
upd_do 'refresh_look "$HOME/.config" "$1"'
assert_eq MyIcons "$(cat "$upd/icon-theme")" "icons you picked in the meantime stay"
echo Papirus-Dark >"$upd/icon-theme"
# shellcheck disable=SC2016 # expanded by upd_do's bash
upd_do 'refresh_look "$HOME/.config" "$1"'
assert_eq Hotaru "$(cat "$upd/icon-theme")" "an update brings the icons that could not be made before"
echo MyIcons >"$upd/icon-theme"
# shellcheck disable=SC2016 # expanded by upd_do's bash
upd_do 'refresh_look "$HOME/.config" "$1"'
assert_eq MyIcons "$(cat "$upd/icon-theme")" "and only once"
# shellcheck disable=SC2016 # expanded by upd_do's bash
assert_eq "" "$(upd_do 'old=$(cat "$HOME/.config/hypr/look.lua"); write_look_files "$HOME/.config" "$2"; apply_look_desktop "$2"; hypr_cursor "$old" "$2" >"$HOME/hyprctl"' 2>&1)" "the next look runs through"
assert_eq 'Capitaine Cursors (Gruvbox)' "$(cat "$upd/cursor-theme")" "your pointer comes back, whatever its name"
assert_eq 'Capitaine Cursors (Gruvbox)' "$(cat "$upd/hyprctl")" "in Hyprland too"
# shellcheck disable=SC2016 # expanded by upd_do's bash
assert_eq "" "$(upd_do 'hypr_cursor "$(cat "$HOME/.config/hypr/look.lua")" "$2"')" "from then on nothing touches it"

# hanami: "# fit = screen" makes a look's widgets for each screen, a card and what lies on it stay together.
hanami=config/noctalia/presets/hanami.toml
fit() { echo "DP-1 $1 $2" | HOME=/home/x look_fit_toml "$hanami"; }
fit_at() { python3 -I -c 'import sys,tomllib; w=tomllib.load(sys.stdin.buffer)["desktop_widgets"]["widget"]["look_fit_"+sys.argv[1]+"_DP_1"]; print(*(round(w[k]) for k in ("cx","cy","box_width","box_height")))' "$1"; }
assert_eq "300 280 440 330" "$(fit 1920 1080 | fit_at hanami_card)" "on a full HD screen everything is where the look has it"
assert_eq "400 373 587 440" "$(fit 2560 1440 | fit_at hanami_card)" "on a bigger one it grows"
assert_eq "2153 1080" "$(fit 2560 1440 | fit_at hanami_media | cut -d' ' -f1,2)" "and keeps its distance to its corner"
for size in "1920 1080" "1440 2560" "3440 1440" "1280 800"; do
  # shellcheck disable=SC2086 # width and height
  assert_eq ok "$(fit $size | python3 -I -c '
import sys,tomllib
w=tomllib.load(sys.stdin.buffer)["desktop_widgets"]["widget"]; get=lambda n:w[f"look_fit_hanami_{n}_DP_1"]
c=get("card"); W,H=c["placement_width"],c["placement_height"]
inside=lambda a,l,t,r,b:a["cx"]-a["box_width"]/2>=l and a["cx"]+a["box_width"]/2<=r and a["cy"]-a["box_height"]/2>=t and a["cy"]+a["box_height"]/2<=b
box=(c["cx"]-c["box_width"]/2,c["cy"]-c["box_height"]/2,c["cx"]+c["box_width"]/2,c["cy"]+c["box_height"]/2)
bad=[n for n in ("hello","time","date","weather") if not inside(get(n),*box)]+[n for n in w if not inside(w[n],0,0,W,H)]
print("ok" if not bad else bad)')" "on $size the card holds its lines and all of it is on the screen"
  # shellcheck disable=SC2086
  { fit $size; echo; echo "DP-1 $size" | look_lock_toml "$hanami" ""; } >"$tmp/w/fit.toml"
  if command -v noctalia >/dev/null; then
    # shellcheck disable=SC2016 # expanded by that bash
    assert_true "and Noctalia accepts it" bash -c '! noctalia config validate "$1" 2>&1 | grep -E "WARN|ERR"' _ "$tmp/w/fit.toml"
  else
    assert_false "with whole numbers for the corners" grep -q '^background_radius = .*\.' "$tmp/w/fit.toml"
  fi
done
assert_true "a picture's ~ becomes the home folder" grep -qx 'image_path = "/home/x/.config/noctalia/art/hanami/card.svg"' <<<"$(fit 1920 1080)"
assert_eq "" "$(look_fit_toml "$hanami" </dev/null)" "nothing without screens"
lockfit=$(echo 'DP-1 1920 1080' | look_lock_toml "$hanami" "")
assert_true "the lock screen's too" grep -q '^widget_order = \["look_lock_fit_hanami_lock_blossom_DP_1", .*"lockscreen-login-box@DP-1"\]$' <<<"$lockfit"
assert_false "and not a second time as the preset has them" grep -q '"hanami_lock_' <<<"$lockfit"
assert_true "its screens are looked after at login" look_has_screens "$hanami"
if command -v noctalia >/dev/null; then
  # shellcheck disable=SC2016 # expanded by that bash
  assert_true "Noctalia accepts the preset" bash -c '! noctalia config validate "$1" 2>&1 | grep -E "WARN|ERR"' _ "$hanami"
fi
# hanami on the install and update paths: Noctalia has saved the plain widgets by the first login, on its own screen's size.
ln -sfn "$PWD/$hanami" "$scr/.config/noctalia/30-preset.toml"; rm -f "$front" "$scr"/.local/state/fedora-noctalia-setup/look-*
scr_out eDP-1 1800 1200
on_screen() { sed -n '/^\[desktop_widgets\]/,$p' "$1" | grep -v '^placement_' | sed "s/^cy  *= .*/&\nplacement_width = $2.0\nplacement_height = $3.0/"; }
sed -n '/^\[desktop_widgets\]/,$p' "$hanami" >"$saved"; scr_run
assert_true "hanami's first login makes its parts" grep -q look_fit_hanami_card_eDP_1 "$front"
assert_false "and forgets the plain ones" grep -q hanami_card "$saved"
before=config/noctalia/presets-before/hanami.toml
# As Noctalia 5.8 saves it: for a look without lock screen widgets it writes "off" and its own login box.
nolock='[lockscreen_widgets]\nenabled = false\nwidget_order = ["lockscreen-login-box@eDP-1"]\n[lockscreen_widgets.widget."lockscreen-login-box@eDP-1"]\ntype = "login_box"\ncx = 900.0\ncy = 1018.0\nplacement_width = 1800.0\nplacement_height = 1200.0\n[lockscreen_widgets.widget."lockscreen-login-box@eDP-1".settings]\nlayout = "regular"\nshow_media = true\n'
# shellcheck disable=SC2059 # the lines are the format
{ on_screen "$before" 1800 1200; printf "$nolock"; } >"$saved"; rm -f "$front"; scr_run
assert_true "an update from release 1.0's hanami too" grep -q look_fit_hanami_card_eDP_1 "$front"
assert_false "and forgets those" grep -q hanami_hello "$saved"
on_screen "$before" 1800 1200 | sed '0,/^cx .*/s//cx = 700.0/' >"$saved"; rm -f "$front"
assert_true "one you moved stays, and it says how to get the new ones" grep -q 'noctalia-preset hanami' <<<"$(scr_run 2>&1)"
assert_true "with everything else" grep -q 'cx = 700.0' "$saved"
assert_false "and no new parts" test -e "$front"
# shellcheck disable=SC2059
{ sed -n '/^\[desktop_widgets\]/,/^# The lock screen/p' "$hanami"; printf "$nolock"; } >"$saved"
assert_false "lock screen widgets you switched off stay off" python3 -I lib/look_widgets.py "$hanami" "$front" "$saved" "$tmp/none.toml"
# An update of a running Noctalia: it read the look before its palette was linked, so it reads all of it again.
rl="$tmp/rl"; mkdir -p "$rl/bin"; for t in pgrep systemctl; do printf '#!/usr/bin/env bash\nexit 0\n' >"$rl/bin/$t"; done
printf '#!/usr/bin/env bash\necho "$*" >>"%s/said"\n' "$rl" >"$rl/bin/noctalia"; chmod +x "$rl/bin/"*
# shellcheck disable=SC2016 # expanded by that bash
env HOME="$rl" PATH="$rl/bin:$PATH" bash -c 'source lib/common.sh; source lib/looks.sh; look_shared() { return 1; }; refresh_look "$HOME/.config" config/noctalia/presets/studio.toml'
assert_eq "msg config-reload" "$(cat "$rl/said")" "an update has a running Noctalia read the look again"
# The look changes in a later update: the saved parts are those of the version before.
mkdir -p "$scr/.config/noctalia-presets"; own="$scr/.config/noctalia-presets/hanami.toml"
cp "$hanami" "$own"; ln -sfn "$own" "$scr/.config/noctalia/30-preset.toml"
: >"$saved"; scr_run; sed -n '/^\[desktop_widgets\]/,$p' "$front" >"$saved"
sed -i 's/こんにちは/おはよう/' "$own"; scr_run
assert_true "a change in the look arrives" grep -q おはよう "$front"
assert_false "and the old widgets go" grep -q こんにちは "$saved"
echo '# mine' >>"$front"; scr_run
assert_true "once" grep -qx '# mine' "$front"
rm "$own"
# Switched off in the look as it is now: a new screen doesn't bring them back, although release 1.0's look had none.
ln -sfn "$PWD/$hanami" "$scr/.config/noctalia/30-preset.toml"; : >"$saved"; rm -f "$front"; scr_out eDP-1 1800 1200; scr_run
# shellcheck disable=SC2059 # the lines are the format
printf "$nolock" >"$saved"; scr_out DP-3 2560 1440
assert_true "lock screen widgets you switched off stay off with a new screen" grep -q 'noctalia-preset hanami' <<<"$(scr_run 2>&1)"
assert_true "and nothing of it is forgotten" grep -q 'enabled = false' "$saved"
# An update of mocha, which had no widgets at all: Noctalia's own "off" doesn't count as yours.
ln -sfn "$PWD/config/noctalia/presets/mocha.toml" "$scr/.config/noctalia/30-preset.toml"; rm -f "$front" "$scr"/.local/state/fedora-noctalia-setup/look-*
# shellcheck disable=SC2059
printf "$nolock" >"$saved"; scr_run
assert_true "an update from release 1.0's mocha brings its widgets" grep -q look_fit_mocha_hours_DP_3 "$front"
assert_false "and forgets the off" grep -q 'enabled = false' "$saved"
# mocha: the login field lies on the look's card ("# login = pill CX,CY WxH") and moves and grows with it.
mocha=config/noctalia/presets/mocha.toml
for size in "1920 1080" "2560 1440" "1440 2560" "3440 1440" "1280 800"; do
  # shellcheck disable=SC2086 # width and height
  { echo "DP-1 $size" | look_fit_toml "$mocha"; echo; echo "DP-1 $size" | look_lock_toml "$mocha" ""; } >"$tmp/w/mocha.toml"
  assert_eq ok "$(python3 -I -c '
import sys,tomllib
d=tomllib.load(open(sys.argv[1],"rb")); l=d["lockscreen_widgets"]; w=l["widget"]; e=d["desktop_widgets"]["widget"]
c=w["look_lock_fit_mocha_lock_card_DP_1"]; b=w["lockscreen-login-box@DP-1"]; k=c["box_width"]/600
near=lambda a,b:abs(a-b)<.2
box=lambda a:(a["cx"]-a["box_width"]/2,a["cy"]-a["box_height"]/2,a["cx"]+a["box_width"]/2,a["cy"]+a["box_height"]/2)
inside=lambda a,o:a[0]>=o[0] and a[1]>=o[1] and a[2]<=o[2] and a[3]<=o[3]
assert b["type"]=="login_box" and b["output"]=="DP-1" and near(b["cy"]-c["cy"],127*k) and near(b["box_width"],484*k), b
assert all(inside(box(x),box(c)) for x in w.values()), "card"
assert all(inside(box(x),(0,0,c["placement_width"],c["placement_height"])) for x in [*w.values(),*e.values()]), "screen"
assert l["widget_order"][-1]=="lockscreen-login-box@DP-1" and set(l["widget_order"])==set(w), l["widget_order"]
h,m,s=(e[f"look_fit_mocha_{n}_DP_1"] for n in ("hours","minutes","date"))
assert near(m["cy"]-h["cy"],204*k) and near(s["cy"]-m["cy"],160*k) and near(h["cx"],s["cx"]), "clock"
print("ok")' "$tmp/w/mocha.toml" 2>&1)" "on $size the card holds its parts and the hours stay on the minutes"
  if command -v noctalia >/dev/null; then
    # shellcheck disable=SC2016 # expanded by that bash
    assert_true "and Noctalia accepts it" bash -c '! noctalia config validate "$1" 2>&1 | grep -E "WARN|ERR"' _ "$tmp/w/mocha.toml"
  fi
done
# Every look made for the screen, on every shape of screen: nothing leaves it, what lies on or close to something keeps its
# distance to it, and what was apart doesn't run into each other.
for f in config/noctalia/presets/*.toml; do
  grep -qx '# fit = screen' "$f" || continue
  for size in "1920 1080" "2560 1440" "1440 2560" "1080 1920" "1800 1200" "3440 1440" "1280 800"; do
    # shellcheck disable=SC2086 # width and height
    { echo "DP-1 $size" | look_fit_toml "$f"; echo; echo "DP-1 $size" | look_lock_toml "$f" ""; } >"$tmp/w/any.toml"
    assert_eq ok "$(python3 -I -c '
import re,sys,tomllib
made,new=(tomllib.load(open(p,"rb")) for p in sys.argv[1:])
login=re.search(r"(?m)^# login = pill (\d+),(\d+) (\d+)x(\d+)$",open(sys.argv[1]).read())
edges=lambda a:(a["cx"]-a["box_width"]/2,a["cy"]-a["box_height"]/2,a["cx"]+a["box_width"]/2,a["cy"]+a["box_height"]/2)
def gap(a,b):
    a,b=edges(a),edges(b); return max(b[0]-a[2],a[0]-b[2],b[1]-a[3],a[1]-b[3])
bad=[]
for table,prefix in (("desktop_widgets","look_fit_"),("lockscreen_widgets","look_lock_fit_")):
    old=dict(made.get(table,{}).get("widget",{})); now=new.get(table,{}).get("widget",{})
    pairs={n:(w,now[prefix+n+"_DP_1"]) for n,w in old.items()}
    if login and table=="lockscreen_widgets":
        x,y,w,h=map(float,login.groups()); pairs["login"]=(dict(cx=x,cy=y,box_width=w,box_height=h),now["lockscreen-login-box@DP-1"])
    names=list(pairs)
    for i,n in enumerate(names):
        o,p=pairs[n]; e=edges(p); W,H=(next(iter(now.values()))[k] for k in ("placement_width","placement_height"))
        if e[0]<-.2 or e[1]<-.2 or e[2]>W+.2 or e[3]>H+.2: bad.append(n+" leaves the screen")
        for m in names[:i]:
            q,r=pairs[m]; k=p["box_width"]/o["box_width"]; g=gap(o,q)
            if 0<g<20 and abs(gap(p,r)-g*k)>.5: bad.append(f"{n} drifts from {m}")
            if g>=0 and gap(p,r)<-.2: bad.append(f"{n} runs into {m}")
print("ok" if not bad else bad)' "$f" "$tmp/w/any.toml" 2>&1 | tail -1)" "$(basename "$f" .toml) keeps its order on $size"
  done
done
# As Noctalia 5.8 saves mocha's parts: its compact login box is always 70 high.
sed 's/^box_height = 48.0$/box_height = 70.0/' "$tmp/w/mocha.toml" >"$tmp/w/saved.toml"
assert_true "the saved login box is another height" grep -qx 'box_height = 70.0' "$tmp/w/saved.toml"
assert_true "which isn't a change of yours" python3 -I lib/look_widgets.py "$mocha" "$tmp/w/mocha.toml" "$tmp/w/saved.toml"
sed 's/^box_width = 322.7$/box_width = 500.0/' "$tmp/w/saved.toml" >"$tmp/w/wide.toml"
assert_false "a wider one is" python3 -I lib/look_widgets.py "$mocha" "$tmp/w/mocha.toml" "$tmp/w/wide.toml"
# Noctalia's own login box under release 1.0's mocha: as Noctalia made it, moved, and restyled.
stock() { # shellcheck disable=SC2059 # the lines are the format
  printf "$nolock" | sed "$1" >"$tmp/w/stock.toml"; python3 -I lib/look_widgets.py "$mocha" "$tmp/none.toml" "$tmp/w/stock.toml" config/noctalia/presets-before/mocha.toml; }
assert_true "Noctalia's own login box may go in an update" stock ''
assert_false "one you moved stays" stock 's/^cy = .*/cy = 300.0/'
assert_false "one you made compact stays" stock 's/regular/compact/'
assert_false "one without media stays" stock 's/show_media = true/show_media = false/'
printf '# login = pill 960,599 484x72\n[lockscreen_widgets.widget.login]\ntype = "label"\ncx = 960.0\ncy = 200.0\n' >"$tmp/ownlogin.toml"
assert_eq 1 "$(echo 'DP-1 1920 1080' | look_lock_toml "$tmp/ownlogin.toml" "" | grep -c '^\[lockscreen_widgets.widget."lockscreen-login-box@DP-1"\]$')" "a look's own widget named login is not the login box"
printf '# login = pill 960 599\n' >"$tmp/badpill.toml"
assert_true "a place that can't be read gives the one at the bottom" grep -qx 'cy = 982.0' <<<"$(echo 'DP-1 1920 1080' | look_lock_toml "$tmp/badpill.toml" "")"
if command -v noctalia >/dev/null; then
  # shellcheck disable=SC2016 # expanded by that bash
  assert_true "Noctalia accepts the preset" bash -c '! noctalia config validate "$1" 2>&1 | grep -E "WARN|ERR"' _ "$mocha"
fi
# "# fit" for a look of your own: a widget without a size, turned or switched off.
printf '[desktop_widgets.widget.a]\ntype = "clock"\ncx = 100.0\ncy = 100.0\nbox_width = 900.0\nbox_height = 400.0\n[desktop_widgets.widget.b]\ntype = "label"\ncx = 1000.0\ncy = 600.0\nrotation = 0.5\nenabled = false\n' >"$tmp/own-fit.toml"
ownfit=$(echo 'DP-1 1920 1080' | look_fit_toml "$tmp/own-fit.toml" | sed -n '/look_fit_b_DP_1\]/,$p')
assert_false "a widget without a size gets no other's" grep -q '^box_' <<<"$ownfit"
assert_eq "enabled = false rotation = 0.5" "$(grep -E '^(rotation|enabled)' <<<"$ownfit" | sort | paste -sd' ')" "turned and switched off ones stay so"
# The installer's color preview reads the header.
for f in config/noctalia/presets/*.toml; do
  pal="config/noctalia/palettes/$(sed -n 's/^custom_palette *= *"\(.*\)"/\1/p' "$f").json"; [[ -f "$pal" ]] || continue
  mode=$(sed -n 's/^mode *= *"\(.*\)"/\1/p' "$f"); [[ "$mode" == light ]] || mode=dark
  assert_eq "$(jq -r ".$mode | .primary + \" \" + .secondary" "$pal" | tr 'A-F' 'a-f')" "$(look_header "$f" colors | cut -d' ' -f4,5 | tr 'A-F' 'a-f')" "$(basename "$f" .toml): the preview has the palette's colors"
done
# The small fonts: linked after Noctalia's start they show from the next login on.
mkdir -p "$tmp/fw/bin" "$tmp/fw/fonts/fedora-noctalia-setup"; : >"$tmp/fw/fonts/fedora-noctalia-setup/HanamiBlossom.ttf"
printf '#!/usr/bin/env bash\necho 1\n' >"$tmp/fw/bin/pgrep"; printf '#!/usr/bin/env bash\necho "   7200"\n' >"$tmp/fw/bin/ps"; chmod +x "$tmp/fw/bin/"*
touch -d '1 hour ago' "$tmp/fw/fonts/fedora-noctalia-setup/HanamiBlossom.ttf"
# shellcheck disable=SC2016 # expanded by that bash
assert_true "fonts newer than Noctalia's start wait for the next login" env PATH="$tmp/fw/bin:$PATH" bash -c 'source lib/common.sh; source lib/looks.sh; look_fonts_wait "$1" "$2"' _ "$tmp/fw" "$hanami"
touch -d '3 hours ago' "$tmp/fw/fonts/fedora-noctalia-setup/HanamiBlossom.ttf"
# shellcheck disable=SC2016 # expanded by that bash
assert_false "older ones don't" env PATH="$tmp/fw/bin:$PATH" bash -c 'source lib/common.sh; source lib/looks.sh; look_fonts_wait "$1" "$2"' _ "$tmp/fw" "$hanami"
# Two icon sets turned on by hand, one after the other: the games' launchers follow, off goes back to the start.
ic="$tmp/ic"; mkdir -p "$ic/bin" "$ic/.config/gtk-3.0" "$ic/.config/gtk-4.0" "$ic/.local/share/applications" "$ic/.local/share/icons/"{Hotaru,Hanami}/apps/128
echo 'gtk-icon-theme-name=Mine' | tee "$ic/.config/gtk-3.0/settings.ini" >"$ic/.config/gtk-4.0/settings.ini"; echo Mine >"$ic/theme"
mkdir -p "$ic/.local/share/"{hotaru,hanami}-icons; : >"$ic/.local/share/icons/Hotaru/apps/128/hotaru-wow.png"; : >"$ic/.local/share/icons/Hanami/apps/128/hanami-wow.png"
printf '[Desktop Entry]\nIcon=/games/wow.png\n' >"$ic/.local/share/applications/wow.desktop"
# shellcheck disable=SC2016 # expanded by the fake
printf '#!/usr/bin/env bash\nif [[ "$1" == get ]]; then echo "'"'"'$(cat "%s/theme")'"'"'"; else echo "$4" >"%s/theme"; fi\n' "$ic" "$ic" >"$ic/bin/gsettings"
printf '#!/usr/bin/env bash\nexit 0\n' | tee "$ic/bin/kwriteconfig6" >"$ic/bin/dbus-send"; chmod +x "$ic/bin/"*
icons_do() { env HOME="$ic" PATH="$ic/bin:$PATH" bin/look-icons "$@" >/dev/null; }
wow() { sed -n 's/^Icon=//p' "$ic/.local/share/applications/wow.desktop"; }
icons_do Hotaru on; assert_eq "Hotaru hotaru-wow" "$(cat "$ic/theme") $(wow)" "a set turned on takes the games' launchers along"
icons_do Hanami on; assert_eq "Hanami hanami-wow" "$(cat "$ic/theme") $(wow)" "the next set does too"
icons_do Hanami off; assert_eq "Mine /games/wow.png" "$(cat "$ic/theme") $(wow)" "off brings back what was there before both"
icons_do Hotaru on; icons_do Hotaru launchers-off
assert_eq "/games/wow.png" "$(wow)" "a look with other icons gives the launchers back"
# Widgets on a card with a color of its own can't take theirs from the palette: it changes in light mode.
for f in config/noctalia/presets/*.toml; do
  assert_eq "" "$(python3 -I - "$f" <<'EOF'
import sys, tomllib
w = tomllib.load(open(sys.argv[1], "rb")).get("desktop_widgets", {}).get("widget", {})
cards = [v for v in w.values() if v["type"] == "sticker" and v["settings"]["image_path"].endswith("-card.svg")]
for name, v in w.items():
    on = any(abs(v["cx"] - c["cx"]) <= c["box_width"] / 2 and abs(v["cy"] - c["cy"]) <= c["box_height"] / 2 for c in cards)
    if on and v not in cards and v["settings"].get("color") in ("on_surface", "primary"): print(name)
EOF
)" "$(basename "$f" .toml): what lies on a drawn card has a color of its own"
done
# The pictures and small fonts looks show.
art="$tmp/art"; mkdir -p "$art/cfg" "$art/data"; link_art "$art/cfg" "$art/data"
assert_true "the pictures are linked" test -f "$art/cfg/noctalia/art/hanami/blossom.svg"
assert_true "the fonts too" test -f "$art/data/fonts/fedora-noctalia-setup/HanamiBlossom.ttf"
while read -r f; do
  assert_true "$f is there" test -f "config/noctalia/$f"
done < <(grep -oh 'art/[a-z]*/[a-z-]*\.svg' config/noctalia/presets/*.toml | sort -u)
rm "$art/cfg/noctalia/art/hanami"; mkdir "$art/cfg/noctalia/art/hanami"; link_art "$art/cfg" "$art/data"
assert_false "a folder of yours stays" test -L "$art/cfg/noctalia/art/hanami"
assert_eq "Hanami-pointer" "$(look_header "$hanami" cursor)" "hanami has a pointer"
for l in hotaru hanami mocha hearth golden-hour glass graphite; do
  assert_true "$l's icons can be made" test -n "${LOOK_OWN_ICONS[$(look_header "config/noctalia/presets/$l.toml" icons)]}"
  assert_true "$l's sounds are there" test -f "config/noctalia/sounds/$(sed -n 's/^sound_theme *= *"\(.*\)"/\1/p' "config/noctalia/presets/$l.toml")/stereo/message-new-instant.oga"
  assert_true "$l's pointer can be drawn" grep -qw "$(look_header "config/noctalia/presets/$l.toml" cursor)" <<<"$LOOK_OWN_CURSORS"
done
finish
