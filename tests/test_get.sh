#!/usr/bin/env bash
# The one-line install: refuses systems the installer doesn't support, downloads once, updates after that.
set -uo pipefail
cd "$(dirname "$0")/.." || exit 1
source tests/lib.sh
if [[ $EUID -eq 0 ]]; then echo "skipped: get.sh refuses to run as root"; finish; exit 0; fi

T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT
export HOME="$T/home" REPO_URL="$T/origin" OS_RELEASE="$T/os-release" GIT_CONFIG_GLOBAL="$T/gitconfig"
unset XDG_DATA_HOME
mkdir -p "$HOME" "$T/origin"
git config --global user.name test
git config --global user.email test@example.invalid
target="$HOME/.local/share/noctalia-starter-fedora"
release() { printf 'ID=%s\nVERSION_ID=%s\n' "$1" "$2" >"$OS_RELEASE"; }
publish() { # TEXT: a new version of the project, whose installer prints TEXT and its options
  printf '#!/usr/bin/env bash\necho "%s $*"\n' "$1" >"$T/origin/install.sh"
  chmod +x "$T/origin/install.sh"
  git -C "$T/origin" add install.sh
  git -C "$T/origin" commit -q -m "$1"
}
get() { bash get.sh "$@" </dev/null 2>&1; }
git -C "$T/origin" init -q -b main
publish one

release ubuntu 26.04
assert_true "another distribution is refused" grep -q "made for Fedora 45" <<<"$(get)"
release fedora 44
assert_true "Fedora 44 is refused" grep -q "needs Fedora 45 or newer" <<<"$(get)"
assert_false "a refused system gets no download" test -e "$target"

release fedora 45
assert_eq "one --dry-run" "$(get --dry-run | tail -1)" "the first run downloads the project and starts the installer with its options"
publish two
assert_eq "two " "$(get | tail -1)" "the next run updates it first"
assert_eq "two " "$(bash <get.sh 2>&1 | tail -1)" "it also works piped into bash"
echo "changed" >>"$target/install.sh"
publish three
out=$(get)
assert_true "with changed files it says so" grep -q "Couldn't update it" <<<"$out"
assert_true "and uses what is there" grep -q "^two" <<<"$out"

rm -rf "$target"
mkdir -p "$target"
assert_true "a folder that isn't a download is left alone" grep -q "wasn't downloaded with git" <<<"$(get)"
# The project was called fedora-noctalia-setup before 1.2: a download from then is used, never a second one.
rm -rf "$target"
old="$HOME/.local/share/fedora-noctalia-setup"
git clone -q "$T/origin" "$old"
publish four
assert_eq "four " "$(get | tail -1)" "a download under the old name is updated"
assert_false "and stays the only one" test -e "$target"
rm -rf "$old"
# The project's history was replaced once (December 2026), so a download from before can't simply be pulled.
rewrite() { git -C "$T/origin" commit -q --amend --reset-author --date="2020-01-0$1T00:00:00" -m "rewritten $1"; }
get >/dev/null # the version that is replaced
rewrite 1
publish five
assert_eq "five " "$(get | tail -1)" "a download with the old history gets the new one"
assert_eq "" "$(git -C "$target" status --porcelain)" "and is clean after that"
rewrite 2
echo "changed" >>"$target/install.sh"
publish six
assert_true "files you changed there stay" grep -q "Couldn't update it" <<<"$(get)"
assert_true "and are kept" grep -qx changed "$target/install.sh"
git -C "$target" commit -qam "my own change"
assert_true "a commit of your own stays too" grep -q "Couldn't update it" <<<"$(get)"
assert_eq "my own change" "$(git -C "$target" log -1 --format=%s)" "and is still the newest"
rm -rf "$target"
# Cut off anywhere, the script does nothing: only its last line starts it.
rm -rf "$target"
head -n -1 get.sh >"$T/cut.sh"
bash "$T/cut.sh" >/dev/null 2>&1
assert_false "a download cut off halfway runs nothing" test -e "$target"
finish
