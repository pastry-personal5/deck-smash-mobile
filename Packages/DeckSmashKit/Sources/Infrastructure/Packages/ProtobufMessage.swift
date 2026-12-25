import Domain
import Foundation

/// The numbers and byte strings of one Protobuf message. Enough for the few values Anki keeps
/// in this format.
struct ProtobufMessage {
    private var numbers: [UInt64: UInt64] = [:]
    private var values: [UInt64: [Data]] = [:]

    init(_ data: Data) throws {
        var rest = data[...]
        while !rest.isEmpty {
            let key = try Self.number(from: &rest)
            let field = key >> 3
            switch key & 7 {
            case 0: numbers[field] = try Self.number(from: &rest)
            case 1: _ = try Self.bytes(8, from: &rest)
            case 2:
                let count = try Self.number(from: &rest)
                values[field, default: []].append(try Self.bytes(count, from: &rest))
            case 5: _ = try Self.bytes(4, from: &rest)
            default: throw DeckFileError.damaged
            }
        }
    }

    /// Protobuf leaves out a number that is 0.
    func number(_ field: UInt64) -> UInt64 { numbers[field] ?? 0 }

    func all(_ field: UInt64) -> [Data] { values[field] ?? [] }

    func message(_ field: UInt64) throws -> ProtobufMessage {
        try ProtobufMessage(all(field).last ?? Data())
    }

    func text(_ field: UInt64) throws -> String {
        guard let text = String(data: all(field).last ?? Data(), encoding: .utf8) else {
            throw DeckFileError.damaged
        }
        return text
    }

    private static func number(from rest: inout Data) throws -> UInt64 {
        var number: UInt64 = 0
        for shift in stride(from: 0, to: 70, by: 7) {
            guard let byte = rest.popFirst() else { break }
            number |= UInt64(byte & 0x7F) << shift
            if byte & 0x80 == 0 { return number }
        }
        throw DeckFileError.damaged
    }

    private static func bytes(_ count: UInt64, from rest: inout Data) throws -> Data {
        guard count <= UInt64(rest.count) else { throw DeckFileError.damaged }
        defer { rest = rest.dropFirst(Int(count)) }
        return rest.prefix(Int(count))
    }
}
