#!/usr/bin/env bash
# Makes the installer's look previews (config/noctalia/previews/NAME.txt) from the screenshots in
# docs/screenshots/looks: "80 44", then 44 rows of 80 pixels as RRGGBB hex. The TUI draws them with half blocks, so
# it needs no image tools on a fresh system. Run it after a look's screenshot changes (needs ImageMagick).
set -euo pipefail
cd "$(dirname "$0")/.."
w=80 h=44
mkdir -p config/noctalia/previews
for f in config/noctalia/presets/*.toml; do
  name=$(basename "$f" .toml)
  {
    echo "$w $h"
    magick "docs/screenshots/looks/$name.jpg" -resize "${w}x${h}!" -depth 8 rgb:- | od -An -v -tx1 -w$((w * 3)) | tr -d ' '
  } >"config/noctalia/previews/$name.txt"
done
