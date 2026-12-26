import Domain
import Foundation

enum TemplateFiles {
    static var bundledFolder: URL? {
        Bundle.main.resourceURL?.appending(path: "templates", directoryHint: .isDirectory)
    }

    static let bundled = bundledFolder.map { read(from: $0) } ?? []

    static func read(from folder: URL) -> [PromptTemplate] {
        func contents(_ folder: URL) -> [URL] {
            (try? FileManager.default.contentsOfDirectory(
                at: folder, includingPropertiesForKeys: [.isRegularFileKey, .isDirectoryKey])) ?? []
        }
        return contents(folder).flatMap { folder -> [PromptTemplate] in
            guard let app = PromptApp(rawValue: folder.lastPathComponent),
                (try? folder.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) == true
            else { return [] }
            return contents(folder).compactMap { file in
                guard file.pathExtension == "txt",
                    (try? file.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile) == true,
                    let text = try? String(contentsOf: file, encoding: .utf8)
                else { return nil }
                return PromptTemplate(
                    name: file.deletingPathExtension().lastPathComponent, app: app, text: text)
            }
        }.sorted { $0.name < $1.name }
    }
}
