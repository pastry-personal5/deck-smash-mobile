import Foundation
import GRDB
import ZIPFoundation
import libzstd

/// The sample packages in `Decks`, and tools to break them.
enum TestDecks {
    static let versions = ["legacy1", "legacy2", "latest"]
    static let all = versions.flatMap { version in
        ["", "-progress"].flatMap { ["\(version)\($0).apkg", "\(version)\($0).colpkg"] }
    }

    static func url(_ name: String) -> URL {
        Bundle.module.resourceURL!.appending(path: "Decks/\(name)")
    }

    /// The files inside a sample package.
    static func files(_ name: String) throws -> [String: Data] {
        let archive = try Archive(url: url(name), accessMode: .read)
        var files: [String: Data] = [:]
        for entry in archive {
            var data = Data()
            _ = try archive.extract(entry) { data.append($0) }
            files[entry.path] = data
        }
        return files
    }

    static func write(_ files: [String: Data], to folder: URL) throws -> URL {
        let url = folder.appending(path: "\(UUID().uuidString).apkg")
        let archive = try Archive(url: url, accessMode: .create)
        for (name, data) in files {
            try archive.addEntry(
                with: name, type: .file, uncompressedSize: Int64(data.count),
                compressionMethod: .deflate
            ) { position, size in
                data.subdata(in: Int(position)..<Int(position) + size)
            }
        }
        return url
    }

    /// Runs SQL on a legacy 1 sample's database.
    static func changed(by sql: String, in folder: URL) throws -> URL {
        var files = try files("legacy1.apkg")
        let database = folder.appending(path: "\(UUID().uuidString).db")
        try files["collection.anki2"]!.write(to: database)
        let queue = try DatabaseQueue(path: database.path)
        try queue.writeWithoutTransaction { try $0.execute(sql: sql) }
        try queue.close()
        files["collection.anki2"] = try Data(contentsOf: database)
        return try write(files, to: folder)
    }

    static func zstd(_ data: Data) -> Data {
        var output = [UInt8](repeating: 0, count: ZSTD_compressBound(data.count))
        let size = data.withUnsafeBytes {
            ZSTD_compress(&output, output.count, $0.baseAddress, data.count, 3)
        }
        return Data(output.prefix(size))
    }

    static func unzstd(_ data: Data) -> Data {
        var output = [UInt8](repeating: 0, count: 10_000_000)
        let size = data.withUnsafeBytes {
            ZSTD_decompress(&output, output.count, $0.baseAddress, data.count)
        }
        return Data(output.prefix(size))
    }
}

/// A folder that is deleted with its test.
final class TestFolder {
    let url: URL

    init() throws {
        url = FileManager.default.temporaryDirectory.appending(path: "test-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    }

    var isEmpty: Bool {
        (try? FileManager.default.contentsOfDirectory(atPath: url.path).isEmpty) ?? false
    }

    deinit { try? FileManager.default.removeItem(at: url) }
}
