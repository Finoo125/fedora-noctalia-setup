# shellcheck shell=bash
# Installing next to a desktop the machine already has (GNOME on Fedora Workstation, Plasma on the KDE edition, Xfce,
# Sway, ...). Noctalia and the compositors are added; that desktop stays as it was:
#   - its login screen (GDM, SDDM, ...) stays and lists Umbriel; the Noctalia greeter only if you choose it
#   - its look stays: no gsettings or kdeglobals changes, and Noctalia's GTK and KDE color templates stay off
#     (they would recolor those apps in the other desktop too), unless you choose to share the look
#   - no app is removed, the default apps change only where you pick a new one (our compositors get theirs in
#     ~/.config/NAME-mimeapps.list), KWallet and crash reports stay
# The first run decides and remembers it in HOST_FILE, so the Plasma or GNOME this installer adds as a fallback later
# never counts as "the desktop it already had".

HOST_FILE="$STATE_DIR/host-desktop"
HOST_DESKTOP=${HOST_DESKTOP:-} HOST_LABEL=${HOST_LABEL:-}
# Other desktops' session files: "file-name-pattern|id|label". Our own compositors are not in the list.
HOST_SESSIONS=("gnome*|gnome|GNOME" "plasma*|plasma|KDE Plasma" "xfce*|xfce|Xfce" "cinnamon*|cinnamon|Cinnamon"
  "mate*|mate|MATE" "lxqt*|lxqt|LXQt" "budgie*|budgie|Budgie" "sway*|sway|Sway" "i3*|i3|i3" "cosmic*|cosmic|COSMIC"
  "lxde*|lxde|LXDE" "openbox*|openbox|Openbox" "river*|river|river" "labwc*|labwc|labwc"
  "mango*|mango|MangoWC")

# host_scan SESSION_DIR... -> "id label" of the first other desktop with a session file there, or nothing.
host_scan() {
  local entry pattern id label dir f
  for entry in "${HOST_SESSIONS[@]}"; do
    IFS='|' read -r pattern id label <<<"$entry"
    for dir in "$@"; do
      for f in "$dir"/$pattern.desktop; do
        if [[ -f "$f" ]]; then echo "$id $label"; return 0; fi
      done
    done
  done
  return 0
}

# host_detect: sets HOST_DESKTOP (id, empty without one) and HOST_LABEL. A remembered answer wins; a machine this
# installer (or fedora-hyprland) set up before has none, since its Plasma or GNOME came from here.
host_detect() {
  local line=""
  HOST_DESKTOP="" HOST_LABEL=""
  if [[ -f "$HOST_FILE" ]]; then
    line=$(head -1 "$HOST_FILE")
  elif [[ ! -f "$CHOICES_FILE" && ! -e "$STATE_DIR/fedora-hyprland-migrated" && ! -d "$OLD_STATE_DIR" ]]; then
    # shellcheck disable=SC2086 # a list of folders (tests point it elsewhere)
    line=$(host_scan ${HOST_SESSION_DIRS:-/usr/share/wayland-sessions /usr/share/xsessions})
  fi
  [[ "$line" == none ]] && line=""
  HOST_DESKTOP=${line%% *}
  if [[ -n "$line" ]]; then HOST_LABEL=${line#* }; fi
  return 0
}

# host_remember: the answer for every later run (the installer's fallback desktop never becomes "the host").
host_remember() {
  mkdir -p "$STATE_DIR"
  if [[ -n "${HOST_DESKTOP:-}" ]]; then echo "$HOST_DESKTOP $HOST_LABEL" >"$HOST_FILE"; else echo none >"$HOST_FILE"; fi
}

# alongside -> 0 when installing next to another desktop.
alongside() { [[ -n "${HOST_DESKTOP:-}" ]]; }

# noctalia_greeter_wanted -> 0 when the Noctalia login screen takes over: always on a machine of its own, next to
# another desktop only when chosen (LOGIN_SCREEN=noctalia).
noctalia_greeter_wanted() { ! alongside || [[ "${LOGIN_SCREEN:-keep}" == noctalia ]]; }

# look_shared -> 0 when the look may reach the whole user session (gsettings, kdeglobals, GTK and KDE colors): always
# on a machine of its own, next to another desktop only when chosen (SHARE_LOOK=yes).
look_shared() { ! alongside || [[ "${SHARE_LOOK:-no}" == yes ]]; }

# default_changed ROLE -> 0 when ROLE's default app may be set: always on a machine of its own, next to another desktop
# only for the roles you picked a default for (DEFAULTS_CHANGED, from the installer).
default_changed() { ! alongside || [[ " ${DEFAULTS_CHANGED:-} " == *" $1 "* ]]; }

# host_session_hint -> how to start the default compositor from the other desktop's login screen.
host_session_hint() {
  case "${HOST_DESKTOP:-}" in
    gnome) echo "On GDM's login screen, pick your name, then the gear button: $(session_label)." ;;
    plasma) echo "On the login screen, pick $(session_label) in the session menu (under the password field; bottom left on SDDM)." ;;
    *) echo "On the login screen, pick $(session_label) in the session menu." ;;
  esac
}

# Templates that would recolor the other desktop's apps too: GTK 3/4 (gtk.css is read in every session) and the KDE
# color scheme (merged into kdeglobals).
SHARED_TEMPLATES="gtk3 gtk4 kcolorscheme"

# noctalia_templates_toml BASE_TOML -> a [theme.templates] table with BASE_TOML's builtin_ids minus SHARED_TEMPLATES,
# or nothing when the look is shared.
noctalia_templates_toml() {
  local ids
  look_shared && return 0
  ids=$(sed -n 's/^builtin_ids *= *\[\(.*\)\].*/\1/p' "$1" | tr -d ' "' | tr ',' '\n' |
    grep -vxF -f <(tr ' ' '\n' <<<"$SHARED_TEMPLATES") | sed 's/.*/"&"/' | paste -sd, - | sed 's/,/, /g')
  # Noctalia also writes its dark or light mode to GNOME's own setting (color-scheme) when it starts; not here.
  printf '\n# Next to %s: its GTK and KDE apps keep their own colors.\n[theme]\nsync_color_scheme = false\n\n[theme.templates]\nbuiltin_ids = [%s]\n' \
    "${HOST_LABEL:-another desktop}" "$ids"
}
