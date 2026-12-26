# shellcheck shell=bash
# System-wide configuration: login screen, fingerprint, snapshots, icons, services.

GREETER_DIR=/var/lib/noctalia-greeter
PAPIRUS_FOLDERS_SHA=0f838ee5679229e3a3e97e3b333c222c9e9615b4
GRUB_BTRFS_SHA=2fcfbe967637166b88dadd49c834807243a941bf # v4.14; Fedora packages no grub-btrfs

# session_name ID -> the login session of a compositor or fallback desktop (its file in /usr/share/wayland-sessions).
session_name() {
  case "$1" in
    hyprland) echo hyprland-uwsm ;;
    *) echo "$1" ;;
  esac
}

# greeter_session SESSIONS_DIR -> session the greeter preselects: the default compositor (D in the installer), else
# the first installed compositor, else a fallback desktop. The others stay one click away on the login screen.
greeter_session() {
  local id name
  for id in $(default_for session) umbriel hyprland niri plasma gnome; do
    name=$(session_name "$id")
    if [[ -f "$1/$name.desktop" ]]; then echo "$name"; return 0; fi
  done
  echo umbriel
}

# greeter_cmd -> full path of the greeter's session wrapper; fails if it's missing (never an empty greetd command).
greeter_cmd() { command -v noctalia-greeter-session; }

# greetd_config GREETER_CMD -> /etc/greetd/config.toml. Fedora's greetd runs greeters as user "greetd".
greetd_config() {
  cat <<EOF
# Written by Noctalia Starter (install.sh).
[terminal]
vt = 1

[default_session]
command = "$1"
user = "greetd"
EOF
}

# greeter_toml SESSION WALLPAPER LAYOUT -> /var/lib/noctalia-greeter/greeter.toml
greeter_toml() {
  cat <<EOF
# Written by Noctalia Starter (install.sh) on every run.
[session]
default = "$1"

[keyboard]
layout = "$3"

[appearance]
scheme = "Ayu"
theme_mode = "dark"
EOF
  if [[ -n "$2" ]]; then printf '\n[appearance.wallpaper]\npath = "%s"\nfill_mode = "crop"\n' "$2"; fi
}

setup_greeter() {
  local wall="" src cmd
  # Next to another desktop its login screen stays (it lists Umbriel), unless the Noctalia one was chosen.
  if ! noctalia_greeter_wanted; then
    sudo systemctl set-default graphical.target
    return 0
  fi
  cmd=$(greeter_cmd) || die "noctalia-greeter-session not found, so the login screen would not start. Is Terra's noctalia-greeter installed?"
  write_root /etc/greetd/config.toml "$(greetd_config "$cmd")"
  # The greeter package's tmpfiles entry assumes a "greeter" user; Fedora's greetd user is "greetd".
  write_root /etc/tmpfiles.d/noctalia-greeter.conf "d $GREETER_DIR 0750 greetd greetd -"
  sudo systemd-tmpfiles --create /etc/tmpfiles.d/noctalia-greeter.conf
  sudo chown greetd:greetd "$GREETER_DIR"
  src=$(default_wallpaper "$REPO_DIR/config/wallpapers.txt" "$WALL_DIR")
  if [[ -f "$src" ]]; then
    wall="$GREETER_DIR/wallpaper.${src##*.}"
    sudo install -m 644 -o greetd -g greetd "$src" "$wall"
  fi
  write_root "$GREETER_DIR/greeter.toml" \
    "$(greeter_toml "$(greeter_session /usr/share/wayland-sessions)" "$wall" "$(keyboard_layout "$XKB_CONF")")"
  sudo chown greetd:greetd "$GREETER_DIR/greeter.toml"
  # GNOME (the fallback) needs GDM's library, which comes in the gdm package; GDM itself stays off and greetd stays
  # the login manager, even if a package preset tried to take over display-manager.service.
  if systemctl list-unit-files gdm.service >/dev/null 2>&1; then sudo systemctl disable gdm.service 2>/dev/null || true; fi
  sudo systemctl enable --force greetd
  sudo systemctl set-default graphical.target
}

setup_fingerprint() {
  sudo authselect current >/dev/null 2>&1 || sudo authselect select local --force
  sudo authselect enable-feature with-fingerprint
  sudo authselect apply-changes
}

setup_snapper() {
  if [[ "$(findmnt -no FSTYPE /)" != btrfs ]]; then
    warn "/ is not on btrfs, so automatic snapshots are skipped."
    return 0
  fi
  sudo snapper -c root get-config >/dev/null 2>&1 || sudo snapper -c root create-config /
  # One update that rebuilds kernel modules takes about 14 snapshots; 30 keeps the one from before it.
  sudo snapper -c root set-config NUMBER_CLEANUP=yes NUMBER_LIMIT=30 NUMBER_LIMIT_IMPORTANT=10 TIMELINE_CREATE=no
  sudo install -D -m 644 "$REPO_DIR/config/snapper.actions" /etc/dnf/libdnf5-plugins/actions.d/snapper.actions
  sudo systemctl enable --now snapper-cleanup.timer
  # Monthly scrub reads every block and checks its checksum, so a failing disk shows up before the backup is needed.
  # The weekly balance stays off: current btrfs doesn't need it and it costs a lot of disk I/O.
  sudo systemctl enable --now btrfsmaintenance-refresh.path btrfs-scrub.timer
}

# home_snapshots_possible -> 0 when /home is its own btrfs subvolume (Fedora's default layout).
home_snapshots_possible() { [[ "$(findmnt -no FSTYPE /home 2>/dev/null)" == btrfs ]]; }
home_snapshots_enabled() { sudo snapper -c home get-config >/dev/null 2>&1; }

# Hourly snapshots of /home: undo a deleted or overwritten file from Btrfs Assistant or /home/.snapshots.
# They live on the same disk, so they are no backup: Pika Backup copies to another drive or a server.
setup_home_snapshots() {
  home_snapshots_enabled || sudo snapper -c home create-config /home
  # ALLOW_USERS + SYNC_ACL let you browse and restore your own snapshots without sudo.
  sudo snapper -c home set-config TIMELINE_CREATE=yes TIMELINE_CLEANUP=yes TIMELINE_LIMIT_HOURLY=12 \
    TIMELINE_LIMIT_DAILY=7 TIMELINE_LIMIT_WEEKLY=0 TIMELINE_LIMIT_MONTHLY=0 TIMELINE_LIMIT_YEARLY=0 \
    "ALLOW_USERS=$USER" SYNC_ACL=yes
  sudo systemctl enable --now snapper-timeline.timer snapper-cleanup.timer
}

# grub_btrfs_config -> /etc/default/grub-btrfs/config, with Fedora's grub2 paths (upstream defaults to Debian/Arch's).
grub_btrfs_config() {
  cat <<'EOF'
# Written by Noctalia Starter (install.sh) on every run. All options: man grub-btrfs
GRUB_BTRFS_SUBMENUNAME="Fedora snapshots"
GRUB_BTRFS_LIMIT="20"
GRUB_BTRFS_GRUB_DIRNAME="/boot/grub2"
GRUB_BTRFS_MKCONFIG=/usr/bin/grub2-mkconfig
GRUB_BTRFS_SCRIPT_CHECK=grub2-script-check
GRUB_BTRFS_MKCONFIG_LIB=/usr/share/grub/grub-mkconfig_lib
# "root" is the running system; container layers aren't bootable systems.
GRUB_BTRFS_IGNORE_SPECIFIC_PATH=("root")
GRUB_BTRFS_IGNORE_PREFIX_PATH=("home" "root/var/lib/docker" "root/var/lib/containers" "root/var/lib/machines")
EOF
}

# A "Fedora snapshots" GRUB submenu, kept current by grub-btrfsd whenever snapper takes a snapshot.
# /boot is a separate partition, so a snapshot boots with today's kernels: pick one that was installed back then.
setup_grub_btrfs() {
  local tmp conf marker="$STATE_DIR/grub-btrfs-version"
  if [[ "$(cat "$marker" 2>/dev/null)" != "$GRUB_BTRFS_SHA" ]]; then
    # The Minimal Install has no make; only the C and C++ menu row would bring it.
    have make || sudo dnf install -y make
    tmp=$(mktemp -d)
    curl -fsSL "https://github.com/Antynea/grub-btrfs/archive/$GRUB_BTRFS_SHA.tar.gz" | tar -xz -C "$tmp" --strip-components=1
    sudo make -C "$tmp" install GRUB_UPDATE_EXCLUDE=true >/dev/null
    rm -rf "$tmp"
    # make install brings upstream's config; removing it makes the check below write ours and rebuild grub.cfg.
    sudo rm -f /etc/default/grub-btrfs/config
    mkdir -p "$STATE_DIR"
    echo "$GRUB_BTRFS_SHA" >"$marker"
  fi
  conf=$(grub_btrfs_config)
  if ! sudo test -f /etc/default/grub-btrfs/config || [[ "$(sudo cat /etc/default/grub-btrfs/config)" != "$conf" ]]; then
    write_root /etc/default/grub-btrfs/config "$conf"
    sudo grub2-mkconfig -o /boot/grub2/grub.cfg
  fi
  sudo systemctl enable --now grub-btrfsd
}

# Gold folders in Papirus-Dark to match Ayu (papirus-folders is a single script, pinned to a commit).
setup_icons() {
  local script
  script=$(mktemp)
  curl -fsSL -o "$script" \
    "https://raw.githubusercontent.com/PapirusDevelopmentTeam/papirus-folders/$PAPIRUS_FOLDERS_SHA/papirus-folders"
  sudo bash "$script" -C yellow --theme Papirus-Dark
  rm -f "$script"
}

# tuned_ppd_conf -> /etc/tuned/ppd.conf. Noctalia's power toggle talks to tuned-ppd. Fedora maps "balanced" to
# balanced-battery when unplugged, which roughly doubles app start times; here "balanced" means full speed on AC
# and plain balanced on battery. Power saver stays available for long battery days. tuned-ppd refuses to start
# when two PPD profiles map to the same TuneD profile, so performance uses accelerator-performance (throughput-performance
# plus shallow C-states only).
tuned_ppd_conf() {
  cat <<EOF
# Written by Noctalia Starter (install.sh).
[main]
# The default PPD profile
default=balanced
battery_detection=true
sysfs_acpi_monitor=true

[profiles]
# PPD = TuneD
power-saver=powersave
balanced=throughput-performance
performance=accelerator-performance

[battery]
# PPD = TuneD
balanced=balanced
EOF
}

setup_power() {
  local conf
  conf=$(tuned_ppd_conf)
  if sudo test -f /etc/tuned/ppd.conf && [[ "$(sudo cat /etc/tuned/ppd.conf)" == "$conf" ]]; then return 0; fi
  write_root /etc/tuned/ppd.conf "$conf"
  sudo systemctl try-restart tuned-ppd
}

# cpu_is_intel CPUINFO -> 0 on an Intel CPU. thermald only supports Intel; on AMD it refuses to start.
cpu_is_intel() { grep -q '^vendor_id[[:space:]]*:[[:space:]]*GenuineIntel' "$1"; }

# videobridge_dropin -> a drop-in for KDE's Xwayland Video Bridge (screen sharing for X11 apps), which comes with Fedora's
# KDE edition and starts in every session. Only KWin hides its window; in our compositors it is a big black tile. So it
# starts in Plasma only.
VIDEOBRIDGE_DROPIN=/etc/systemd/user/app-org.kde.xwaylandvideobridge@autostart.service.d/10-fedora-noctalia-setup.conf
videobridge_dropin() {
  cat <<'EOF'
# Written by Noctalia Starter (install.sh).
[Unit]
ConditionEnvironment=XDG_CURRENT_DESKTOP=KDE
EOF
}

# ghostty_service_dropin -> a drop-in for Ghostty's user service. Ghostty 1.3 tells systemd it is ready before it
# handles SIGUSR2, and systemd 258+ then refuses to start a notify-reload service ("lacks handler for reload signal",
# ghostty-org/ghostty#14398). As a plain notify service it starts; a reload still sends SIGUSR2.
# At the very first login it would read its settings just before Noctalia adds "theme = noctalia" to them, and stay grey
# until the next change of colors. So it waits for that line, up to 5 seconds, and one more for Noctalia's reload signal,
# which a Ghostty that is just starting wouldn't survive. With a theme line, so from then on, it starts at once.
GHOSTTY_DROPIN=/etc/systemd/user/app-com.mitchellh.ghostty.service.d/10-fedora-noctalia-setup.conf
ghostty_service_dropin() {
  # shellcheck disable=SC2016 # $MAINPID is systemd's, not the shell's
  printf '%s\n' "# Written by Noctalia Starter: Ghostty 1.3 says it is ready before it handles SIGUSR2, which" \
    "# systemd 258+ refuses for Type=notify-reload (ghostty-org/ghostty#14398)." \
    "[Service]" "Type=notify" 'ExecReload=/bin/kill -USR2 $MAINPID' \
    "# The first login: wait until Noctalia has added its theme to Ghostty's settings." \
    "ExecStartPre=-/bin/sh -c 'f=\"%E/ghostty/config\"; n=0; while [ \$\$n -lt 25 ] && [ -f \"\$\$f\" ] && ! grep -q \"^theme\" \"\$\$f\"; do sleep .2; n=\$\$((n+1)); done; [ \$\$n -eq 0 ] || sleep 1'"
}

# enabled_units PATTERN -> enabled unit files matching PATTERN, one per line. systemctl exits 1 when none match,
# which is not an error (and would fire install.sh's ERR trap from inside a process substitution).
enabled_units() { systemctl list-unit-files --state=enabled --no-legend "$1" | awk '{print $1}' || true; }

# fedora-hyprland's system files, renamed here; NVIDIA's are written again under the new names by setup_nvidia.
OLD_SYSTEM_FILES=(/etc/sysctl.d/60-fedora-hyprland-gaming.conf /etc/udev/rules.d/61-fedora-hyprland-gpu.rules
  /etc/modprobe.d/fedora-hyprland-nvidia.conf)

setup_system() {
  local -a abrt
  sudo rm -f "${OLD_SYSTEM_FILES[@]}"
  # The keybinds of every compositor start the default apps with it.
  sudo install -m 755 "$REPO_DIR/bin/open-default" /usr/local/bin/open-default
  sudo install -m 755 "$REPO_DIR/bin/dock-watch" /usr/local/bin/dock-watch
  setup_greeter
  setup_fingerprint
  setup_snapper
  try_app "" "the yellow Papirus folders" setup_icons
  setup_power
  sudo systemctl enable --now bluetooth avahi-daemon tuned tuned-ppd fwupd-refresh.timer
  if item_ready printing; then sudo systemctl enable --now cups; fi
  # Drivers from the scanner that need a service or a group.
  if driver_ready smartcard; then sudo systemctl enable --now pcscd.socket; fi
  if driver_ready amd-lact; then sudo systemctl enable --now lactd; fi
  if driver_ready razer; then sudo usermod -aG plugdev "$USER"; fi
  if cpu_is_intel /proc/cpuinfo; then
    sudo systemctl enable --now thermald
    # Low Power Mode Daemon: keeps light work on the efficient cores of hybrid Intel CPUs (Meteor Lake and newer,
    # e.g. Panther Lake). It exits on CPUs it doesn't support, which is fine.
    sudo systemctl enable --now intel_lpmd || warn "intel_lpmd didn't start; this CPU is probably older than Meteor Lake."
  fi
  # Windows games (and launchers like Battle.net) trip split-lock traps, and the kernel answers each one by slowing
  # the game down on purpose, which shows up as stutter. That guard is meant for shared servers; SteamOS and Bazzite
  # turn it off too.
  write_root /etc/sysctl.d/60-fedora-noctalia-setup-gaming.conf 'kernel.split_lock_mitigate = 0'
  sudo sysctl -q -p /etc/sysctl.d/60-fedora-noctalia-setup-gaming.conf || warn "The split-lock setting applies after a reboot."
  # Docker starts on first use instead of at boot, where it made boot wait ~7 s for the network.
  if item_ready docker; then
    sudo systemctl disable docker.service
    sudo systemctl enable docker.socket
    sudo usermod -aG docker "$USER"
  fi
  write_root "$VIDEOBRIDGE_DROPIN" "$(videobridge_dropin)"
  # Ghostty keeps one instance running per user, so Super+Return opens windows instantly.
  if item_ready ghostty; then
    write_root "$GHOSTTY_DROPIN" "$(ghostty_service_dropin)"
    sudo systemctl --global enable app-com.mitchellh.ghostty.service
  fi
  # The keyring's SSH agent: SSH keys are unlocked once at login instead of asking for the passphrase on every git push.
  # Its socket sets SSH_AUTH_SOCK for the session itself.
  if ! alongside; then sudo systemctl --global enable gcr-ssh-agent.socket; fi
  # The Minimal Install brings abrt (crash reporting to Fedora); its daemons only cost time at boot and login.
  # Next to another desktop (Workstation) crash reporting stays as it was.
  if ! alongside; then
    mapfile -t abrt < <(enabled_units 'abrt*')
    if ((${#abrt[@]})); then sudo systemctl disable --now "${abrt[@]}"; fi
  fi
  setup_firewall
}

# firewall_rules -> what the firewall lets in for the chosen apps, one per line: "service NAME" (firewalld's own
# definitions) or "port N/PROTO". The Minimal Install's "public" zone blocks everything else coming in, so LocalSend
# can't receive files and Steam can't stream or copy games from another PC on the network.
firewall_rules() {
  # KDE Connect is always installed.
  echo "service kdeconnect"
  # LocalSend has no firewalld service; finding devices and sending files both use 53317.
  if item_on localsend; then printf 'port %s\n' 53317/tcp 53317/udp; fi
  if item_on syncthing; then echo "service syncthing"; fi
  # Remote Play, and copying games from another PC on the network instead of downloading them again.
  if item_on steam; then printf 'service %s\n' steam-streaming steam-lan-transfer; fi
}

# setup_firewall: opens the default zone for firewall_rules, permanently; reloads only when something changed.
setup_firewall() {
  local rule kind name changed=0
  local -a rules
  systemctl is-active -q firewalld || return 0
  mapfile -t rules < <(firewall_rules)
  for rule in "${rules[@]}"; do
    read -r kind name <<<"$rule"
    if ! sudo firewall-cmd --permanent "--query-$kind=$name" >/dev/null 2>&1; then
      sudo firewall-cmd --permanent "--add-$kind=$name" >/dev/null
      changed=1
    fi
  done
  if ((changed)); then sudo firewall-cmd --reload >/dev/null; fi
}
