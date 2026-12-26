import Domain
import Foundation
import ZIPFoundation
import libzstd

/// Unpacks files from a package's ZIP. The sizes a ZIP states can be false, so every read counts
/// what it unpacks and stops at a limit.
struct PackageArchive {
    private let archive: Archive
    /// The size the ZIP states for each file, before zstd. Entries themselves are not kept: each
    /// holds up to 128 KB of its header, and a small ZIP can share one header between all of them.
    private let sizes: [String: UInt64]

    init(url: URL, maxFiles: Int) throws {
        do {
            archive = try Archive(url: url, accessMode: .read)
        } catch {
            let handle = try FileHandle(forReadingFrom: url)
            defer { try? handle.close() }
            // Every ZIP starts with these letters, even one that is cut short.
            let isZip = try handle.read(upToCount: 2) == Data("PK".utf8)
            throw isZip ? DeckFileError.damaged : .notADeck
        }
        var sizes: [String: UInt64] = [:]
        var count = 0
        for entry in archive {
            count += 1
            guard count <= maxFiles else { throw DeckFileError.tooLarge }
            if entry.type == .file, sizes[entry.path] == nil {
                sizes[entry.path] = entry.uncompressedSize
            }
        }
        // The loop also ends, without an error, at an entry that cannot be read.
        guard try count >= Self.statedCount(url) else { throw DeckFileError.damaged }
        self.sizes = sizes
    }

    /// The number of entries in the ZIP's end record, or 0 if it is not known: it is kept elsewhere
    /// (ZIP64), or a lot of other data follows the ZIP.
    private static func statedCount(_ url: URL) throws -> Int {
        let handle = try FileHandle(forReadingFrom: url)
        defer { try? handle.close() }
        // The record has 22 bytes, then a comment of up to 65,535.
        let size = try handle.seekToEnd()
        try handle.seek(toOffset: size - min(size, 22 + 65_535))
        let end = try handle.readToEnd() ?? Data()
        // Without the last 18 bytes, a match always has room for the whole record.
        let signature = Data("PK\u{5}\u{6}".utf8)
        guard let record = end.dropLast(18).range(of: signature, options: .backwards) else {
            return 0
        }
        let count = Int(end[record.lowerBound + 10]) | Int(end[record.lowerBound + 11]) << 8
        return count == 0xFFFF ? 0 : count
    }

    func contains(_ name: String) -> Bool { sizes[name] != nil }

    /// Whether the size stated in the ZIP allows the file to unpack within the limit.
    func fits(_ name: String, isZstd: Bool, limit: Int) -> Bool {
        sizes[name] ?? 0 <= UInt64(Self.packedLimit(limit, isZstd: isZstd))
    }

    /// zstd makes data that is already compressed, such as a clip, slightly larger.
    private static func packedLimit(_ limit: Int, isZstd: Bool) -> Int {
        isZstd ? ZSTD_compressBound(limit) : limit
    }

    func data(_ name: String, isZstd: Bool, limit: Int) throws -> Data {
        var data = Data()
        try unpack(name, isZstd: isZstd, limit: limit) { data.append($0) }
        return data
    }

    func unpack(
        _ name: String, isZstd: Bool, limit: Int, to output: (Data) throws -> Void
    ) throws {
        guard contains(name),
            let entry = archive.first(where: { $0.path == name && $0.type == .file })
        else { throw DeckFileError.damaged }
        let packedLimit = Self.packedLimit(limit, isZstd: isZstd)
        var packed = 0
        var unpacked = 0
        let zstd = isZstd ? ZstdStream() : nil
        func write(_ chunk: Data) throws {
            unpacked += chunk.count
            guard unpacked <= limit else { throw DeckFileError.tooLarge }
            try output(chunk)
        }
        do {
            let checksum = try archive.extract(entry) { chunk in
                // zstd data can be endless without unpacking to anything.
                packed += chunk.count
                guard packed <= packedLimit else { throw DeckFileError.tooLarge }
                if let zstd { try zstd.unpack(chunk, to: write) } else { try write(chunk) }
            }
            guard checksum == entry.checksum, zstd?.isComplete != false else {
                throw DeckFileError.damaged
            }
        } catch let error where error is DeckFileError || error is CocoaError {
            throw error
        } catch {
            throw DeckFileError.damaged
        }
    }
}

extension PackageArchive {
    /// Follows `meta`, because newer files also hold a decoy database for old apps.
    func version() throws -> (database: String, isLatest: Bool) {
        guard contains("meta") else {
            if contains("collection.anki21") { return ("collection.anki21", false) }
            guard contains("collection.anki2") else { throw DeckFileError.notADeck }
            return ("collection.anki2", false)
        }
        switch try ProtobufMessage(data("meta", isZstd: false, limit: 1_000)).number(1) {
        case 0: throw DeckFileError.damaged
        case 1: return ("collection.anki2", false)
        case 2: return ("collection.anki21", false)
        case 3: return ("collection.anki21b", true)
        default: throw DeckFileError.tooNew
        }
    }
}

private final class ZstdStream {
    private let stream = ZSTD_createDStream()
    private var buffer = [UInt8](repeating: 0, count: ZSTD_DStreamOutSize())
    /// Whether the data so far ends exactly where zstd expects it to.
    private(set) var isComplete = false

    deinit { ZSTD_freeDStream(stream) }

    func unpack(_ data: Data, to output: (Data) throws -> Void) throws {
        try data.withUnsafeBytes { bytes in
            var input = ZSTD_inBuffer(src: bytes.baseAddress, size: bytes.count, pos: 0)
            var hasMore = !bytes.isEmpty
            while hasMore {
                var (result, count) = (0, 0)
                buffer.withUnsafeMutableBytes { space in
                    var chunk = ZSTD_outBuffer(dst: space.baseAddress, size: space.count, pos: 0)
                    result = ZSTD_decompressStream(stream, &chunk, &input)
                    count = chunk.pos
                }
                guard ZSTD_isError(result) == 0 else { throw DeckFileError.damaged }
                try output(Data(buffer.prefix(count)))
                isComplete = result == 0
                // A full buffer can mean that more output waits, even without more input.
                hasMore = input.pos < input.size || (count == buffer.count && !isComplete)
            }
        }
    }
}
