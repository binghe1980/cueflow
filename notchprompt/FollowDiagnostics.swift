import Foundation

/// Opt-in, numeric-only local telemetry. No text, audio, or network transport.
final class FollowDiagnostics: @unchecked Sendable {
    static let shared = FollowDiagnostics()
    let enabled = ProcessInfo.processInfo.arguments.contains("--follow-diagnostics")
    private let queue = DispatchQueue(label: "com.cueflow.follow-diagnostics", qos: .utility)
    private var handle: FileHandle?
    private var bytes = 0
    private let limit = 5 * 1024 * 1024

    private init() {
        guard enabled else { return }
        let directory = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Logs/CueFlow")
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let url = directory.appendingPathComponent("follow-\(UUID().uuidString).jsonl")
        if FileManager.default.createFile(atPath: url.path, contents: nil) {
            handle = try? FileHandle(forWritingTo: url)
        }
    }

    func record(_ event: Event, _ values: [String: Double]) {
        guard enabled else { return }
        let time = ProcessInfo.processInfo.systemUptime
        queue.async { [self] in
            guard bytes < limit, let handle else { return }
            let object: [String: Any] = ["event": event.rawValue, "time": time, "values": values]
            guard var data = try? JSONSerialization.data(withJSONObject: object, options: [.sortedKeys]) else { return }
            data.append(10)
            guard bytes + data.count <= limit else { return }
            do { try handle.write(contentsOf: data); bytes += data.count } catch { self.handle = nil }
        }
    }
    enum Event: String { case session, recognition, frame, stopped, engine }
}
