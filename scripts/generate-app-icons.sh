#!/usr/bin/env bash
#
# generate-app-icons.sh — LifeOS brand & app-icon pipeline (Doc 09, Guard 3).
#
# Master source (design/logo/):
#   lifeos-vector.svg            — canonical vector mark (L-orbit gold stroke +
#                                  Sanctuary-Teal north star), transparent ground
#   lifeos-mark.png              — transparent raster master (rendered from the
#                                  vector, alpha-recentered; regenerated if absent)
#
# Outputs (design/logo/):
#   lifeos-logo-dark.png / lifeos-logo-light.png — composed 2048 masters
#   exports/          — 1024 reference renders (dark/light/mark + wordmark reference)
#   ios/AppIcon.appiconset/      — iOS icon set + Contents.json
#   macos/AppIcon.appiconset/    — macOS icon set + Contents.json
#   android/mipmap-*/            — launcher + round icons (48-192)
#   android/adaptive/            — adaptive foreground/background (1080)
#   web/favicon-*.png            — 16/32/48
#
# Usage: scripts/generate-app-icons.sh
# Requires: macOS sips, qlmanage, swiftc (builds scripts/icon_tool on first run).

set -euo pipefail
REPO="$(cd "$(dirname "$0")/.." && pwd)"
LOGO="$REPO/design/logo"
TOOL="$REPO/scripts/icon_tool"

for bin in sips swiftc; do
  command -v "$bin" >/dev/null || { echo "missing dependency: $bin"; exit 1; }
done
[[ -f "$LOGO/lifeos-vector.svg" || -f "$LOGO/lifeos-mark.png" ]] || {
  echo "missing master: design/logo/lifeos-vector.svg"; exit 1; }

# ── build the CoreGraphics helper once ──
[[ -x "$TOOL" ]] || { echo "building icon_tool…"; swiftc -O "$REPO/scripts/icon_tool.swift" -o "$TOOL"; }

# ── resolve the transparent mark master (SVG rasterized natively in Swift) ──
MARK_SRC="$LOGO/lifeos-mark.png"
[[ -f "$MARK_SRC" ]] || MARK_SRC="$LOGO/lifeos-vector.svg"
CENTERED="$LOGO/.mark-centered.png"
"$TOOL" center "$MARK_SRC" "$CENTERED" 2048 >/dev/null

mk() { mkdir -p "$1"; }
# compose <out.png> <size> <rrgghb> <scalePct> — centered mark on solid brand ground
compose() { "$TOOL" padbg "$CENTERED" "$1" "$2" "$3" "$4" >/dev/null; }

DARK="#0E0E10"    # Obsidian Sanctuary (Doc 01 §3)
LIGHT="#FAF9F0"   # Warm Paper (Doc 01 §3)

# ── composed brand masters + reference exports ──
compose "$LOGO/lifeos-logo-dark.png" 2048 "$DARK" 62
compose "$LOGO/lifeos-logo-light.png" 2048 "$LIGHT" 62
mk "$LOGO/exports"
compose "$LOGO/exports/lifeos-1024-dark.png" 1024 "$DARK" 62
compose "$LOGO/exports/lifeos-1024-light.png" 1024 "$LIGHT" 62
"$TOOL" padbg "$CENTERED" "$LOGO/exports/lifeos-mark-1024.png" 1024 "$DARK" 62 >/dev/null
[[ -f "$LOGO/reference/lifeos-logo-dark.svg" ]] && \
  cp "$LOGO/reference/lifeos-logo-dark.svg" "$LOGO/exports/lifeos-wordmark-reference.svg"

# ── iOS AppIcon.appiconset ──
mk "$LOGO/ios/AppIcon.appiconset"
IOS=(20 29 40 58 60 76 80 87 120 152 167 180 1024)
for s in "${IOS[@]}"; do compose "$LOGO/ios/AppIcon.appiconset/AppIcon-${s}.png" "$s" "$DARK" 62; done
python3 - "$LOGO/ios/AppIcon.appiconset" <<'PYEOF'
import json, sys, os
d = sys.argv[1]
sizes = [("20","1x","iphone"),("20","2x","iphone"),("20","3x","iphone"),("29","1x","iphone"),("29","2x","iphone"),("29","3x","iphone"),("40","1x","iphone"),("40","2x","iphone"),("40","3x","iphone"),("60","2x","iphone"),("60","3x","iphone"),("29","1x","ipad"),("29","2x","ipad"),("40","1x","ipad"),("40","2x","ipad"),("76","1x","ipad"),("76","2x","ipad"),("83.5","2x","ipad"),("1024","1x","ios-marketing")]
imgs = []
for size, scale, idiom in sizes:
    px = int(float(size) * (int(scale[0]) if scale != "1x" else 1))
    imgs.append({"filename": f"AppIcon-{px}.png", "idiom": idiom, "scale": scale, "size": f"{size}x{size}"})
json.dump({"images": imgs, "info": {"author": "xcode", "version": 1}},
          open(os.path.join(d, "Contents.json"), "w"), indent=2)
PYEOF

# ── macOS AppIcon.appiconset ──
mk "$LOGO/macos/AppIcon.appiconset"
MAC=(16 32 64 128 256 512)
for s in "${MAC[@]}"; do
  compose "$LOGO/macos/AppIcon.appiconset/AppIcon-${s}.png" "$s" "$DARK" 62
  compose "$LOGO/macos/AppIcon.appiconset/AppIcon-$((s*2)).png" $((s*2)) "$DARK" 62
done
python3 - "$LOGO/macos/AppIcon.appiconset" <<'PYEOF'
import json, sys, os
d = sys.argv[1]
imgs = []
for size, scale in [(16,"1x"),(16,"2x"),(32,"1x"),(32,"2x"),(128,"1x"),(128,"2x"),(256,"1x"),(256,"2x"),(512,"1x"),(512,"2x")]:
    px = size * (2 if scale == "2x" else 1)
    imgs.append({"filename": f"AppIcon-{px}.png", "idiom": "mac", "scale": scale, "size": f"{size}x{size}"})
imgs.append({"filename": "AppIcon-1024.png", "idiom": "mac", "scale": "1x", "size": "512x512"})
json.dump({"images": imgs, "info": {"author": "xcode", "version": 1}},
          open(os.path.join(d, "Contents.json"), "w"), indent=2)
PYEOF

# ── Android launchers + adaptive layers ──
DPI=(mdpi:48 hdpi:72 xhdpi:96 xxhdpi:144 xxxhdpi:192)
for kv in "${DPI[@]}"; do
  d="${kv%%:*}"; s="${kv##*:}"
  mk "$LOGO/android/mipmap-$d"
  compose "$LOGO/android/mipmap-$d/ic_launcher.png" "$s" "$DARK" 62
  compose "$LOGO/android/mipmap-$d/ic_launcher_round.png" "$s" "$DARK" 62  # ground = circle-masked at OS level
done
mk "$LOGO/android/adaptive"
compose "$LOGO/android/adaptive/ic_launcher_foreground.png" 1080 "$DARK" 50
compose "$LOGO/android/adaptive/ic_launcher_background.png" 1080 "$DARK" 100

# ── web favicons ──
mk "$LOGO/web"
for s in 16 32 48; do compose "$LOGO/web/favicon-$s.png" "$s" "$DARK" 80; done

rm -f "$CENTERED"
echo "✔ icons generated:"
echo "   $LOGO/exports/  $LOGO/ios/  $LOGO/macos/  $LOGO/android/  $LOGO/web/"
