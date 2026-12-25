import Foundation
import Observation

/// Shows results on screen and appends them to a file that `make probe-log` copies to the Mac.
@MainActor @Observable
final class ProbeLog {
    struct Line: Identifiable {
        let id = UUID()
        let text: String
    }

    private(set) var lines: [Line] = []
    private let file = URL.documentsDirectory.appending(path: "probe.log")

    init() {
        add("=== Launched ===")
    }

    func add(_ message: String) {
        let text = "\(Date.now.formatted(date: .omitted, time: .standard)) \(message)"
        lines.append(Line(text: text))
        do {
            if !FileManager.default.fileExists(atPath: file.path) {
                try Data().write(to: file)
            }
            let handle = try FileHandle(forWritingTo: file)
            defer { try? handle.close() }
            try handle.seekToEnd()
            try handle.write(contentsOf: Data((text + "\n").utf8))
        } catch {
            lines.append(Line(text: "Log file FAILED: \(error)"))
        }
    }
}
