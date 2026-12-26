import Foundation
import Network

/// Counts who connects to it.
final class TestServer: @unchecked Sendable {
    private let listener: NWListener
    private let lock = NSLock()
    private var count = 0

    var connections: Int { lock.withLock { count } }
    var address: String { "http://127.0.0.1:\(listener.port?.rawValue ?? 0)" }

    init() async throws {
        listener = try NWListener(using: .tcp, on: .any)
        listener.newConnectionHandler = { [weak self] connection in
            guard let self else { return }
            lock.withLock { count += 1 }
            connection.start(queue: .global())
            connection.receive(minimumIncompleteLength: 1, maximumLength: 10_000) { _, _, _, _ in
                let answer = "HTTP/1.1 200 OK\r\nContent-Length: 2\r\nConnection: close\r\n\r\nok"
                connection.send(
                    content: Data(answer.utf8),
                    completion: .contentProcessed { _ in connection.cancel() })
            }
        }
        listener.start(queue: .global())
        for _ in 0..<500 {
            switch listener.state {
            case .ready: return
            case .failed(let error): throw error
            case .cancelled: throw CancellationError()
            default: try await Task.sleep(for: .milliseconds(10))
            }
        }
        throw URLError(.timedOut)
    }

    deinit { listener.cancel() }
}
