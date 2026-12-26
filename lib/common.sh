# shellcheck shell=bash
# Shared helpers for install.sh and bin/update. Only definitions: nothing runs when this file is sourced.

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
LOG_FILE="${XDG_CACHE_HOME:-$HOME/.cache}/fedora-noctalia-setup/install.log"
STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/fedora-noctalia-setup"

CHOICES_FILE="$STATE_DIR/choices"

# load_choices: the apps chosen in the menus (SOFTWARE_ITEMS) and the default apps (DEFAULT_<ROLE>), unless already
# set (tests, env). Without a choices file every app's catalog default applies.
load_choices() {
  local key value
  [[ -f "$CHOICES_FILE" ]] || return 0
  while IFS='=' read -r key value; do
    case "$key" in
      items) [[ -n "${SOFTWARE_ITEMS+set}" ]] || SOFTWARE_ITEMS="$value" ;;
      drivers) [[ -n "${DRIVER_ITEMS+set}" ]] || DRIVER_ITEMS="$value" ;;
      login) [[ -n "${LOGIN_SCREEN:-}" ]] || LOGIN_SCREEN="$value" ;;
      share-look) [[ -n "${SHARE_LOOK:-}" ]] || SHARE_LOOK="$value" ;;
      default-terminal | default-browser | default-files | default-editor | default-session)
        key="DEFAULT_${key#default-}"
        key=${key^^}
        [[ -n "${!key:-}" ]] || printf -v "$key" '%s' "$value"
        ;;
    esac
  done <"$CHOICES_FILE"
}

# save_choices: what the TUI chose, so `update` installs the same apps again.
save_choices() {
  local role var
  mkdir -p "$STATE_DIR"
  {
    printf 'items=%s\n' "${SOFTWARE_ITEMS-$(default_items | tr '\n' ' ')}"
    if [[ -n "${DRIVER_ITEMS+set}" ]]; then printf 'drivers=%s\n' "$DRIVER_ITEMS"; fi
    for role in terminal browser files editor session; do
      var="DEFAULT_${role^^}"
      if [[ -n "${!var:-}" ]]; then printf 'default-%s=%s\n' "$role" "${!var}"; fi
    done
    # Next to another desktop: its login screen or Noctalia's, and whether the look reaches its apps too.
    if [[ -n "${LOGIN_SCREEN:-}" ]]; then printf 'login=%s\n' "$LOGIN_SCREEN"; fi
    if [[ -n "${SHARE_LOOK:-}" ]]; then printf 'share-look=%s\n' "$SHARE_LOOK"; fi
  } >"$CHOICES_FILE"
}

OLD_STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/fedora-hyprland"

# new_address DIR: the project was called fedora-noctalia-setup before 1.2. GitHub forwards the old address, but a download
# from then gets the new one. Forks and other addresses stay.
new_address() {
  local url
  url=$(git -C "$1" remote get-url origin 2>/dev/null) || return 0
  if [[ "$url" == *[:/]Finoo125/fedora-noctalia-setup?(.git) ]]; then
    git -C "$1" remote set-url origin "${url/fedora-noctalia-setup/noctalia-starter-fedora}"
  fi
}

# migrate_state: a fedora-hyprland machine keeps its answers ("no" to a question) and its applied-once settings.
migrate_state() {
  [[ -d "$OLD_STATE_DIR" && ! -e "$STATE_DIR" ]] || return 0
  mkdir -p "$(dirname "$STATE_DIR")"
  cp -a "$OLD_STATE_DIR" "$STATE_DIR"
}

log()  { printf '\n\033[1;34m==> %s\033[0m\n' "$*"; }
warn() { printf '\033[1;33mwarning:\033[0m %s\n' "$*" >&2; }
die()  { printf '\033[1;31merror:\033[0m %s\n' "$*" >&2; exit 1; }
have() { command -v "$1" >/dev/null 2>&1; }

# Apps that couldn't be installed don't stop the install: they are listed in $STATE_DIR/not-installed as
# "STEP|ID|LABEL" and shown at the end. STEP_FN is the running step; each step forgets its own entries when it starts.
failed_forget() {
  local file="$STATE_DIR/not-installed" left
  [[ -f "$file" ]] || return 0
  left=$(grep -v "^$1|" "$file" || true)
  if [[ -n "$left" ]]; then printf '%s\n' "$left" >"$file"; else rm -f "$file"; fi
}

# failed_labels -> what is missing, one per line, each once.
failed_labels() {
  [[ -f "$STATE_DIR/not-installed" ]] || return 0
  cut -d'|' -f3- "$STATE_DIR/not-installed" | awk '!seen[$0]++'
}

# failed_has ID -> 0 when app or driver ID couldn't be installed.
failed_has() { [[ -f "$STATE_DIR/not-installed" ]] && grep -qxF -- "$1" < <(cut -d'|' -f2 "$STATE_DIR/not-installed"); }

# try_app ID LABEL COMMAND...: runs COMMAND, stopping at its first error, but lets the install go on when it fails: LABEL
# is then listed as not installed. Without an ID it is only a warning. Call it as a plain command, never in a condition:
# there bash ignores set -e inside COMMAND, so a failure in the middle would go unnoticed.
try_app() {
  local id=$1 label=$2 opts=$- err_trap rc
  shift 2
  err_trap=$(trap -p ERR)
  trap - ERR
  set +e
  (set -Eeuo pipefail; "$@")
  rc=$?
  if [[ "$opts" == *e* ]]; then set -e; fi
  if [[ -n "$err_trap" ]]; then eval "$err_trap"; fi
  if ((rc == 0)); then return 0; fi
  if [[ -z "$id" ]]; then warn "This didn't work, going on without it: $label"; return 0; fi
  warn "Not installed: $label. The install goes on; run it again later to retry."
  mkdir -p "$STATE_DIR"
  printf '%s|%s|%s\n' "${STEP_FN:-}" "$id" "$label" >>"$STATE_DIR/not-installed"
}

# ask QUESTION [DEFAULT y|n] -> status 0 for yes. ASSUME=yes|no answers without asking (unattended runs).
ask() {
  local question="$1" default="${2:-n}" hint="[y/N]" reply=""
  if [[ -n "${ASSUME:-}" ]]; then [[ "$ASSUME" == yes ]]; return; fi
  [[ "$default" == y ]] && hint="[Y/n]"
  read -r -p "$question $hint " reply || true
  [[ "${reply:-$default}" =~ ^[Yy] ]]
}

# ask_once KEY QUESTION [DEFAULT] -> like ask, but a "no" is remembered so later runs don't ask again.
# ANSWER_<KEY> (dashes as underscores) = yes|no answers in advance: the TUI collects every answer before installing.
ask_once() {
  local marker="$STATE_DIR/declined-$1" answer="ANSWER_${1//-/_}"
  if [[ -n "${!answer:-}" ]]; then
    if [[ "${!answer}" == yes ]]; then rm -f "$marker"; return 0; fi
    mkdir -p "$STATE_DIR"
    : >"$marker"
    return 1
  fi
  [[ -f "$marker" ]] && return 1
  if ask "$2" "${3:-n}"; then return 0; fi
  mkdir -p "$STATE_DIR"
  : >"$marker"
  return 1
}

# copy_once SRC DEST: copy only when DEST doesn't exist yet. Never overwrites the user's files.
copy_once() {
  [[ -e "$2" ]] && return 0
  mkdir -p "$(dirname "$2")"
  cp -R "$1" "$2"
}

# write_once DEST CONTENT: copy_once for generated content.
write_once() {
  [[ -e "$1" ]] && return 0
  mkdir -p "$(dirname "$1")"
  printf '%s\n' "$2" >"$1"
}

# write_root FILE CONTENT: write a root-owned file, only touching it when the content changed.
write_root() {
  if sudo test -f "$1" && [[ "$(sudo cat "$1")" == "$2" ]]; then return 0; fi
  sudo mkdir -p "$(dirname "$1")"
  printf '%s\n' "$2" | sudo tee "$1" >/dev/null
}

# fedora_version_ok OS_RELEASE_FILE -> status 0 when it describes Fedora 45 or newer. Fedora 44's Noctalia (5.4) can't
# read the looks' palettes: every color would come out black.
fedora_version_ok() {
  local id version
  # shellcheck source=/dev/null
  id=$(. "$1" && echo "${ID:-}")
  # shellcheck source=/dev/null
  version=$(. "$1" && echo "${VERSION_ID:-0}")
  [[ "$id" == fedora && "$version" =~ ^[0-9]+$ ]] && ((version >= 45))
}

# newest_version: stdin = version strings, one per line -> the highest one.
newest_version() { sort -V | tail -1; }
