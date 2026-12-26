#!/usr/bin/env bash
# The documentation stays in step with the code: links resolve, every look and every default keybinding is listed.
# shellcheck disable=SC2016 # the backticks in the patterns are markdown, not commands
set -uo pipefail
cd "$(dirname "$0")/.." || exit 1
source tests/lib.sh

# anchors FILE -> the names GitHub gives the file's headings in links
anchors() { sed -n 's/^##* //p' "$1" | tr '[:upper:]' '[:lower:]' | sed -E 's/[^a-z0-9 _-]//g; s/ /-/g'; }
for f in README.md docs/*.md .github/CONTRIBUTING.md; do
  while read -r link; do
    target="$(dirname "$f")/${link%%#*}"
    if [[ "$link" == \#* ]]; then target=$f; fi
    assert_true "$f links to an existing $link" test -e "$target"
    if [[ "$link" == *#* ]]; then
      assert_true "$f: the heading of $link exists" grep -qxF "${link#*#}" <<<"$(anchors "$target")"
    fi
  done < <(grep -oE '\]\(([^):#]+\.(md|sh))?(#[^)]*)?\)' "$f" | sed -E 's/^\]\(//; s/\)$//')
done
for f in docs/*.md; do
  [[ "$f" == docs/README.md ]] && continue
  assert_true "the documentation's start page lists $f" grep -qF "](${f#docs/})" docs/README.md
done
command='bash <(curl -fsSL https://raw.githubusercontent.com/Finoo125/noctalia-starter-fedora/main/get.sh)'
for f in README.md docs/installer.md get.sh; do
  assert_true "$f has the one-line install" grep -qF "$command" "$f"
done

for p in config/noctalia/presets/*.toml; do
  name=$(basename "$p" .toml)
  assert_true "the looks guide lists $name" grep -q "^| \`$name\` |" docs/looks.md
done
while read -r name; do
  assert_true "the looks guide's $name exists" test -f "config/noctalia/presets/$name.toml"
done < <(sed -n 's/^| `\([a-z]*\)` |.*/\1/p' docs/looks.md)
for p in config/noctalia/presets/*.toml; do
  name=$(basename "$p" .toml)
  assert_true "$name has a screenshot" test -f "docs/screenshots/looks/$name.jpg"
  assert_true "the README shows $name" grep -qF "docs/screenshots/looks/$name.jpg" README.md
done
for img in docs/screenshots/looks/*.jpg; do
  assert_true "$img shows a look there is" test -f "config/noctalia/presets/$(basename "$img" .jpg).toml"
done
n=$(find config/noctalia/presets -name '*.toml' | wc -l)
assert_eq "8" "$n" "seven looks and plain Noctalia, as the texts say"
assert_true "the README says how many" grep -q 'installer and seven looks' README.md
assert_eq "" "$(grep -niE '\b(1[0-9]|ten|eleven|seventeen) looks' README.md docs/*.md)" "and nothing has the old number"
while read -r img; do
  assert_true "the README's image $img exists" test -f "$img"
done < <(grep -oE 'src="docs/[^"]+"' README.md | sed 's/^src="//; s/"$//' | sort -u)

while IFS='|' read -r id _ _ key _; do
  [[ -z "$id" || "$id" == \#* ]] && continue
  assert_true "the keybindings guide shows $id on $key" grep -qF "| \`$key\` |" docs/keybindings.md
  assert_true "the keybindings guide names $id" grep -qF "| \`$id\` |" docs/keybindings.md
done <config/keybinds.tsv
# Renamed in 1.2. The folders that hold your settings keep the first name, so an update finds them; nothing else has it.
old=$(grep -rnI 'fedora-noctalia-setup' --exclude-dir={.git,superpowers,tests} --exclude={.git,get.sh,common.sh} . |
  grep -vE '(/|/\.|/[0-9]{2}-|\\\||called )fedora-noctalia-setup' || true)
assert_eq "" "$old" "the project's old name is only left in folder and file names"
assert_true "the README has the new one" grep -qx '# Noctalia Starter for Fedora' README.md
finish
