# Changelog

All notable changes to GGDD Extractor will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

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
