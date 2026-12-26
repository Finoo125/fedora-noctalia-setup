# shellcheck shell=bash
# Per-user configuration: config layering, Umbriel config, wallpapers, GTK/Qt/KDE settings.

WALL_DIR="$HOME/Pictures/Wallpapers"
UMBRIEL_SCRIPTS=(desks)

# umbriel_stub REPO [CURSOR] -> ~/.config/umbriel/config.toml (written once, then it's yours). Umbriel applies the
# included defaults first and this file last, so whatever is set here wins.
umbriel_stub() {
  cat <<EOF
# Your Umbriel config. fedora-noctalia-setup created it once and never overwrites it.
# The defaults live in $1/config/umbriel/defaults.toml and update with the \`update\` command.
# Tables merge key by key; a list you set here (like general.autostart) replaces the default list.

[include]
files = ["$1/config/umbriel/defaults.toml"]

[include.optional]
files = ["monitors.toml", "noctalia.toml"]

# Your own changes go below this line.
EOF
  if [[ -n "${2:-}" ]]; then printf '\n[input.cursor]\ntheme = "%s"\n' "$2"; fi
}

# hypr_stub REPO -> ~/.config/hypr/hyprland.lua (written once, then it's yours).
hypr_stub() {
  cat <<EOF
-- Your Hyprland config. fedora-noctalia-setup created it once and never overwrites it.
-- The defaults live in $1/config/hypr and update with the \`update\` command.
require("$1/config/hypr/main.lua")("$1")

-- Colors from Noctalia's hyprland template (noctalia.lua, written once Noctalia runs).
pcall(function() require("noctalia").apply_theme() end)

-- Your own changes go below this line.
EOF
}

# niri_stub REPO LAYOUT VARIANT -> ~/.config/niri/config.kdl (written once, then it's yours). Settings below the
# includes win over them.
niri_stub() {
  cat <<EOF
// Your niri config. fedora-noctalia-setup created it once and never overwrites it.
// The defaults live in $1/config/niri/defaults.kdl and update with the \`update\` command.
include "$1/config/niri/defaults.kdl"
// Colors from Noctalia's niri template, written once Noctalia runs.
include optional=true "noctalia.kdl"

// The system keyboard layout when this file was written (localectl).
input {
    keyboard {
        xkb {
            layout "$2"
            variant "$3"
        }
    }
}

// Your own changes go below this line.
EOF
}

# compositor_desktops -> the chosen compositors' desktop names in lower case, as their sessions set
# XDG_CURRENT_DESKTOP (Umbriel, Hyprland, niri) and as their portal and mimeapps files are named.
compositor_desktops() {
  local id
  for id in umbriel hyprland niri; do if item_on "$id"; then echo "$id"; fi; done
  return 0
}

# setup_compositors CONFIG_DIR: the configs of the chosen compositors, each written once.
setup_compositors() {
  local layout variant hypr="$1/hypr/hyprland.lua"
  layout=$(keyboard_layout "$XKB_CONF") variant=$(xkb_option "$XKB_CONF" Variant)
  if item_on umbriel; then
    copy_once "$REPO_DIR/config/xdg-desktop-portal/umbriel-portals.conf" "$1/xdg-desktop-portal/umbriel-portals.conf"
    write_once "$1/umbriel/config.toml" "$(umbriel_stub "$REPO_DIR")"
    link_umbriel_scripts "$REPO_DIR" "$1"
  fi
  if item_on hyprland; then
    # fedora-hyprland's own stub becomes this repo's; your additions stay in the backup.
    if grep -qs '/fedora-hyprland/config/hypr/main.lua' "$hypr"; then mv "$hypr" "$hypr.fedora-hyprland"; fi
    write_once "$hypr" "$(hypr_stub "$REPO_DIR")"
    copy_once "$REPO_DIR/config/uwsm/env" "$1/uwsm/env"
    copy_once "$REPO_DIR/config/xdg-desktop-portal/hyprland-portals.conf" "$1/xdg-desktop-portal/hyprland-portals.conf"
  fi
  if item_on niri; then
    write_once "$1/niri/config.kdl" "$(niri_stub "$REPO_DIR" "$layout" "$variant")"
    copy_once "$REPO_DIR/config/xdg-desktop-portal/niri-portals.conf" "$1/xdg-desktop-portal/niri-portals.conf"
  fi
}

# toml_value FILE SECTION KEY -> the quoted string value of KEY in [SECTION], empty when missing.
toml_value() {
  [[ -f "$1" ]] || return 0
  awk -v sec="[$2]" -v key="$3" '
    /^[[:space:]]*\[/ { insec = ($1 == sec) }
    insec && $1 == key && $2 == "=" { v = $3; gsub(/"/, "", v); print v; exit }' "$1"
}

# link_umbriel_scripts REPO CONFIG_DIR: ~/.config/umbriel/scripts/* point into the repo, so `update` updates them.
# A script you changed yourself (not a link, different content) stays.
link_umbriel_scripts() {
  local name src dest
  mkdir -p "$2/umbriel/scripts"
  for name in "${UMBRIEL_SCRIPTS[@]}"; do
    src="$1/config/umbriel/scripts/$name" dest="$2/umbriel/scripts/$name"
    if [[ -e "$dest" && ! -L "$dest" ]] && ! cmp -s "$src" "$dest"; then
      warn "Keeping your own $dest; the repo's version is $src."
      continue
    fi
    ln -sfn "$src" "$dest"
  done
  # Umbriel's keybinding overview titles a section by program name: "Open" reads better than "Open-default".
  [[ -e "$2/umbriel/scripts/open" && ! -L "$2/umbriel/scripts/open" ]] || ln -sfn "$1/bin/open-default" "$2/umbriel/scripts/open"
  # Links to scripts that were renamed or dropped (dock.sh, desks.sh) would point nowhere.
  for dest in "$2"/umbriel/scripts/*; do
    if [[ -L "$dest" && ! -e "$dest" ]]; then rm -f "$dest"; fi
  done
}

# noctalia_local_toml WALLPAPER DIR -> per-user values Noctalia needs as absolute paths.
# The picker folder is pinned because XDG's Pictures folder is localized (e.g. ~/Bilder on a German system).
noctalia_local_toml() {
  cat <<EOF
# Written by fedora-noctalia-setup on every install.sh run. The Settings GUI overrides it.
[wallpaper]
directory = "$2"

[wallpaper.default]
path = "$1"
EOF
}

# kde_settings CURSOR SIZE [HOST] -> tab-separated "FILE GROUP KEY VALUE" lines for kwriteconfig6: the same look in KDE
# apps and in the Plasma fallback. ColorScheme is "noctalia" in lower case, the name Noctalia's template writes; a
# differently spelled copy would stop following theme changes. KWallet stays on when Plasma was the machine's own
# desktop (HOST=plasma): its passwords live there.
kde_settings() {
  printf '%s\t%s\t%s\t%s\n' \
    kdeglobals General ColorScheme noctalia \
    kdeglobals General font "Noto Sans,11" \
    kdeglobals General fixed "JetBrains Mono,11" \
    kdeglobals Icons Theme Papirus-Dark \
    kdeglobals KDE widgetStyle Breeze \
    kdeglobals KDE SingleClick false \
    kcminputrc Mouse cursorTheme "$1" \
    kcminputrc Mouse cursorSize "$2"
  if [[ "${3:-}" != plasma ]]; then
    printf '%s\t%s\t%s\t%s\n' kwalletrc Wallet Enabled false kwalletrc Wallet "First Use" false
  fi
}

# Applied once, like set_desktop_settings: later changes in Plasma's System Settings stay. KWallet stays off, so
# gnome-keyring is the only keyring in both sessions. The cursor is the one the Umbriel session uses.
set_kde_settings() {
  local marker="$STATE_DIR/kde-settings-applied" conf="$HOME/.config/umbriel/config.toml" file group key value cursor
  [[ -f "$marker" ]] && return 0
  # Next to another desktop its KDE settings stay, unless the look is shared.
  look_shared || return 0
  have kwriteconfig6 || { warn "kwriteconfig6 is missing, so KDE apps keep their default look."; return 0; }
  cursor=$(toml_value "$conf" input.cursor theme)
  while IFS=$'\t' read -r file group key value; do
    kwriteconfig6 --file "$file" --group "$group" --key "$key" "$value"
  done < <(kde_settings "${cursor:-Classic-pointer}" 32 "${HOST_DESKTOP:-}")
  mkdir -p "$STATE_DIR"
  : >"$marker"
}

# preset_wallpaper FILE -> the wallpaper a preset names on its "# wallpaper = PATH" line, ~ expanded.
preset_wallpaper() {
  local path
  path=$(sed -n 's/^# wallpaper = //p' "$1" 2>/dev/null | head -1)
  [[ -n "$path" ]] && echo "${path/#\~/$HOME}"
}

# apply_preset NAME: the look chosen in the TUI ("off" = none). In a running Noctalia, noctalia-preset switches it
# live; otherwise (first install) the link, the window style and the icons are set and the preset's wallpaper
# becomes the default.
apply_preset() {
  local active="$HOME/.config/noctalia/30-preset.toml" file="$REPO_DIR/config/noctalia/presets/$1.toml"
  if pgrep -x noctalia >/dev/null 2>&1; then
    "$REPO_DIR/bin/noctalia-preset" "$1" >/dev/null || warn "Could not switch the look to $1."
    return 0
  fi
  forget_look_widgets "$HOME/.local/state/noctalia/settings.toml" "$REPO_DIR/config/noctalia/presets" \
    "$HOME/.config/noctalia-presets" || true
  if [[ "$1" == off ]]; then
    rm -f "$active"
    write_look_files "$HOME/.config"
    write_look_front "$HOME/.config" "$STATE_DIR"
    apply_look_timer "$HOME/.config"
    if look_shared; then apply_look_desktop "" || warn "Could not set the icon theme."; fi
    return 0
  fi
  [[ -f "$file" ]] || { warn "There is no look named $1."; return 0; }
  "$REPO_DIR/bin/noctalia-preset" fetch "$1" || warn "The wallpaper of $1 isn't there yet; noctalia-preset $1 gets it later."
  mkdir -p "$(dirname "$active")"
  ln -sfn "$file" "$active"
  write_look_files "$HOME/.config" "$file"
  write_look_front "$HOME/.config" "$STATE_DIR" "$file"
  apply_look_timer "$HOME/.config"
  if look_shared; then apply_look_desktop "$file" || warn "Could not set the icon theme of $1."; fi
}

# move_renamed_look LINK: a look that was renamed or replaced in an update moves to its successor (LOOK_RENAMED).
move_renamed_look() {
  local old new
  [[ -L "$1" && ! -e "$1" ]] || return 0
  old=$(basename "$(readlink "$1")" .toml)
  new=$(look_renamed "$old") || return 0
  [[ -f "$REPO_DIR/config/noctalia/presets/$new.toml" ]] || return 0
  ln -sfn "$REPO_DIR/config/noctalia/presets/$new.toml" "$1"
  # Noctalia saved the old look's desktop widgets; without them the new look's show.
  forget_look_widgets "$HOME/.local/state/noctalia/settings.toml" "$REPO_DIR/config/noctalia/presets" \
    "$HOME/.config/noctalia-presets" || true
  # Its wallpaper follows once Noctalia runs (noctalia-preset screens).
  mkdir -p "$STATE_DIR" && echo "$old" >"$STATE_DIR/look-moved"
  warn "The look $old is gone; you have $new now. Pick another with noctalia-preset NAME."
}

# app_desktop ID -> the desktop file name of a catalog app: a Flatpak's id, else the shortest .desktop file its first
# package installs (kitty ships kitty.desktop and kitty-open.desktop).
app_desktop() {
  local pkg=${CAT_PACKAGES[$1]%% *}
  if [[ "${CAT_SOURCE[$1]}" == flatpak ]]; then echo "$pkg.desktop"; return 0; fi
  rpm -ql "$pkg" 2>/dev/null | grep -E '^/usr/share/applications/[^/]+\.desktop$' | xargs -r -n1 basename |
    awk '{ print length, $0 }' | sort -n | head -1 | cut -d' ' -f2- || true # none: the caller says so
}

# apply_default_apps: the defaults chosen in the TUI become the system's: the terminal for xdg-terminal-exec
# (Super+Return), the browser, the file manager for folders and the editor for text files (Super+W, E, T).
apply_default_apps() {
  local role id desktop name
  for role in terminal browser files editor; do
    id=$(default_for "$role")
    [[ -n "$id" ]] || continue
    # Next to another desktop only the defaults you picked change; its own stay.
    default_changed "$role" || continue
    desktop=$(app_desktop "$id")
    if [[ -z "$desktop" ]]; then warn "No app entry found for ${CAT_LABEL[$id]}, so it isn't the default $role."; continue; fi
    case "$role" in
      terminal) printf '%s\n' "$desktop" >"$HOME/.config/xdg-terminals.list" ;;
      browser) xdg-settings set default-web-browser "$desktop" || warn "Could not make ${CAT_LABEL[$id]} the default browser." ;;
      files) xdg-mime default "$desktop" inode/directory || warn "Could not make ${CAT_LABEL[$id]} the default file manager." ;;
      editor) xdg-mime default "$desktop" text/plain || warn "Could not make ${CAT_LABEL[$id]} the default editor." ;;
    esac
    # Next to another desktop our compositors read their own list first (user_config_files); the pick goes there too.
    if alongside && [[ "$role" != terminal ]]; then
      for name in $(compositor_desktops); do
        # shellcheck disable=SC2046 # a list of types
        set_mime_defaults "$HOME/.config/$name-mimeapps.list" "$desktop" $(role_mime_types "$role")
      done
    fi
  done
}

# role_mime_types ROLE -> the file types a default app stands for (the browser's as in config/mimeapps.list).
role_mime_types() {
  case "$1" in
    browser) echo text/html x-scheme-handler/http x-scheme-handler/https ;;
    files) echo inode/directory ;;
    editor) echo text/plain ;;
  esac
}

# set_mime_defaults FILE DESKTOP MIME...: MIME=DESKTOP in FILE's [Default Applications]; the other lines stay.
set_mime_defaults() {
  local file=$1 desktop=$2 mime
  shift 2
  mkdir -p "$(dirname "$file")"
  [[ -f "$file" ]] || printf '[Default Applications]\n' >"$file"
  for mime in "$@"; do
    awk -v m="$mime" -v d="$desktop" '
      /^\[/ { if (sec && !done) { print m "=" d; done = 1 } sec = ($0 == "[Default Applications]") }
      sec && index($0, m "=") == 1 { if (!done) print m "=" d; done = 1; next }
      { print }
      END { if (!done) { if (!sec) print "[Default Applications]"; print m "=" d } }' "$file" >"$file.new"
    mv "$file.new" "$file"
  done
}

# user_config_files -> "SOURCE DEST" lines (in config/ and ~/.config) that setup_user copies once. Next to another
# desktop: GTK's settings.ini only when the look is shared (that desktop's GTK apps read it too), the default apps only
# for our compositors' sessions (there NAME-mimeapps.list comes before mimeapps.list), and no kde-portals.conf (it
# moves Plasma's passwords from KWallet to gnome-keyring; it is meant for the Plasma fallback).
user_config_files() {
  local name
  printf '%s %s\n' ghostty/config ghostty/config kitty/kitty.conf kitty/kitty.conf
  if look_shared; then printf '%s %s\n' gtk-3.0/settings.ini gtk-3.0/settings.ini gtk-4.0/settings.ini gtk-4.0/settings.ini; fi
  if alongside; then
    for name in $(compositor_desktops); do echo "mimeapps.list $name-mimeapps.list"; done
  else
    printf '%s %s\n' mimeapps.list mimeapps.list xdg-desktop-portal/kde-portals.conf xdg-desktop-portal/kde-portals.conf
  fi
}

wallpaper_urls() { grep -vE '^[[:space:]]*(#|$)' "$1"; }
default_wallpaper() { echo "$2/$(basename "$(wallpaper_urls "$1" | head -1)")"; }

# start_wallpaper LIST DIR CONFIG_DIR -> the wallpaper Noctalia shows until you pick one: that of the look just chosen, else
# (an update) of the look you have, downloaded if it isn't there. Without a look, or when it can't be had, the list's first.
start_wallpaper() {
  local look="" name wall
  if [[ -n "${PRESET_CHOICE:-}" ]]; then
    look="$REPO_DIR/config/noctalia/presets/$PRESET_CHOICE.toml" # "off" has no file
  elif [[ -L "$3/noctalia/30-preset.toml" ]]; then
    look=$(readlink "$3/noctalia/30-preset.toml")
    if [[ ! -e "$look" ]] && name=$(look_renamed "$(basename "$look" .toml)"); then look="$REPO_DIR/config/noctalia/presets/$name.toml"; fi
  fi
  if [[ -f "$look" ]] && wall=$(preset_wallpaper "$look"); then
    name=$(basename "$look" .toml)
    [[ -s "$wall" ]] || "$REPO_DIR/bin/noctalia-preset" fetch "$name" >&2 || true
    if [[ -e "$wall" ]]; then echo "$wall"; return 0; fi
  fi
  default_wallpaper "$1" "$2"
}

# download_wallpapers LIST DIR: fetch missing wallpapers; a failed download warns and continues.
download_wallpapers() {
  local url file
  mkdir -p "$2"
  while read -r url; do
    file="$2/$(basename "$url")"
    [[ -f "$file" ]] && continue
    if curl -fsSL --retry 2 -o "$file.part" "$url"; then
      mv "$file.part" "$file"
    else
      rm -f "$file.part"
      warn "Could not download wallpaper $url"
    fi
  done < <(wallpaper_urls "$1")
}

# Applied once: later runs (every `update`) keep what the user changed in Noctalia.
set_desktop_settings() {
  local marker="$STATE_DIR/desktop-settings-applied" settings='
    gsettings set org.gnome.desktop.interface color-scheme prefer-dark
    gsettings set org.gnome.desktop.interface gtk-theme adw-gtk3-dark
    gsettings set org.gnome.desktop.interface icon-theme Papirus-Dark
    gsettings set org.gnome.desktop.interface font-name "Noto Sans 11"
    gsettings set org.gnome.desktop.interface document-font-name "Noto Sans 11"
    gsettings set org.gnome.desktop.interface monospace-font-name "JetBrains Mono 11"
    gsettings set org.gnome.desktop.interface cursor-theme Classic-pointer
    gsettings set org.gnome.desktop.interface cursor-size 32'
  [[ -f "$marker" ]] && return 0
  # Next to another desktop (GNOME reads the same settings) they stay, unless the look is shared.
  look_shared || return 0
  if [[ -n "${DBUS_SESSION_BUS_ADDRESS:-}" ]]; then
    sh -c "$settings"
  else
    dbus-run-session -- sh -c "$settings" # from a TTY there is no session bus yet
  fi
  mkdir -p "$STATE_DIR"
  : >"$marker"
}

setup_user() {
  local src dest wall look list="$REPO_DIR/config/wallpapers.txt"
  xdg-user-dirs-update
  mkdir -p "$HOME/.config/noctalia"
  ln -sfn "$REPO_DIR/config/noctalia/00-fedora-noctalia.toml" "$HOME/.config/noctalia/00-fedora-noctalia.toml"
  migrate_from_fedora_hyprland "$HOME/.config"
  while read -r src dest; do copy_once "$REPO_DIR/config/$src" "$HOME/.config/$dest"; done < <(user_config_files)
  setup_compositors "$HOME/.config"
  write_keybinds "$HOME/.config"
  # The layout chosen on the installer's Monitors page; then each compositor's monitor file.
  if [[ -n "${SAVE_MONITORS:-}" ]]; then mon_save; fi
  write_monitors "$HOME/.config" ${SAVE_MONITORS:+saved}
  # Noctalia's btop template only switches the theme in an existing btop.conf; btop fills in the rest itself.
  write_once "$HOME/.config/btop/btop.conf" 'color_theme = "noctalia"'
  download_wallpapers "$list" "$WALL_DIR"
  wall=$(start_wallpaper "$list" "$WALL_DIR" "$HOME/.config")
  {
    noctalia_local_toml "$wall" "$WALL_DIR"
    noctalia_templates_toml "$REPO_DIR/config/noctalia/00-fedora-noctalia.toml"
  } >"$HOME/.config/noctalia/10-fedora-noctalia-local.toml"
  set_desktop_settings
  set_kde_settings
  # Dolphin's "Open with" list and the KDE apps' file associations come from this cache.
  XDG_MENU_PREFIX=plasma- kbuildsycoca6 >/dev/null 2>&1 || warn "kbuildsycoca6 failed, so Dolphin's \"Open with\" may stay empty until you log in again."
  # Native host for the Pywalfox extension, so Firefox follows Noctalia's colors.
  noctalia firefox-theme install >/dev/null || warn "Could not set up Firefox theming (noctalia firefox-theme install)."
  # Noctalia writes to ~/.mozilla; Firefox 147+ reads ~/.config/mozilla on new installs.
  mkdir -p "$HOME/.config/mozilla/native-messaging-hosts"
  ln -sfn "$HOME/.mozilla/native-messaging-hosts/pywalfox.json" "$HOME/.config/mozilla/native-messaging-hosts/pywalfox.json"
  mkdir -p "$HOME/.local/bin"
  ln -sfn "$REPO_DIR/bin/update" "$HOME/.local/bin/update"
  ln -sfn "$REPO_DIR/bin/noctalia-preset" "$HOME/.local/bin/noctalia-preset"
  ln -sfn "$REPO_DIR/bin/keybinds" "$HOME/.local/bin/keybinds"
  ln -sfn "$REPO_DIR/bin/monitors" "$HOME/.local/bin/monitors"
  # The palettes the looks name; a look renamed in an update moves to its successor, one removed would leave a
  # broken link in Noctalia's config.
  link_palettes "$HOME/.config"
  link_sounds "${XDG_DATA_HOME:-$HOME/.local/share}"
  link_art "$HOME/.config" "${XDG_DATA_HOME:-$HOME/.local/share}"
  move_renamed_look "$HOME/.config/noctalia/30-preset.toml"
  if [[ -L "$HOME/.config/noctalia/30-preset.toml" && ! -e "$HOME/.config/noctalia/30-preset.toml" ]]; then
    rm -f "$HOME/.config/noctalia/30-preset.toml"
    warn "Your look was removed in this update; pick another with noctalia-preset."
  fi
  # The compositors' defaults leave the window style to the look, so its files are always written (on every update
  # too, for a compositor added later).
  write_look_files "$HOME/.config" "$(readlink -e "$HOME/.config/noctalia/30-preset.toml" || true)"
  look=$(readlink -e "$HOME/.config/noctalia/30-preset.toml" || true)
  if [[ -n "${PRESET_CHOICE:-}" ]]; then
    apply_preset "$PRESET_CHOICE"
  elif [[ -n "$look" ]]; then
    refresh_look "$HOME/.config" "$look" || warn "Could not bring your look up to date; noctalia-preset $(basename "$look" .toml) does it."
  fi
  # Apps installed since get their square in the look's icons.
  if look_shared; then
    look=$(readlink -e "$HOME/.config/noctalia/30-preset.toml" || true)
    update_look_icons "$look" ||
      warn "Could not update the look's icons. Try again with: noctalia-preset $(basename "$look" .toml)"
  fi
  if [[ -n "${APPLY_DEFAULTS:-}" ]]; then apply_default_apps; fi
}

# migrate_from_fedora_hyprland CONFIG_DIR: once, moves a fedora-hyprland machine over. Only what fedora-hyprland (or
# the Umbriel trial next to it) created is touched; ~/.config/hypr and ~/.config/uwsm stay for reference.
migrate_from_fedora_hyprland() {
  local marker="$STATE_DIR/fedora-hyprland-migrated" noctalia="$1/noctalia" umbriel="$1/umbriel/config.toml"
  local preset cursor
  [[ -f "$marker" ]] && return 0
  # Noctalia layers: fedora-hyprland's defaults would compete with ours (its template list still has "hyprland").
  if [[ -L "$noctalia/00-fedora-hyprland.toml" ]]; then rm -f "$noctalia/00-fedora-hyprland.toml"; fi
  rm -f "$noctalia/10-fedora-hyprland-local.toml"
  if grep -qs 'not part of fedora-hyprland' "$noctalia/20-umbriel.toml"; then rm -f "$noctalia/20-umbriel.toml"; fi
  # The active look keeps its name, now from this repo's presets.
  preset=$(readlink "$noctalia/30-preset.toml" 2>/dev/null || true)
  if [[ "$preset" == */fedora-hyprland/config/noctalia/presets/*.toml ]]; then
    ln -sfn "$REPO_DIR/config/noctalia/presets/$(basename "$preset")" "$noctalia/30-preset.toml"
  fi
  # The trial's full Umbriel config becomes the layered one; your cursor comes along, the old file stays as a backup.
  if grep -qs 'translated from the fedora-hyprland Hyprland setup' "$umbriel"; then
    cursor=$(toml_value "$umbriel" input.cursor theme)
    mv "$umbriel" "$umbriel.fedora-hyprland"
    umbriel_stub "$REPO_DIR" "$cursor" >"$umbriel"
  fi
  # Passwords stay in gnome-keyring (the trial's portal file pointed Flatpaks at KWallet).
  if [[ -f "$1/xdg-desktop-portal/umbriel-portals.conf" ]]; then
    sed -i 's/^org\.freedesktop\.impl\.portal\.Secret=kwallet$/org.freedesktop.impl.portal.Secret=gnome-keyring/' \
      "$1/xdg-desktop-portal/umbriel-portals.conf"
  fi
  rm -f "$1/environment.d/60-fedora-hyprland-gpu.conf"
  mkdir -p "$STATE_DIR"
  : >"$marker"
}
