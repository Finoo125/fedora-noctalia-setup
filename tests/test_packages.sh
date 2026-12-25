#!/usr/bin/env bash
set -uo pipefail
cd "$(dirname "$0")/.." || exit 1
source tests/lib.sh
source lib/common.sh
source lib/catalog.sh
source lib/drivers.sh
source lib/packages.sh
unset SOFTWARE_ITEMS
# A machine without special hardware, so the results don't depend on the one running the tests.
hw_scan "" "" "" ""

repo_list='repo id                 repo name                          status
fedora                  Fedora 45 - x86_64                 enabled
terra                   Terra 44                           enabled
terra-extras            Terra 44 (Extras)                  enabled
terra-mesa              Terra 44 (Mesa)                    disabled
updates                 Fedora 45 - x86_64 - Updates       enabled'
assert_eq $'terra-extras\nterra-mesa' "$(terra_extra_repos <<<"$repo_list")" "only Terra's extra repos get disabled"

all=$(all_dnf_packages)
assert_true  "Umbriel is in the list"         grep -qx umbriel <<<"$all"
default_main=$(main_dnf_packages)
assert_true  "Umbriel is the default compositor"   grep -qx umbriel <<<"$default_main"
assert_false "Hyprland only when it is chosen"     grep -qx hyprland <<<"$default_main"
assert_false "no uwsm unless Hyprland is chosen"   grep -qx uwsm <<<"$default_main"
assert_true  "Hyprland comes with uwsm"            grep -qx uwsm <<<"$(SOFTWARE_ITEMS="hyprland"; main_dnf_packages)"
assert_eq "lionheartp/Hyprland" "$(SOFTWARE_ITEMS="hyprland niri"; chosen_by_source copr)" "only Hyprland adds a COPR"
assert_eq "" "$(chosen_by_source copr)" "a default install adds no COPR"
assert_true  "niri comes with GNOME's portal (screen sharing)" grep -qx xdg-desktop-portal-gnome <<<"$(SOFTWARE_ITEMS="niri"; main_dnf_packages)"
assert_true  "Qt apps get the kde platform theme" grep -qx plasma-integration <<<"$all"
assert_true  "the Qt theme is installed on its own, without weak deps" grep -qx plasma-integration < <(printf '%s\n' "${DNF_QT_THEME[@]}")
assert_false "the fallback isn't in the main transaction" grep -qx plasma-workspace <<<"$default_main"
assert_true  "Plasma is the default fallback"      grep -qx plasma-workspace <<<"$(chosen_by_source noweak)"
assert_eq "" "$(SOFTWARE_ITEMS="umbriel"; chosen_by_source noweak)" "no fallback at all is possible"
assert_true  "GNOME is a fallback choice"          grep -qx gnome-shell <<<"$(SOFTWARE_ITEMS="gnome"; chosen_by_source noweak)"
assert_false "no COPR left"                   grep -q 'COPR_REPO=' lib/packages.sh
assert_true  "noctalia is in the list"        grep -qx noctalia <<<"$all"
assert_true  "NVIDIA packages are checked too" grep -qx akmod-nvidia <<<"$all"
assert_false "cliphist is not needed"         grep -qx cliphist <<<"$all"
assert_true  "dconf is installed so gsettings really saves" grep -qx dconf <<<"$all"
assert_false "no Qt5: it pulls in all of KF5 for no app" grep -qx qt5-qtwayland <<<"$all"
assert_eq "" "$(printf '%s\n' "${DNF_DESKTOP[@]}" "${DNF_APPS[@]}" "${DNF_STORAGE[@]}" "${DNF_CLI[@]}" "${DNF_SYSTEM[@]}" | sort | uniq -d)" "no base package is listed twice"
assert_true  "the login unlocks the keyring"   grep -qx gnome-keyring-pam <<<"$all"
assert_true  "NAS files open in non-KDE apps"  grep -qx kio-fuse <<<"$all"
assert_true  "btrfs gets scrubbed"             grep -qx btrfsmaintenance <<<"$all"

allow=$(terra_allow)
for pkg in noctalia-greeter umbriel xdg-desktop-portal-umbriel luciole ghostty \
  signal-desktop heroic-games-launcher protonplus faugus-launcher mission-center helium-browser-bin zen-browser \
  gpu-screen-recorder; do
  assert_true "Terra allows $pkg" grep -q "\b$pkg\*" <<<"$allow"
done
for pkg in akmod-openrazer python3-openrazer openrazer akmod-xone akmod-xpadneo; do
  assert_true "Terra allows $pkg, which a driver needs" grep -q "\b$pkg\*" <<<"$allow"
done
assert_false "noctalia is Fedora's stable build, never Terra's" grep -q '\bnoctalia\*' <<<"$allow"
assert_false "Steam comes from RPM Fusion, never Terra" grep -q '\bsteam\*' <<<"$allow"
assert_false "Discord comes from RPM Fusion, never Terra" grep -q '\bdiscord\*' <<<"$allow"
flatpaks=$(all_by_source flatpak)
assert_false "Signal comes from Terra, not Flathub" grep -qx org.signal.Signal <<<"$flatpaks"
assert_false "Discord comes from RPM Fusion, not Flathub" grep -qx com.discordapp.Discord <<<"$flatpaks"

transaction=' Package                Arch   Version            Repository      Size
Installing:
 gparted               x86_64 1.7.0-3.fc45       fedora       6.8 MiB
Installing dependencies:
 gnome-shell           x86_64 50.6-1.fc45        updates     12.0 MiB
 gnome-shell-common    noarch 50.6-1.fc45        updates     16.4 KiB
 gdm                   x86_64 50.0-1.fc45        updates      5.1 MiB
Transaction Summary:
 Installing:         4 packages'
assert_eq $'gnome-shell\ngdm' "$(foreign_desktop_packages <<<"$transaction")" "a pulled-in GNOME Shell and GDM are caught"
assert_eq "" "$(grep -v 'gdm ' <<<"$transaction" | grep -v ' gnome-shell  ' | foreign_desktop_packages)" "gnome-shell-common alone is no desktop"
assert_eq "" "$(grep -vE 'gnome-shell |gdm ' <<<"$transaction" | foreign_desktop_packages)" "a clean transaction passes"
main=$(main_dnf_packages)
assert_true  "Luciole is a default file manager"            grep -qx luciole <<<"$main"
assert_true  "the COPR's Luciole is replaced"               grep -qx luciole-git < <(printf '%s\n' "${REPLACED_PACKAGES[@]}")
assert_true  "Hyprland is removed from an old install"      grep -qx hyprland < <(printf '%s\n' "${REPLACED_PACKAGES[@]}")
assert_true  "Dolphin is a default for Plasma and NAS shares" grep -qx dolphin <<<"$main"
assert_true  "KDE Partition Manager does the disks"         grep -qx kde-partitionmanager <<<"$main"
for pkg in Thunar gparted xfce-polkit gnome-disk-utility gnome-software papers qview vlc qt6ct file-roller; do
  assert_false "$pkg is not in a default install" grep -qx "$pkg" <<<"$main"
done
assert_true "a chosen VLC is installed, not removed as replaced" grep -qx vlc <<<"$(SOFTWARE_ITEMS="vlc"; main_dnf_packages)"
assert_false "Plasma is its own transaction, not in the main install" grep -qx plasma-workspace <<<"$main"
assert_true  "the Plasma fallback is checked in CI too"     grep -qx plasma-workspace <<<"$all"
assert_eq "" "$(grep -xF -f <(printf '%s\n' "${REPLACED_PACKAGES[@]}") <<<"$(main_dnf_packages)")" "a default install brings nothing that counts as replaced"
plasma_transaction=' Package                Arch   Version            Repository      Size
Installing:
 plasma-workspace      x86_64 6.7.5-1.fc45       updates     20.0 MiB
 kwin                  x86_64 6.7.5-1.fc45       updates     10.0 MiB
 plasma-login-manager  x86_64 6.7.5-1.fc45       updates      1.0 MiB
Transaction Summary:
 Installing:         3 packages'
assert_eq "plasma-login-manager" "$(foreign_desktop_packages "${FOREIGN_TO_FALLBACK[@]}" <<<"$plasma_transaction")" \
  "the Plasma fallback may bring KWin, but no second login manager"
assert_eq $'plasma-workspace\nkwin\nplasma-login-manager' "$(foreign_desktop_packages <<<"$plasma_transaction")" \
  "the main install may bring no Plasma at all"

removal='Package                   Arch   Version          Repository      Size
Removing:
 Thunar                   x86_64 4.20.9-1.fc45    updates      5.0 MiB
 gnome-software           x86_64 50.4-1.fc45      updates     10.0 MiB
Removing dependent packages:
 gnome-software-fedora-langpacks noarch 50.4-1.fc45 updates    10.0 KiB

Transaction Summary:
 Removing:           3 packages'
assert_eq $'Thunar\ngnome-software\ngnome-software-fedora-langpacks' "$(removal_names <<<"$removal")" \
  "dependent packages count as removed too"
assert_false "NVIDIA drivers are not in the main install"   grep -qx akmod-nvidia <<<"$main"

# The menus: catalog defaults without a choice, exactly the chosen apps with one; the base is always there.
assert_true  "Steam is in a default install"          grep -qx steam <<<"$main"
assert_true  "Firefox is in a default install"        grep -qx firefox <<<"$main"
assert_false "Brave isn't ticked by default"          grep -qx brave-browser <<<"$main"
lean=$(SOFTWARE_ITEMS="brave printing"; main_dnf_packages)
assert_false "no Steam when it isn't chosen"          grep -qx steam <<<"$lean"
assert_false "no Docker when it isn't chosen"         grep -qx docker-ce <<<"$lean"
assert_true  "a chosen app's packages come along"     grep -qx cups <<<"$lean"
assert_true  "a vendor repo's app is installed"       grep -qx brave-browser <<<"$lean"
assert_eq "brave" "$(SOFTWARE_ITEMS="brave printing"; chosen_by_source repo)" "only the chosen vendor repos are added"
assert_true  "the shell is always installed"         grep -qx noctalia <<<"$lean"
assert_true  "the base KDE tools are always installed" grep -qx ark <<<"$lean"
none=$(SOFTWARE_ITEMS=""; main_dnf_packages)
assert_false "an empty choice means no apps, not the defaults" grep -qx cups <<<"$none"
assert_eq "" "$(SOFTWARE_ITEMS=""; chosen_by_source flatpak)" "no Flatpaks without a choice of one"
assert_eq "" "$(main_dnf_packages | sort | uniq -d)" "menus don't repeat base packages"

# The catalog itself.
assert_eq "" "$(printf '%s\n' "${CAT_IDS[@]}" | sort | uniq -d)" "every app id is unique"
for id in "${CAT_IDS[@]}"; do
  case "${CAT_SOURCE[$id]}" in
    dnf | rpmfusion | terra | flatpak | script | npm | uvtool | repo:vscode | repo:docker | repo:brave | repo:vivaldi | repo:chrome | repo:edge | copr:lionheartp/Hyprland | noweak) ;;
    *) assert_eq "a known source" "${CAT_SOURCE[$id]}" "$id has a known source" ;;
  esac
  for menu in ${CAT_MENU[$id]//,/ }; do
    grep -qx "$menu" <<<"$(printf '%s\n' "${CATEGORIES[@]%%|*}")" || assert_eq "a known menu" "$menu" "$id is in a known menu"
  done
done
for fn in $(all_by_source script); do assert_true "script app $fn exists" bash -c "source lib/common.sh; source lib/apps.sh; declare -F $fn"; done
assert_eq "ghostty" "$(default_for terminal)" "Ghostty is the default terminal"
assert_eq "firefox" "$(default_for browser)" "Firefox is the default browser"
assert_eq "luciole" "$(default_for files)" "Luciole is the default file manager"
assert_eq "kate" "$(default_for editor)" "Kate is the default editor"
assert_true  "ArtCraft is in Creative"               grep -qx artcraft <<<"$(catalog_ids creative)"
assert_true  "and in Office & text"                 grep -qx artcraft <<<"$(catalog_ids office)"
assert_true  "Ferdium is in Communication"           grep -qx ferdium <<<"$(catalog_ids chat)"
assert_true  "Betterbird is in Communication"        grep -qx betterbird <<<"$(catalog_ids chat)"
for id in retroarch dolphinemu pcsx2; do assert_false "no console emulator $id" grep -qx "$id" <<<"$(catalog_ids gaming)"; done
for id in cpp python node java rust go dotnet php ruby kotlin swift; do
  assert_true "Languages offers $id" grep -qx "$id" <<<"$(catalog_ids langs)"
done
for id in claude codex gemini copilot opencode goose aider; do
  assert_true "AI agents offers $id" grep -qx "$id" <<<"$(catalog_ids ai)"
done
npm_deps=$(SOFTWARE_ITEMS="gemini"; chosen_by_source rpm)
assert_true  "an npm agent brings Node.js and npm"   grep -qx nodejs26-npm <<<"$npm_deps"
assert_eq "@google/gemini-cli" "$(SOFTWARE_ITEMS="gemini"; chosen_by_source npm)" "npm agents are installed with npm"
assert_true  "a uv tool brings uv"                   grep -qx uv <<<"$(SOFTWARE_ITEMS="aider"; chosen_by_source rpm)"
assert_true  "driver packages are checked too"       grep -qx akmod-wl <<<"$all"
assert_true  "Terra allows the drivers it carries"   grep -q '\bxone\*' <<<"$allow"
amd_main=$(DRIVER_ITEMS="amd-graphics"; main_dnf_packages)
assert_true  "a chosen driver is installed"          grep -qx mesa-vulkan-drivers <<<"$amd_main"
assert_false "AMD's codecs come by swap, not in the main transaction" grep -qx mesa-va-drivers-freeworld <<<"$amd_main"
assert_eq "zen" "$(SOFTWARE_ITEMS="firefox zen"; DEFAULT_BROWSER=zen default_for browser)" "a chosen default wins"
assert_eq "firefox" "$(SOFTWARE_ITEMS="firefox"; DEFAULT_BROWSER=zen default_for browser)" "an unticked default falls back"

amd='03:00.0 VGA compatible controller: Advanced Micro Devices, Inc. [AMD/ATI] Navi 22 [Radeon RX 6700 XT] (rev c1)'
intel='00:02.0 VGA compatible controller: Intel Corporation Alder Lake-UP3 GT2 [Iris Xe Graphics] (rev 0c)'
nvidia='01:00.0 VGA compatible controller: NVIDIA Corporation AD107M [GeForce RTX 4060 Max-Q / Mobile] (rev a1)'
assert_true  "an AMD GPU is found"                  has_amd_gpu "$amd"
assert_true  "an AMD GPU next to NVIDIA is found"   has_amd_gpu "$amd"$'\n'"$nvidia"
assert_false "Intel graphics are not AMD"           has_amd_gpu "$intel"
assert_false "NVIDIA is not AMD"                    has_amd_gpu "$nvidia"

portals=config/xdg-desktop-portal/umbriel-portals.conf
assert_true "portals keep the package's umbriel;gtk default" grep -qx 'default=umbriel;gtk' "$portals"
assert_true "secrets go to gnome-keyring" grep -qx 'org.freedesktop.impl.portal.Secret=gnome-keyring' "$portals"
assert_true "file dialogs are Luciole's, GTK's as fallback" grep -qx 'org.freedesktop.impl.portal.FileChooser=luciole;gtk' "$portals"
assert_true "Plasma keeps passwords in gnome-keyring too" \
  grep -qx 'org.freedesktop.impl.portal.Secret=gnome-keyring' config/xdg-desktop-portal/kde-portals.conf
assert_true "gnome-keyring ships that portal" grep -qx gnome-keyring <<<"$(printf '%s\n' "${DNF_DESKTOP[@]}")"
# Replaced packages that something else still needs stay (fresh install: Luciole needs ffmpegthumbnailer).
# shellcheck disable=SC2032 # only the test calls the fake, never through sudo
rpm() { # fake: --whatrequires NAME
  case "$3" in
    ffmpegthumbnailer) echo luciole ;;
    tumbler) echo Thunar ;;
    Thunar) echo thunar-volman ;;
    *) echo "no package requires $3" ;;
  esac
}
assert_eq "qview" "$(not_required_elsewhere ffmpegthumbnailer qview)" "a replaced package Luciole needs is not removed"
assert_eq $'Thunar\ntumbler\nthunar-volman' "$(not_required_elsewhere Thunar tumbler thunar-volman)" "packages that only need each other are removed together"
assert_eq "" "$(not_required_elsewhere tumbler)" "tumbler stays while Thunar is installed"
unset -f rpm

# Renamed packages are swapped, only when installed and wanted.
# shellcheck disable=SC2032 # only the test calls the fake, never through sudo
rpm() { [[ " umbriel-nightly opencode " == *" $2 "* ]]; }
sudo() { echo "$*"; }
assert_eq "dnf swap -y --allowerasing umbriel-nightly umbriel" "$(SOFTWARE_ITEMS="umbriel luciole kitty" swap_renamed_packages)" "a nightly Umbriel becomes the release"
assert_eq "dnf swap -y --allowerasing opencode opencode-cli" "$(SOFTWARE_ITEMS="niri opencode" swap_renamed_packages)" "an unticked Umbriel stays as it is"
unset -f rpm sudo
assert_true "Aider brings the Python it needs" grep -qx python3.12 <<<"$(SOFTWARE_ITEMS=aider chosen_by_source rpm)"

# DBeaver and LocalSend moved from Flathub to Terra: the connections come along, nothing is overwritten or removed.
assert_true "DBeaver comes from Terra" grep -qx dbeaver-bin <<<"$(all_by_source terra)"
assert_true "LocalSend comes from Terra" grep -qx localsend-bin <<<"$(all_by_source terra)"
(
  HOME=$(mktemp -d) before=$FAILS
  STATE_DIR="$HOME/state" SOFTWARE_ITEMS="dbeaver"
  # shellcheck disable=SC2032 # only the test calls the fake, never through sudo
  flatpak() { [[ "$1" == info ]]; }
  mkdir -p "$HOME/.var/app/io.dbeaver.DBeaverCommunity/data/DBeaverData"
  echo mine >"$HOME/.var/app/io.dbeaver.DBeaverCommunity/data/DBeaverData/connections"
  out=$(moved_flatpaks 2>&1)
  assert_eq mine "$(cat "$HOME/.local/share/DBeaverData/connections")" "DBeaver's connections are copied"
  assert_true "and the Flatpak's stay" test -f "$HOME/.var/app/io.dbeaver.DBeaverCommunity/data/DBeaverData/connections"
  assert_true "it says how to remove the Flatpak" grep -q "flatpak uninstall io.dbeaver.DBeaverCommunity" <<<"$out"
  assert_false "an app that isn't chosen is not mentioned" grep -q localsend <<<"$out"
  assert_eq "" "$(moved_flatpaks 2>&1)" "only once"
  rm -f "$STATE_DIR/moved-flatpak-dbeaver"; echo new >"$HOME/.local/share/DBeaverData/connections"; moved_flatpaks 2>/dev/null
  assert_eq new "$(cat "$HOME/.local/share/DBeaverData/connections")" "existing connections are never overwritten"
  rm -rf "$HOME"
  [[ $FAILS -eq $before ]]
) || FAILS=$((FAILS + 1))


# One missing package: dnf refuses the whole transaction, so the desktop goes in first and each app on its own.
one_by_one() {
  bash -c 'set -Eeuo pipefail
    source lib/common.sh; for l in lib/*.sh; do [[ $l == lib/common.sh ]] || source "$l"; done
    STATE_DIR=$1 SOFTWARE_ITEMS="umbriel ghostty firefox plasma obsidian" DRIVER_ITEMS="intel-graphics" DEFAULT_SESSION=umbriel STEP_FN=install_packages
    sudo() { echo "$*" >>"$LOG"; [[ " $* " != *" $BROKEN "* ]]; }
    rpm() { return 1; }; remove_replaced_apps() { :; }; swap_renamed_packages() { :; }
    LOG=$1/log BROKEN=$2; mkdir -p "$1"; : >"$LOG"
    install_packages; echo "end: $(failed_labels | tr "\n" ,)"' _ "$1" "$2" 2>/dev/null
}
t=$(mktemp -d)
assert_eq "end: " "$(one_by_one "$t/a" nothing)" "with every package there nothing is listed"
assert_eq "1" "$(grep -c ' ghostty' "$t/a/log")" "and the apps go in with one transaction"
assert_eq "end: Ghostty," "$(one_by_one "$t/b" ghostty)" "one broken app is listed, the install goes on"
assert_true "the other apps are still installed" grep -qx 'dnf install -y firefox' "$t/b/log"
assert_true "the drivers too" grep -q '^dnf install -y intel-media-driver' "$t/b/log"
assert_eq "end: KDE Plasma," "$(one_by_one "$t/c" kwin)" "a broken fallback desktop doesn't stop it either"
assert_eq "" "$(one_by_one "$t/d" umbriel)" "without the compositor the install stops"
assert_eq "" "$(one_by_one "$t/e" noctalia)" "and without Noctalia"

# Flathub: one app missing, the others are installed.
(
  before=$FAILS STATE_DIR="$t/f" SOFTWARE_ITEMS="obsidian joplin" STEP_FN=install_flatpaks
  # shellcheck disable=SC2032 # only the test calls the fakes
  sudo() { echo "$*" >>"$t/flat"; [[ "$*" != *obsidian* && "$*" != *Obsidian* ]]; }
  flatpak() { [[ "$1" != info ]]; }
  moved_flatpaks() { :; }
  install_flatpaks 2>/dev/null
  assert_eq "Obsidian" "$(failed_labels)" "a Flatpak that fails is listed"
  assert_true "the other one is installed" grep -q 'flathub net.cozic.joplin_desktop$' "$t/flat"
  [[ $FAILS -eq $before ]]
) || FAILS=$((FAILS + 1))
rm -rf "$t"
finish
