## What's in this release

Auto-generated first release of GGDD Extractor.

### Highlights

- SwiftUI macOS app with NSVisualEffectView glassmorphism
- XOR+base64 decrypt for GGDD's local subscription cache
- Built-in BSD socket HTTP server (127.0.0.1:8765)
- Three-button UI: extract / start / stop
- Status bar menu entry
- Auto-cleanup on app quit

### Usage

1. Open `GGDDExtractor.app` (you may need to allow in System Settings → Privacy)
2. Click **① 提取并解密订阅** — reads GGDD's encrypted cache and writes `~/ggdd-serve/ggdd-subscription.yaml`
3. Click **② 启动 HTTP 服务** — starts local server on 127.0.0.1:8765
4. In Clash Verge: Subscription → New → URL: `http://127.0.0.1:8765/ggdd-subscription.yaml`

### Security note

The XOR key GGDD uses is shipped as a hardcoded command-line argument to mihomo, so the same for every client. Treat your subscription as public to anyone who can run `ps aux`.
