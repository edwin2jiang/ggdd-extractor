import Foundation

/// Lightweight HTTP/1.0 server that serves a single yaml file at `/ggdd-subscription.yaml`.
/// We implement just enough HTTP to satisfy Clash Verge's subscription downloader.
public final class LocalHTTPServer {
    private let fileURL: URL
    let port: UInt16
    private var listener: FileHandle?
    private(set) public var isRunning: Bool = false
    public var url: URL { URL(string: "http://127.0.0.1:\(port)/\(fileURL.lastPathComponent)")! }

    public init(fileURL: URL, port: UInt16 = 8765) {
        self.fileURL = fileURL
        self.port = port
    }

    public func start() throws {
        guard !isRunning else { return }
        let socket = socket(AF_INET, SOCK_STREAM, 0)
        guard socket >= 0 else { throw NSError(domain: "HTTPServer", code: 1) }
        var opt: Int32 = 1
        setsockopt(socket, SOL_SOCKET, SO_REUSEADDR, &opt, socklen_t(MemoryLayout<Int32>.size))

        var addr = sockaddr_in()
        addr.sin_len = UInt8(MemoryLayout<sockaddr_in>.size)
        addr.sin_family = sa_family_t(AF_INET)
        addr.sin_port = UInt16(port).bigEndian
        addr.sin_addr.s_addr = inet_addr("127.0.0.1")

        let bindRes = withUnsafePointer(to: &addr) {
            $0.withMemoryRebound(to: sockaddr.self, capacity: 1) {
                bind(socket, $0, socklen_t(MemoryLayout<sockaddr_in>.size))
            }
        }
        if bindRes != 0 {
            close(socket)
            throw NSError(domain: "HTTPServer", code: 2, userInfo: [
                NSLocalizedDescriptionKey: "Bind failed on port \(port) (maybe in use)"
            ])
        }
        if listen(socket, 16) != 0 {
            close(socket)
            throw NSError(domain: "HTTPServer", code: 3)
        }

        let fh = FileHandle(fileDescriptor: socket, closeOnDealloc: true)
        self.listener = fh
        self.isRunning = true
        DispatchQueue.global(qos: .utility).async { [weak self] in
            self?.acceptLoop(fd: socket)
        }
    }

    public func stop() {
        listener?.closeFile()
        listener = nil
        isRunning = false
    }

    private func acceptLoop(fd: Int32) {
        while isRunning {
            let client = accept(fd, nil, nil)
            if client < 0 { break }
            DispatchQueue.global(qos: .utility).async { [weak self] in
                self?.handleClient(client)
            }
        }
    }

    private func handleClient(_ fd: Int32) {
        defer { close(fd) }
        var buf = [UInt8](repeating: 0, count: 2048)
        let n = read(fd, &buf, buf.count)
        guard n > 0 else { return }
        let req = String(bytes: buf.prefix(n), encoding: .utf8) ?? ""
        let pathLine = req.split(separator: "\r\n").first.map(String.init) ?? ""
        let path = pathLine.split(separator: " ").dropFirst().first.map(String.init) ?? "/"

        let data: Data
        var status = "200 OK"
        var contentType = "text/yaml; charset=utf-8"

        if path.hasSuffix(".yaml") {
            data = (try? Data(contentsOf: fileURL)) ?? Data()
        } else if path == "/" {
            data = """
            GGDD subscription server running.\n
            GET /\(fileURL.lastPathComponent) to download.\n
            """.data(using: .utf8)!
        } else {
            status = "404 Not Found"
            contentType = "text/plain"
            data = "not found".data(using: .utf8)!
        }

        var header = "HTTP/1.0 \(status)\r\n"
        header += "Content-Type: \(contentType)\r\n"
        header += "Content-Length: \(data.count)\r\n"
        header += "Connection: close\r\n\r\n"
        var resp = Data(header.utf8)
        resp.append(data)
        _ = resp.withUnsafeBytes { write(fd, $0.baseAddress, resp.count) }
    }
}
