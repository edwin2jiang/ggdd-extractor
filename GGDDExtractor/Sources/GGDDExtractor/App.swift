import SwiftUI
import AppKit
import Darwin

// === Entry point ===
// We don't use SwiftUI's `App` protocol because that synthesizes Settings/WindowGroup
// scenes which fight the manually-built main window. Pure NSApplication.
@main
struct GGDDExtractorApp {
    static func main() {
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        app.setActivationPolicy(.regular)
        app.run()
    }
}

// === AppDelegate (the real main window builder) ===
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var window: NSWindow!
    private var statusItem: NSStatusItem!
    private var server: LocalHTTPServer?
    private var logView: NSTextView!
    private var urlField: NSTextField!
    private var startButton: NSButton!
    private var stopButton: NSButton!
    private var statusLabel: NSTextField!

    func applicationDidFinishLaunching(_ notification: Notification) {
        buildMenu()
        buildWindow()
        buildStatusItem()
        NSApp.activate(ignoringOtherApps: true)
    }

    func applicationWillTerminate(_ notification: Notification) {
        server?.stop()
    }

    // MARK: - UI

    private func buildWindow() {
        let win = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 640, height: 520),
            styleMask: [.titled, .closable, .miniaturizable, .fullSizeContentView],
            backing: .buffered, defer: false
        )
        win.title = "GGDD Extractor"
        win.titlebarAppearsTransparent = true
        win.isMovableByWindowBackground = true
        win.center()
        win.backgroundColor = .clear

        let visualEffect = NSVisualEffectView(frame: win.contentLayoutRect)
        visualEffect.material = .underWindowBackground
        visualEffect.state = .active
        visualEffect.blendingMode = .behindWindow
        visualEffect.autoresizingMask = [.width, .height]
        win.contentView = visualEffect

        let stack = NSStackView()
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 14
        stack.edgeInsets = NSEdgeInsets(top: 20, left: 24, bottom: 20, right: 24)
        stack.translatesAutoresizingMaskIntoConstraints = false
        visualEffect.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: visualEffect.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: visualEffect.trailingAnchor),
            stack.topAnchor.constraint(equalTo: visualEffect.topAnchor),
            stack.bottomAnchor.constraint(equalTo: visualEffect.bottomAnchor)
        ])

        let title = makeLabel("GGDD Extractor", size: 22, weight: .bold)
        let subtitle = makeLabel(
            "把 GGDD 客户端的加密订阅，导出成 Clash Verge 可用的本地 URL",
            size: 12, weight: .regular, color: .secondaryLabelColor
        )

        // Row 1: extract button
        let extractBtn = makeButton(title: "① 提取并解密订阅", symbol: "arrow.down.doc.fill")
        extractBtn.target = self
        extractBtn.action = #selector(extractTapped)

        // Row 2: URL field + start/stop
        let urlLabel = makeLabel("本地订阅 URL", size: 11, weight: .semibold, color: .secondaryLabelColor)
        let urlRow = NSStackView()
        urlRow.orientation = .horizontal
        urlRow.spacing = 8
        urlRow.alignment = .centerY
        urlField = NSTextField()
        urlField.placeholderString = "http://127.0.0.1:8765/ggdd-subscription.yaml"
        urlField.isEditable = false
        urlField.bezelStyle = .roundedBezel
        urlField.font = NSFont.monospacedSystemFont(ofSize: 12, weight: .regular)
        urlField.translatesAutoresizingMaskIntoConstraints = false

        let copyBtn = makeButton(title: "复制", symbol: "doc.on.doc")
        copyBtn.target = self
        copyBtn.action = #selector(copyTapped)

        urlRow.addArrangedSubview(urlField)
        urlRow.addArrangedSubview(copyBtn)

        let startStopRow = NSStackView()
        startStopRow.orientation = .horizontal
        startStopRow.spacing = 8
        startButton = makeButton(title: "② 启动 HTTP 服务", symbol: "play.fill")
        startButton.target = self
        startButton.action = #selector(startTapped)
        stopButton = makeButton(title: "停止服务", symbol: "stop.fill")
        stopButton.target = self
        stopButton.action = #selector(stopTapped)
        stopButton.isEnabled = false
        startStopRow.addArrangedSubview(startButton)
        startStopRow.addArrangedSubview(stopButton)

        // Row 3: status
        statusLabel = makeLabel("状态：未运行", size: 12, weight: .medium, color: .secondaryLabelColor)

        // Row 4: log
        let logLabel = makeLabel("日志", size: 11, weight: .semibold, color: .secondaryLabelColor)
        let logScroll = NSScrollView()
        logScroll.hasVerticalScroller = true
        logScroll.borderType = .lineBorder
        logScroll.translatesAutoresizingMaskIntoConstraints = false
        logView = NSTextView()
        logView.isEditable = false
        logView.isRichText = false
        logView.font = NSFont.monospacedSystemFont(ofSize: 11, weight: .regular)
        logView.backgroundColor = NSColor(white: 0.0, alpha: 0.15)
        logView.textColor = .labelColor
        logView.autoresizingMask = [.width]
        logScroll.documentView = logView
        logScroll.heightAnchor.constraint(equalToConstant: 220).isActive = true

        // Row 5: footer
        let footer = makeLabel("服务只监听 127.0.0.1，安全；订阅 YAML 已写到 ~/ggdd-serve/",
                               size: 10, weight: .regular, color: .tertiaryLabelColor)

        [title, subtitle, extractBtn, urlLabel, urlRow, startStopRow, statusLabel, logLabel, logScroll, footer]
            .forEach { stack.addArrangedSubview($0) }
        stack.setCustomSpacing(20, after: subtitle)
        stack.setCustomSpacing(20, after: extractBtn)
        stack.setCustomSpacing(20, after: startStopRow)
        stack.setCustomSpacing(20, after: logLabel)

        // Force width of urlField
        urlField.widthAnchor.constraint(greaterThanOrEqualToConstant: 380).isActive = true
        urlField.widthAnchor.constraint(equalTo: urlRow.widthAnchor, constant: -90).isActive = true

        self.window = win
        win.makeKeyAndOrderFront(nil)
    }

    private func buildMenu() {
        let mainMenu = NSMenu()
        let appMenuItem = NSMenuItem()
        mainMenu.addItem(appMenuItem)
        let appMenu = NSMenu()
        appMenu.addItem(withTitle: "关于 GGDD Extractor", action: #selector(NSApplication.orderFrontStandardAboutPanel(_:)), keyEquivalent: "")
        appMenu.addItem(NSMenuItem.separator())
        appMenu.addItem(withTitle: "退出", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        appMenuItem.submenu = appMenu
        NSApp.mainMenu = mainMenu
    }

    private func buildStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        statusItem.button?.title = "🛰"
        let menu = NSMenu()
        menu.addItem(withTitle: "显示主窗口", action: #selector(showWindowTapped), keyEquivalent: "")
        menu.addItem(NSMenuItem.separator())
        menu.addItem(withTitle: "退出", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "")
        statusItem.menu = menu
    }

    @objc private func showWindowTapped() {
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    private func makeLabel(_ text: String, size: CGFloat, weight: NSFont.Weight, color: NSColor? = nil) -> NSTextField {
        let lbl = NSTextField(labelWithString: text)
        lbl.font = NSFont.systemFont(ofSize: size, weight: weight)
        if let c = color { lbl.textColor = c }
        return lbl
    }

    private func makeButton(title: String, symbol: String) -> NSButton {
        let btn = NSButton(title: title, target: nil, action: nil)
        btn.bezelStyle = .rounded
        btn.image = NSImage(systemSymbolName: symbol, accessibilityDescription: nil)
        btn.imagePosition = .imageLeft
        btn.contentTintColor = nil
        return btn
    }

    // MARK: - Actions

    @objc private func extractTapped() {
        log("🔎 开始提取 GGDD 订阅…")
        DispatchQueue.global(qos: .userInitiated).async {
            do {
                let (src, content) = try decryptLatestGGDDProfile()
                let out = try writeSubscription(content: content)
                let proxies = content.components(separatedBy: "type: ss").count - 1
                DispatchQueue.main.async {
                    self.log("✅ 读取源文件: \(src.lastPathComponent)")
                    self.log("✅ XOR+base64 解密成功（\(content.count) 字节）")
                    self.log("✅ 已写入: \(out.path)")
                    self.log("📊 节点数: \(proxies)")
                    self.urlField.stringValue = "http://127.0.0.1:8765/\(out.lastPathComponent)"
                }
            } catch {
                DispatchQueue.main.async {
                    self.log("❌ 提取失败: \(error.localizedDescription)")
                }
            }
        }
    }

    @objc private func startTapped() {
        do {
            let serveDir = FileManager.default.homeDirectoryForCurrentUser
                .appendingPathComponent("ggdd-serve/ggdd-subscription.yaml")
            if !FileManager.default.fileExists(atPath: serveDir.path) {
                log("⚠️ 还没有订阅文件，先点 ① 提取")
                return
            }
            let srv = LocalHTTPServer(fileURL: serveDir, port: 8765)
            try srv.start()
            self.server = srv
            urlField.stringValue = srv.url.absoluteString
            startButton.isEnabled = false
            stopButton.isEnabled = true
            statusLabel.stringValue = "状态：运行中（127.0.0.1:8765）"
            statusLabel.textColor = .systemGreen
            log("🚀 HTTP 服务已启动 → \(srv.url.absoluteString)")
        } catch {
            log("❌ 启动失败: \(error.localizedDescription)")
        }
    }

    @objc private func stopTapped() {
        server?.stop()
        server = nil
        startButton.isEnabled = true
        stopButton.isEnabled = false
        statusLabel.stringValue = "状态：未运行"
        statusLabel.textColor = .secondaryLabelColor
        log("🛑 HTTP 服务已停止")
    }

    @objc private func copyTapped() {
        let pb = NSPasteboard.general
        pb.clearContents()
        pb.setString(urlField.stringValue, forType: .string)
        log("📋 已复制 URL: \(urlField.stringValue)")
    }

    // MARK: - Logging

    private func log(_ msg: String) {
        let ts = DateFormatter.localizedString(from: Date(), dateStyle: .none, timeStyle: .medium)
        let line = "[\(ts)] \(msg)\n"
        DispatchQueue.main.async {
            self.logView.textStorage?.append(NSAttributedString(string: line))
            self.logView.scrollToEndOfDocument(nil)
        }
    }
}
