#!/usr/bin/env bash
# The looks' pointers: complete XCursor themes. Skipped without python3-cairo (GitHub's Ubuntu).
set -uo pipefail
cd "$(dirname "$0")/.." || exit 1
source tests/lib.sh
if ! python3 -c 'import cairo' 2>/dev/null; then echo "skipped: no python3-cairo"; exit 0; fi
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
# shellcheck disable=SC2016 # expanded by that bash
assert_eq "Hotaru-pointer Hanami-pointer Mocha-pointer Hearth-pointer GoldenHour-pointer Glass-pointer Graphite-pointer" "$(bash -c 'source lib/looks.sh; echo "$LOOK_OWN_CURSORS"')" "the pointers looks can name"
for pointer in Hotaru-pointer Hanami-pointer Mocha-pointer Hearth-pointer GoldenHour-pointer Glass-pointer Graphite-pointer; do
  assert_true "$pointer is drawn" python3 -B extras/looks/pointer.py "$pointer" "$tmp"
  cursors="$tmp/$pointer/cursors"
  for name in default left_ptr pointer hand2 text xterm wait watch progress left_ptr_watch crosshair move fleur grab grabbing \
    not-allowed no-drop help copy alias context-menu cell vertical-text zoom-in zoom-out all-scroll col-resize row-resize \
    {n,e,s,w,ne,nw,se,sw,ew,ns,nesw,nwse}-resize; do
    assert_true "$pointer has $name" test -f "$cursors/$name"
  done
  assert_eq "" "$(find "$cursors" -xtype l)" "every other name leads to a picture"
  assert_eq "ok" "$(python3 -I - "$cursors" <<'PY'
import os, struct, sys
for name in os.listdir(sys.argv[1]):
    data = open(os.path.join(sys.argv[1], name), "rb").read()
    magic, head, _, count = struct.unpack_from("<4s3I", data)
    assert magic == b"Xcur" and head == 16, name
    sizes = {}
    for i in range(count):
        kind, size, at = struct.unpack_from("<3I", data, 16 + 12 * i)
        _, k, s, _, w, h, x, y, delay = struct.unpack_from("<9I", data, at)
        assert kind == k == 0xFFFD0002 and s == size == w == h and x < w and y < h, name
        pixels = data[at + 36:at + 36 + w * h * 4]
        assert len(pixels) == w * h * 4 and any(pixels), name
        assert all(pixels[p] <= pixels[p + 3] for p in range(0, len(pixels), 4)), name + " isn't premultiplied"
        sizes.setdefault(size, []).append(delay)
    assert sorted(sizes) in ([24, 32, 48, 64, 96], [24, 48, 72, 96]), name
    moving = name in ("wait", "watch", "progress", "left_ptr_watch")
    assert not moving or all(len(d) > 1 and all(d) for d in sizes.values()), name
print("ok")
PY
)" "every size, hot spots inside, busy ones move"
done
assert_false "another name is refused" python3 -B extras/looks/pointer.py Nope "$tmp" 2>/dev/null
finish
