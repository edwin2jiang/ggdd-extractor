import Foundation

/// XOR key extracted from the GGDD desktop client mihomo process arguments.
/// Source: `ps aux | grep mihomo` -> `--xor-key SIzLm51puIlCewdfDWCgWXQ_Kq-ST242UBEVBhKReO7guLPFH0=`
public let ggddXorKey: [UInt8] = Array(
    "SIzLm51puIlCewdfDWCgWXQ_Kq-ST242UBEVBhKReO7guLPFH0=".utf8
)

/// Decrypt a GGDD base64 + XOR-encoded mihomo config file.
public func ggddDecrypt(base64Data: String) -> String? {
    guard let raw = Data(base64Encoded: base64Data) else { return nil }
    var output = [UInt8](repeating: 0, count: raw.count)
    for i in 0..<raw.count {
        output[i] = raw[i] ^ ggddXorKey[i % ggddXorKey.count]
    }
    return String(bytes: output, encoding: .utf8)
}

/// Read and decrypt the most recent GGDD profile yaml from the GGDD application support directory.
public func decryptLatestGGDDProfile() throws -> (url: URL, content: String) {
    let home = FileManager.default.homeDirectoryForCurrentUser
    let profilesDir = home
        .appendingPathComponent("Library/Application Support/GGDD/profiles")

    let fm = FileManager.default
    guard fm.fileExists(atPath: profilesDir.path) else {
        throw NSError(
            domain: "GGDD", code: 1,
            userInfo: [NSLocalizedDescriptionKey:
                "GGDD not installed (no profiles at \(profilesDir.path))"]
        )
    }

    let items = try fm.contentsOfDirectory(at: profilesDir, includingPropertiesForKeys: [.contentModificationDateKey])
    let yamls = items.filter { $0.pathExtension == "yaml" }
    guard let latest = yamls.max(by: {
        let a = (try? $0.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? .distantPast
        let b = (try? $1.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? .distantPast
        return a < b
    }) else {
        throw NSError(
            domain: "GGDD", code: 2,
            userInfo: [NSLocalizedDescriptionKey: "No .yaml profile found in GGDD profiles dir"]
        )
    }

    let base64 = try String(contentsOf: latest, encoding: .utf8)
    guard let text = ggddDecrypt(base64Data: base64) else {
        throw NSError(
            domain: "GGDD", code: 3,
            userInfo: [NSLocalizedDescriptionKey: "XOR+base64 decode failed for \(latest.lastPathComponent)"]
        )
    }

    return (latest, text)
}

/// Copy the decrypted subscription yaml to a stable location the local HTTP server serves.
public func writeSubscription(content: String) throws -> URL {
    let fm = FileManager.default
    let home = fm.homeDirectoryForCurrentUser
    let serveDir = home.appendingPathComponent("ggdd-serve", isDirectory: true)
    try fm.createDirectory(at: serveDir, withIntermediateDirectories: true)
    let outURL = serveDir.appendingPathComponent("ggdd-subscription.yaml")
    try content.data(using: .utf8)?.write(to: outURL, options: .atomic)
    return outURL
}
