#!/usr/bin/env bash
# build-icon.sh — produce AppIcon.icns from AppIcon.png
# Usage: ./scripts/build-icon.sh
# Output: AppIcon.icns (ready to drop into Contents/Resources/)
set -eo pipefail

cd "$(dirname "$0")/.."
ROOT="$(pwd)"
ICONSET="$(mktemp -d)/AppIcon.iconset"
SRC="$ROOT/AppIcon.png"

if [[ ! -f "$SRC" ]]; then
  echo "❌ $SRC not found" >&2
  exit 1
fi

mkdir -p "$ICONSET"

# Apple App Icon sizes (macOS 11+)
# https://developer.apple.com/design/human-interface-guidelines/app-icons
SIZES=(
  "icon_16x16:16"
  "icon_16x16@2x:32"
  "icon_32x32:32"
  "icon_32x32@2x:64"
  "icon_128x128:128"
  "icon_128x128@2x:256"
  "icon_256x256:256"
  "icon_256x256@2x:512"
  "icon_512x512:512"
  "icon_512x512@2x:1024"
)

for entry in "${SIZES[@]}"; do
  name="${entry%%:*}"
  size="${entry##*:}"
  sips -z "$size" "$size" "$SRC" --out "$ICONSET/$name.png" >/dev/null
done

iconutil -c icns "$ICONSET" -o "$ROOT/AppIcon.icns"
rm -rf "$(dirname "$ICONSET")"

echo "✅ wrote $ROOT/AppIcon.icns"
ls -lh "$ROOT/AppIcon.icns"
