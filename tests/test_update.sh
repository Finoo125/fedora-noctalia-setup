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
finish
