import Foundation

/// When this install stops opening, from its signing profile. Each device has its own.
enum AppExpiry {
    /// Nothing in the simulator, which needs no profile.
    static var date: Date? {
        date(of: Bundle.main.bundleURL.appending(path: "embedded.mobileprovision"))
    }

    static func date(of file: URL) -> Date? {
        guard let data = try? Data(contentsOf: file),
            // The property list lies unchanged inside the signed file.
            let start = data.firstRange(of: Data("<?xml".utf8))?.lowerBound,
            let end = data[start...].firstRange(of: Data("</plist>".utf8))?.upperBound
        else { return nil }
        let list = try? PropertyListSerialization.propertyList(
            from: Data(data[start..<end]), format: nil)
        return (list as? [String: Any])?["ExpirationDate"] as? Date
    }
}
