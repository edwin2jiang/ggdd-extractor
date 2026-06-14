# Changelog

All notable changes to GGDD Extractor will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [v1.1.0] - 2026-06-14

### Added
- **Custom app icon** (1024×1024 master PNG → multi-size `AppIcon.icns`):
  - Purple-to-blue diagonal gradient background
  - White rounded "card" representing the encrypted config
  - Tilted key glyph in deep purple (`#4C34C4`) representing decryption
  - Three accent sparkles for depth
  - Apple-style inner border + drop shadow
- `scripts/gen-icon.py` — generates the master 1024×1024 PNG with PIL
- `scripts/build-icon.sh` — produces 10-size `AppIcon.icns` via `sips` + `iconutil`
- `Info.plist`: added `CFBundleIconFile` / `CFBundleIconName` keys
- CI workflow now runs `build-icon.sh` and embeds the icns into `Contents/Resources/`

## [v1.2.0] - 2026-06-14

### Added
- **DMG installer** (`.dmg`) as a release artifact alongside the `.zip`
  - Drag-and-drop install: open `.dmg` → drag `GGDDExtractor.app` into the `Applications` shortcut
  - Built with stock `hdiutil` (no `brew install create-dmg` required on the CI runner)
  - `scripts/build-dmg.sh` stages the `.app` + an `Applications` symlink and produces a compressed UDZO image
  - CI smoke test: mount → list → unmount to make sure the dmg is valid

## [v1.0.0] - 2026-06-14

### Added
- Initial release
- SwiftUI macOS app with NSVisualEffectView glassmorphism on macOS 13+
- XOR+base64 decrypt for GGDD's local subscription cache (key: `SIzLm51puIlCewdfDWCgWXQ_Kq-ST242UBEVBhKReO7guLPFH0=`)
- Built-in BSD-socket HTTP server bound to 127.0.0.1:8765
- Three-button UI: extract / start / stop
- Live log panel with timestamps
- Status bar (menu bar) quick-open entry
- Auto-cleanup of HTTP server on app quit
- Hand-rolled `.app` bundle (no Xcode project, just SwiftPM + plist)
