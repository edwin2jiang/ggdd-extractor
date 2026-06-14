# GGDD Extractor

一个 macOS 桌面小工具，把 GGDD 桌面客户端（基于 Clash Meta）里**加密的本地订阅缓存**解出来，
通过本地 HTTP 服务喂给 [Clash Verge](https://github.com/clash-verge-rev/clash-verge-rev) 当订阅源。

> 整个工程是逆向 GGDD 桌面客户端的本地配置 + SwiftUI 实现的本地化工具，没有任何后端依赖。

## 它解决了什么

GGDD 桌面客户端把订阅配置用一把 XOR key 加密后塞进 mihomo 配置：
```text
mihomo --xor-config .../config.yaml --xor-key SIzLm51puIlCewdfDWCgWXQ_Kq-ST242UBEVBhKReO7guLPFH0=
```

其它客户端（包括 Clash Verge）**没法直接复用**这份配置，因为：
1. 配置文件是 XOR 加密的，Clash Verge 读不出来
2. GGDD 自己的"订阅链接"是自研的加密 API，URL 不是 http(s) 开头的，Clash Verge 不认

这个工具做三件事：
1. **解** —— XOR + base64 解开 GGDD 的本地配置缓存
2. **存** —— 把解密后的 Clash Meta yaml 写到 `~/ggdd-serve/`
3. **起** —— 内置一个本地 HTTP server（127.0.0.1:8765）把这个 yaml 暴露出来

然后 Clash Verge 里**新建**一个订阅，URL 填 `http://127.0.0.1:8765/ggdd-subscription.yaml` 就行。

## 怎么用

### 跑源码（推荐先这样试）

需要 macOS 13+、Xcode Command Line Tools（自带 `swift`）。

```bash
cd GGDDExtractor
swift build -c release
.build/release/GGDDExtractor
```

### 用打包好的 app

**方式 A：DMG 安装（推荐）** —— 从 [Releases](https://github.com/edwin2jiang/ggdd-extractor/releases) 下载 `.dmg`：

1. 双击 `.dmg` 打开
2. 把 `GGDDExtractor.app` 拖进窗口里的 `Applications` 快捷方式
3. 在 Finder 弹出设备

**方式 B：直接用 zip** —— 下载 `.zip`，解压后把 `.app` 拖进 `/Applications/`。

首次启动会弹"未识别开发者"，到 *系统设置 → 隐私与安全性* 允许一下即可。

### 配合 Clash Verge

1. 打开 GGDD Extractor
2. 点 **① 提取并解密订阅**（看日志确认 28 个节点出来了）
3. 点 **② 启动 HTTP 服务**
4. 点 **复制** 把 URL 拷出来
5. 打开 Clash Verge → 订阅 → 新建 → 粘 URL → 确认

## 截图

主窗口：

- 玻璃感 SwiftUI 风格
- 三个按钮：提取 / 启动 / 停止
- 状态指示灯（未运行 / 运行中 绿色）
- 实时日志面板
- 状态栏（菜单栏）快捷入口

## 项目结构

```
ggdd-extractor/
├── GGDDExtractor/
│   ├── Package.swift
│   └── Sources/GGDDExtractor/
│       ├── App.swift               # 主窗口 + 按钮 + 日志 + 状态栏
│       ├── GGDDDecrypt.swift       # XOR+base64 解密 GGDD 加密缓存
│       └── LocalHTTPServer.swift   # 用 BSD socket 实现的轻量 HTTP server
├── scripts/
│   ├── gen-icon.py             # 生成 1024×1024 主图（PIL 手绘）
│   ├── build-icon.sh           # sips + iconutil → AppIcon.icns
│   └── build-dmg.sh            # hdiutil → AppIcon.dmg（含 .app + Applications symlink）
├── AppIcon.png                 # 图标源（1024×1024）
├── AppIcon.icns                # 多尺寸 icns（10 个尺寸，16–1024）
├── Info.plist
├── .github/workflows/release.yml
├── CHANGELOG.md
└── README.md
```

## 自定义图标

图标是手绘的（紫蓝渐变 + 白色卡片 + 倾斜的解密钥匙 + 三颗装饰星）：

```bash
# 1) 改 scripts/gen-icon.py 里的设计参数
python3 scripts/gen-icon.py           # → AppIcon.png

# 2) 生成 .icns
./scripts/build-icon.sh               # → AppIcon.icns

# 3) 重新打包 .app
#    复制 AppIcon.icns 到 GGDDExtractor.app/Contents/Resources/
```

## 怎么知道 XOR key 是啥

`ps aux | grep mihomo` 一查就出来——GGDD 启动 mihomo 的时候**直接把 key 当命令行参数传**：

```bash
ps aux | grep mihomo
# /Applications/GGDD.app/.../mihomo --xor-config ... --xor-key SIzLm51puIlCewdfDWCgWXQ_Kq-ST242UBEVBhKReO7guLPFH0= ...
```

⚠️ 也就是说：**这个 key 对所有 GGDD 客户端用户都是一样的**，整个 GGDD 加密方案等于零安全性。机场可以换 key 重新发版，但 key 一旦泄露就只能再换。

## 安全性

- HTTP server **只监听 127.0.0.1**，外网/同局域网访问不到
- 解密后的 yaml 落在 `~/ggdd-serve/`，权限是当前用户（macOS 默认）
- App 退出时自动 stop server，端口 8765 释放

## License

MIT

## 致谢

- [Clash Verge Rev](https://github.com/clash-verge-rev/clash-verge-rev) —— 优雅的 macOS 代理客户端
- [mihomo](https://github.com/MetaCubeX/mihomo) —— Clash Meta 内核，本工具的解谜对象
