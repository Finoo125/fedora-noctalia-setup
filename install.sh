#!/usr/bin/env bash
# fedora-noctalia-setup: turns a fresh minimal Fedora install into a Noctalia desktop: Umbriel, Noctalia v5,
# the Noctalia login screen and Luciole, with KDE Plasma as a fallback session.
# Usage (as your normal user; re-running is safe and is how updates are applied):
#   ./install.sh            the full-screen installer, in a terminal
#   ./install.sh --plain    plain text, questions asked inline (`update` uses this)
#   ./install.sh --dry-run  list what would be installed, change nothing
#   ./install.sh --scan     list the hardware that needs extra drivers
set -Eeuo pipefail

# shellcheck source=lib/common.sh
source "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/lib/common.sh"
for lib in "$REPO_DIR"/lib/*.sh; do
  [[ "$lib" == */common.sh ]] && continue
  # shellcheck source=/dev/null
  source "$lib"
done

# The install steps in order, "Title|function". The TUI shows them as its progress list.
STEPS=("Language, keyboard|setup_locale" "Repositories|setup_repos" "Packages|install_packages"
  "Flatpak apps|install_flatpaks" "Other apps|install_apps" "Your configuration|setup_user" "System|setup_system"
  "NVIDIA|setup_nvidia" "Optional steps|optional_steps")

preflight_checks() {
  [[ $EUID -ne 0 ]] || die "Run this as your normal user, not with sudo. It asks for your password when it needs it."
  fedora_version_ok /etc/os-release || die "This setup needs Fedora 45 or newer. On an older release, upgrade Fedora first: sudo dnf system-upgrade download --releasever=45"
  # Atomic editions (Silverblue, Kinoite, ...) install packages as layers; this installer works with dnf.
  [[ ! -e /run/ostree-booted ]] || die "This is a Fedora Atomic edition (Silverblue, Kinoite, ...). The installer needs a regular Fedora with dnf: Workstation, a spin or the Minimal Install."
  curl -fsI --max-time 15 https://fedoraproject.org >/dev/null || die "No internet connection. Connect with nmtui, then run it again."
}

# sudo_session: asks for the password once and keeps sudo's timestamp fresh for the whole run.
sudo_session() {
  # sudo asks on /dev/tty, so a piped run from a terminal works; without any terminal (cron, ssh without -t) it can't.
  if ! sudo -n true 2>/dev/null; then
    { : </dev/tty; } 2>/dev/null ||
      die "sudo needs your password and there is no terminal to ask in. Run it in a terminal (ssh -t), or allow sudo without a password for $USER."
    sudo -v
  fi
  # Keep sudo's timestamp fresh for the whole run.
  while sleep 50; do sudo -n true; kill -0 "$$" 2>/dev/null || exit; done 2>/dev/null &
}

# Questions asked at the end; a "no" is remembered so later runs (and `update`) don't ask again.
optional_steps() {
  # The TUI enrolls the fingerprint after it closes: enrolling needs the terminal.
  if [[ -z "${DEFER_FINGERPRINT:-}" ]]; then enroll_fingerprint; fi
  if home_snapshots_possible; then
    if home_snapshots_enabled; then
      setup_home_snapshots
    elif ask_once home-snapshots "Take hourly snapshots of /home, so deleted files can be restored (kept 7 days)?" y; then
      setup_home_snapshots
    fi
  fi
  # Once installed, every run keeps grub-btrfs current; the question only comes the first time.
  if sudo snapper -c root get-config >/dev/null 2>&1 && { [[ -f "$STATE_DIR/grub-btrfs-version" ]] ||
    ask_once grub-btrfs "Add system snapshots to the boot menu, to start the system as it was before an update?" y; }; then
    try_app grub-btrfs "Snapshots in the boot menu" setup_grub_btrfs
  fi
}

# enroll_fingerprint: offers enrollment when a reader is there and nothing is enrolled yet.
enroll_fingerprint() {
  local fp
  fp=$(fprintd-list "$USER" 2>&1 || true)
  if grep -q 'no fingers enrolled' <<<"$fp" && ask_once fingerprint "Enroll a fingerprint now (sudo, login, lock screen)?" y; then
    # As root: enrolling needs a polkit agent for the user, and a text console (first install) has none.
    sudo fprintd-enroll "$USER" || warn "Fingerprint enrollment didn't finish. Run fprintd-enroll later."
  fi
}

plain_install() {
  local step STEP_FN missing
  mkdir -p "$(dirname "$LOG_FILE")"
  exec > >(tee -a "$LOG_FILE") 2>&1
  trap 'warn "Stopped at line $LINENO. Full log: $LOG_FILE. Fix the problem and run ./install.sh again; finished steps are skipped."' ERR
  preflight_checks
  sudo_session
  host_remember
  if [[ -n "${RETIRED:-}" ]]; then save_choices; fi
  for step in "${STEPS[@]}"; do
    log "${step%%|*}"
    STEP_FN=${step#*|}
    failed_forget "$STEP_FN"
    "$STEP_FN"
  done
  missing=$(failed_labels | sed ':a;N;$!ba;s/\n/, /g')
  if [[ -n "$missing" ]]; then warn "Not installed (or not updated): $missing. Everything else is done; run it again to retry. Full log: $LOG_FILE"; fi
  if alongside && ! noctalia_greeter_wanted; then
    log "Done. Log out. $(host_session_hint) $HOST_LABEL stays as it was."
  else
    log "Done. Reboot to start $(session_label): systemctl reboot"
  fi
}

dry_run() {
  local menu
  echo "Chosen apps:"
  for menu in "${CATEGORIES[@]}"; do
    printf '  %-22s %s\n' "${menu#*|}" "$(for id in $(catalog_ids "${menu%%|*}"); do item_on "$id" && printf '%s, ' "${CAT_LABEL[$id]}"; done | sed 's/, $//')"
  done
  echo
  echo "dnf packages:"
  main_dnf_packages | sort | column -c "${COLUMNS:-100}"
  echo
  echo "Compositors: $(for id in $(catalog_ids desktop); do item_on "$id" && printf '%s ' "${CAT_LABEL[$id]}"; done)(login: $(default_for session))"
  echo "Fallback desktop (no weak deps): $(chosen_by_source noweak | tr '\n' ' ')"
  echo "Flatpak apps: $(chosen_by_source flatpak | tr '\n' ' ')"
  echo "Vendor repos: $(chosen_by_source repo | tr '\n' ' ')"
  echo "Drivers: $(for id in $(found_drivers); do driver_on "$id" && printf '%s, ' "${DRV_LABEL[$id]}"; done | sed 's/, $//')"
  echo
  if alongside; then
    echo "Next to $HOST_LABEL: its login screen ($(noctalia_greeter_wanted && echo "replaced by Noctalia's" || echo kept)), its look ($(look_shared && echo shared || echo kept)); nothing removed."
  fi
  echo "Steps: $(printf '%s, ' "${STEPS[@]%%|*}" | sed 's/, $//')"
  echo "Nothing was changed."
}

usage() { sed -n '/^# Usage/,/--scan/s/^# \?//p' "$0"; }

main() {
  # A dry run changes nothing, not even the state folder.
  case "${1:-}" in --dry-run | --scan | -h | --help) ;; *) migrate_state ;; esac
  load_choices
  if retire_mangowc; then RETIRED=1; fi
  # Another desktop on this machine (GNOME, Plasma, ...): Noctalia comes next to it and leaves it as it is.
  host_detect
  case "${1:-}" in
    --plain) plain_install ;;
    --dry-run) dry_run ;;
    --scan) scan_report ;;
    -h | --help) usage ;;
    "")
      # The TUI needs a terminal; ASSUME=yes|no (unattended runs) and pipes get the plain installer.
      if [[ -t 0 && -t 1 && -z "${ASSUME:-}" ]]; then tui_main; else plain_install; fi
      ;;
    *) die "Unknown option $1. See ./install.sh --help." ;;
  esac
}

main "$@"
