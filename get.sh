#!/usr/bin/env bash
# The one-line install of fedora-noctalia-setup:
#   bash <(curl -fsSL https://raw.githubusercontent.com/Finoo125/fedora-noctalia-setup/main/get.sh)
# It checks that this is a Fedora the installer supports, installs git if it is missing, downloads the project to
# ~/.local/share/fedora-noctalia-setup (or updates it there) and opens the installer. The installer changes nothing
# before you press "Install now". Options are passed on, e.g. --dry-run.
set -euo pipefail

REPO_URL=${REPO_URL:-https://github.com/Finoo125/fedora-noctalia-setup}
TARGET=${XDG_DATA_HOME:-$HOME/.local/share}/fedora-noctalia-setup
OS_RELEASE=${OS_RELEASE:-/etc/os-release}

say() { printf '\033[1m%s\033[0m\n' "$*"; }
die() { printf '%s\n' "$*" >&2; exit 1; }

check_system() {
  local ID="" VERSION_ID=""
  [[ $EUID -ne 0 ]] || die "Run this as your normal user, not as root or with sudo. It asks for your password when it needs it."
  # shellcheck source=/dev/null
  if [[ -r "$OS_RELEASE" ]]; then source "$OS_RELEASE"; fi
  [[ "$ID" == fedora ]] || die "This setup is made for Fedora 45, and this is ${ID:-another system}. Nothing was changed."
  [[ "${VERSION_ID%%.*}" -ge 45 ]] 2>/dev/null || die "This setup needs Fedora 45 or newer, and this is Fedora $VERSION_ID. Upgrade Fedora first. Nothing was changed."
  [[ ! -e /run/ostree-booted ]] || die "Fedora Atomic (Silverblue, Kinoite, ...) is not supported: the installer needs dnf. Nothing was changed."
}

download() {
  if ! command -v git >/dev/null; then
    say "Installing git, to download the project (asks for your password)"
    sudo dnf install -y git-core
  fi
  if [[ -d "$TARGET/.git" ]]; then
    say "Updating $TARGET"
    git -C "$TARGET" pull -q --ff-only || say "Couldn't update it (offline, or you changed files there). Using it as it is."
  elif [[ -e "$TARGET" ]]; then
    die "$TARGET exists but wasn't downloaded with git. Move it away and run this again."
  else
    say "Downloading to $TARGET"
    git clone -q "$REPO_URL" "$TARGET"
  fi
}

# Everything runs from here, on the last line, so a download that breaks off halfway runs nothing.
main() {
  check_system
  download
  # With "curl ... | bash" stdin is the script; the installer's pages need the keyboard.
  if [[ ! -t 0 && -t 1 ]] && { : </dev/tty; } 2>/dev/null; then exec "$TARGET/install.sh" "$@" </dev/tty; fi
  exec "$TARGET/install.sh" "$@"
}

main "$@"
