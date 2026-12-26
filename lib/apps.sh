# shellcheck shell=bash
# Apps that don't come from dnf or Flathub.

ARTCRAFT_REPO="storytold/craft-launcher" # official; github.com/craft-launcher/craft-launcher is a lookalike
ARTCRAFT_APPIMAGE="$HOME/Applications/ArtCraft-Launcher.AppImage"
TOOLBOX_DIR="$HOME/.local/share/JetBrains/Toolbox"
NERD_FONT_DIR="$HOME/.local/share/fonts/JetBrainsMonoNerd" # Fedora packages no Nerd Fonts
CURSOR_REPO="https://github.com/Finoo125/Classic-pointer-cursors.git"
CURSOR_TAG="v1.0" # bump to update the cursors
CURSOR_THEMES=(Classic-pointer Classic-pointer-dark)
ICON_THEME_REPO="https://github.com/vinceliuice/Colloid-icon-theme.git"
ICON_THEME_TAG="2026-08-10" # bump to update the Colloid icons
ICON_DIR="$HOME/.local/share/icons"
# Marcellus (SIL Open Font License), hotaru's clock font; Fedora only has it inside TeX Live. Pinned to a commit.
MARCELLUS_URL="https://raw.githubusercontent.com/google/fonts/90abd17b4f97671435798b6147b698aa9087612f/ofl/marcellus/Marcellus-Regular.ttf"
MARCELLUS_SHA256="1cf0cd10b17d35e852729962cc1ffaffed94514895972458345e2df34abb2f81"
MARCELLUS_FILE="$HOME/.local/share/fonts/Marcellus/Marcellus-Regular.ttf"

# sha256_ok FILE SUMS_FILE -> 0 when FILE's sha256 is listed for its basename in SUMS_FILE.
sha256_ok() {
  local want got
  want=$(awk -v n="$(basename "$1")" '$2 == n || $2 == "*"n {print $1}' "$2")
  [[ -n "$want" ]] || return 1
  got=$(sha256sum "$1" | cut -d' ' -f1)
  [[ "$got" == "$want" ]]
}

# write_desktop_entry ID NAME EXEC ICON CATEGORIES -> ~/.local/share/applications/ID.desktop
write_desktop_entry() {
  mkdir -p "$HOME/.local/share/applications"
  cat >"$HOME/.local/share/applications/$1.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=$2
Exec=$3
Icon=$4
Categories=$5
Terminal=false
EOF
}

install_jetbrains_toolbox() {
  local url tmp
  [[ -x "$TOOLBOX_DIR/bin/jetbrains-toolbox" ]] && return 0
  url=$(curl -fsSL 'https://data.services.jetbrains.com/products/releases?code=TBA&latest=true&type=release' |
    jq -r '.TBA[0].downloads.linux.link')
  tmp=$(mktemp -d)
  curl -fsSL "$url" | tar -xz -C "$tmp" --strip-components=1
  # Toolbox 2.x lives in ~/.local/share/JetBrains/Toolbox/bin and updates itself there.
  mkdir -p "$TOOLBOX_DIR"
  cp -R "$tmp"/. "$TOOLBOX_DIR"/
  rm -rf "$tmp"
  write_desktop_entry jetbrains-toolbox "JetBrains Toolbox" "$TOOLBOX_DIR/bin/jetbrains-toolbox" \
    "$TOOLBOX_DIR/bin/toolbox-tray-color.png" "Development;"
}

install_claude_code() {
  have claude && return 0
  [[ -x "$HOME/.local/bin/claude" ]] && return 0
  curl -fsSL https://claude.ai/install.sh | bash
}

# install_nerd_font: JetBrains Mono Nerd Font (prompt and eza/yazi icons) from the official release, checksum-verified.
install_nerd_font() {
  local json font_url sums_url tmp
  [[ -d "$NERD_FONT_DIR" ]] && return 0
  json=$(curl -fsSL https://api.github.com/repos/ryanoasis/nerd-fonts/releases/latest)
  font_url=$(jq -r '.assets[] | select(.name == "JetBrainsMono.tar.xz") | .browser_download_url' <<<"$json")
  sums_url=$(jq -r '.assets[] | select(.name == "SHA-256.txt") | .browser_download_url' <<<"$json")
  if [[ -z "$font_url" || -z "$sums_url" ]]; then warn "Nerd Fonts release has no JetBrainsMono archive."; return 1; fi
  tmp=$(mktemp -d)
  curl -fsSL -o "$tmp/JetBrainsMono.tar.xz" "$font_url"
  curl -fsSL -o "$tmp/SHA-256.txt" "$sums_url"
  if ! sha256_ok "$tmp/JetBrainsMono.tar.xz" "$tmp/SHA-256.txt"; then
    warn "Nerd Font download failed its checksum check, so it was not installed."
    rm -rf "$tmp"
    return 1
  fi
  mkdir -p "$NERD_FONT_DIR"
  # A half-unpacked font would count as installed next time.
  if ! tar -xJf "$tmp/JetBrainsMono.tar.xz" -C "$NERD_FONT_DIR" --wildcards '*.ttf'; then
    rm -rf "$NERD_FONT_DIR" "$tmp"
    return 1
  fi
  rm -rf "$tmp"
  fc-cache -f "$NERD_FONT_DIR" >/dev/null
}

# install_cursors: the Classic Pointer cursors (light is the default, dark is selectable) from a pinned tag.
install_cursors() {
  local tmp theme
  [[ -d "$ICON_DIR/${CURSOR_THEMES[0]}/cursors" && -d "$ICON_DIR/${CURSOR_THEMES[1]}/cursors" ]] && return 0
  tmp=$(mktemp -d)
  if ! git clone -q -c advice.detachedHead=false --depth 1 --branch "$CURSOR_TAG" "$CURSOR_REPO" "$tmp/src"; then
    warn "Could not download the Classic Pointer cursors, so the default cursor is used."
    rm -rf "$tmp"
    return 0
  fi
  mkdir -p "$ICON_DIR"
  for theme in "${CURSOR_THEMES[@]}"; do
    rm -rf "${ICON_DIR:?}/$theme"
    cp -R "$tmp/src/themes/$theme" "$ICON_DIR/$theme"
  done
  rm -rf "$tmp"
}

# install_icon_theme: the Colloid icons (what the looks' own sets are made from: Colloid, Colloid-Light and Colloid-Dark) from a pinned tag, made
# by their own install script into ~/.local/share/icons, no root. A stamp names the tag, so bumping it updates them.
install_icon_theme() {
  local tmp stamp="$ICON_DIR/Colloid-Dark/.fedora-noctalia-setup-tag"
  [[ "$(cat "$stamp" 2>/dev/null)" == "$ICON_THEME_TAG" ]] && return 0
  tmp=$(mktemp -d)
  if ! git clone -q -c advice.detachedHead=false --depth 1 --branch "$ICON_THEME_TAG" "$ICON_THEME_REPO" "$tmp/src"; then
    warn "Could not download the Colloid icons; looks that use them show Papirus instead."
    rm -rf "$tmp"
    return 0
  fi
  mkdir -p "$ICON_DIR"
  if bash "$tmp/src/install.sh" -d "$ICON_DIR" -s default >/dev/null; then
    echo "$ICON_THEME_TAG" >"$stamp"
  else
    warn "Could not install the Colloid icons; looks that use them show Papirus instead."
  fi
  rm -rf "$tmp"
}

# install_marcellus: hotaru's clock font for your user, checksum-verified.
install_marcellus() {
  [[ -f "$MARCELLUS_FILE" ]] && return 0
  mkdir -p "$(dirname "$MARCELLUS_FILE")"
  if curl -fsSL -o "$MARCELLUS_FILE.part" "$MARCELLUS_URL" &&
    [[ "$(sha256sum "$MARCELLUS_FILE.part" | cut -d' ' -f1)" == "$MARCELLUS_SHA256" ]]; then
    mv "$MARCELLUS_FILE.part" "$MARCELLUS_FILE"
    fc-cache -f "$(dirname "$MARCELLUS_FILE")" >/dev/null 2>&1 || true
  else
    rm -f "$MARCELLUS_FILE.part"
    warn "Could not get the Marcellus font; the look hotaru shows another font for its clock."
  fi
}

# install_npm_tool PACKAGE...: a command-line agent from npm, for your user (~/.local/bin). Every run (and `update`)
# brings it to its latest version.
install_npm_tool() { npm install -g --prefix "$HOME/.local" "$@"; }

# install_uv_tool PACKAGE: a command-line tool from PyPI (Aider) in its own environment, kept up to date.
install_uv_tool() {
  if uv tool list 2>/dev/null | grep "^$1 " >/dev/null; then
    uv tool upgrade "$1"
  else
    uv tool install --python "$UVTOOL_PYTHON" "$1"
  fi
}

install_apps() {
  local id
  local -a pkgs
  for id in $(chosen_items); do
    read -ra pkgs <<<"${CAT_PACKAGES[$id]}"
    case "${CAT_SOURCE[$id]}" in
      # Catalog apps that install themselves (JetBrains Toolbox, Claude Code, ArtCraft).
      script) try_app "$id" "${CAT_LABEL[$id]}" "${pkgs[@]}" ;;
      npm) try_app "$id" "${CAT_LABEL[$id]}" install_npm_tool "${pkgs[@]}" ;;
      uvtool) try_app "$id" "${CAT_LABEL[$id]}" install_uv_tool "${pkgs[@]}" ;;
    esac
  done
  try_app nerd-font "JetBrains Mono Nerd Font" install_nerd_font
  install_marcellus
  install_cursors
  install_icon_theme
}

# install_artcraft: official AppImage, checksum-verified, never run as root.
install_artcraft() {
  local json app_url sums_url tmp name
  json=$(curl -fsSL "https://api.github.com/repos/$ARTCRAFT_REPO/releases/latest")
  app_url=$(jq -r '.assets[] | select(.name | test("linux-x86_64\\.AppImage$")) | .browser_download_url' <<<"$json")
  sums_url=$(jq -r '.assets[] | select(.name == "SHA256SUMS.txt") | .browser_download_url' <<<"$json")
  if [[ -z "$app_url" || -z "$sums_url" ]]; then warn "ArtCraft release has no Linux AppImage or checksums."; return 1; fi
  tmp=$(mktemp -d)
  name=$(basename "$app_url")
  curl -fsSL -o "$tmp/$name" "$app_url"
  curl -fsSL -o "$tmp/SHA256SUMS.txt" "$sums_url"
  if ! sha256_ok "$tmp/$name" "$tmp/SHA256SUMS.txt"; then
    warn "ArtCraft download failed its checksum check, so it was not installed."
    rm -rf "$tmp"
    return 1
  fi
  mkdir -p "$(dirname "$ARTCRAFT_APPIMAGE")"
  install -m 755 "$tmp/$name" "$ARTCRAFT_APPIMAGE"
  rm -rf "$tmp"
  write_desktop_entry artcraft-launcher "ArtCraft Launcher" "$ARTCRAFT_APPIMAGE" applications-graphics "Graphics;"
}
