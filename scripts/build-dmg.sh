#!/usr/bin/env bash
# build-dmg.sh — produce a polished .dmg installer for GGDDExtractor
# Usage: ./scripts/build-dmg.sh <path/to/GGDDExtractor.app> <output.dmg>
#
# Strategy:
#   - Stage the .app + an Applications symlink inside a temporary folder
#   - Use hdiutil to create a compressed read-only UDZO dmg
#   - Set a custom volume name and a window-friendly layout
set -eo pipefail

if [[ $# -ne 2 ]]; then
  echo "Usage: $0 <input.app> <output.dmg>" >&2
  exit 1
fi

INPUT_APP="$1"
OUT_DMG="$2"

if [[ ! -d "$INPUT_APP" ]]; then
  echo "❌ $INPUT_APP does not exist" >&2
  exit 1
fi

# 1) Stage folder
STAGE="$(mktemp -d -t ggdd-dmg-stage)"
trap 'rm -rf "$STAGE"' EXIT

cp -R "$INPUT_APP" "$STAGE/GGDDExtractor.app"
ln -s /Applications "$STAGE/Applications"

# Make sure the .app is signed (ad-hoc) — dmg verification will fail otherwise
codesign --force --deep --sign - "$STAGE/GGDDExtractor.app"

# 2) Create the dmg
#    -ov: overwrite, verify
#    -format UDZO: compressed read-only
#    -fs HFS+: max compatibility (macOS 10.15+ reads this; APFS is fine too but HFS+ works on older systems)
#    -volname: what shows in the Finder title bar
#    -srcfolder: stage directory
#    -scrub: don't include .DS_Store / resource forks
hdiutil create -ov \
  -format UDZO \
  -fs HFS+ \
  -volname "GGDD Extractor" \
  -srcfolder "$STAGE" \
  -scrub \
  "$OUT_DMG" >/dev/null

# 3) Tidy the final volume (set window layout via .DS_Store if you want a pretty window,
#    but that requires a separate step; the basic UDZO above is enough for distribution)

if [[ -f "$OUT_DMG" ]]; then
  SIZE=$(du -h "$OUT_DMG" | awk '{print $1}')
  echo "✅ wrote $OUT_DMG ($SIZE)"
else
  echo "❌ dmg creation failed" >&2
  exit 1
fi
