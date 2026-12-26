#!/usr/bin/env bash
set -uo pipefail
cd "$(dirname "$0")/.." || exit 1
source tests/lib.sh

update=$(cat bin/update)
assert_true "firmware updates never reboot in the middle of update" grep -qF 'fwupdmgr update -y --no-reboot-check' <<<"$update"
# Leftovers are only removed after a yes: never unattended, and dnf and flatpak show their list first.
assert_false "dnf autoremove never answers for you" grep -qE 'dnf autoremove.*(-y|--assumeyes)' <<<"$update"
assert_false "flatpak never removes runtimes without asking" grep -qE 'flatpak uninstall --unused.*(-y|--assumeyes|--noninteractive)' <<<"$update"
# shellcheck disable=SC2016 # the pattern is the script's text, not an expansion
assert_true "unattended runs skip the leftovers" grep -qF 'if [[ -z "${ASSUME:-}" && -t 0 ]]; then' <<<"$update"

# The new name: downloads from before 1.2 get the new address, others are left alone.
source lib/common.sh; set +eE +u
r=$(mktemp -d); trap 'rm -rf "$r"' EXIT; git -C "$r" init -q
address() { git -C "$r" remote remove origin 2>/dev/null; git -C "$r" remote add origin "$1"; new_address "$r"; git -C "$r" remote get-url origin; }
assert_eq "https://github.com/Finoo125/noctalia-starter-fedora" "$(address https://github.com/Finoo125/fedora-noctalia-setup)" "the old address becomes the new one"
assert_eq "git@github.com:Finoo125/noctalia-starter-fedora.git" "$(address git@github.com:Finoo125/fedora-noctalia-setup.git)" "over SSH too"
assert_eq "https://github.com/someone/fedora-noctalia-setup" "$(address https://github.com/someone/fedora-noctalia-setup)" "a fork keeps its address"
git -C "$r" remote remove origin
assert_true "without an address nothing happens" new_address "$r"
finish
