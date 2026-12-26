import Domain
import Foundation
import Testing

@testable import DeckSmash

@Suite struct TemplateFilesTests {
    @Test func eachBundledTemplateIsValidAndListedByName() throws {
        let root = try #require(TemplateFiles.bundledFolder)
        let apps = try FileManager.default.contentsOfDirectory(
            at: root, includingPropertiesForKeys: [.isDirectoryKey])
        let menus = TemplateFiles.read(from: root)
        var expected: Set<String> = []
        for folder in apps where folder.lastPathComponent != "README.md" {
            #expect(try folder.resourceValues(forKeys: [.isDirectoryKey]).isDirectory == true)
            let app = try #require(PromptApp(rawValue: folder.lastPathComponent))
            let files = try FileManager.default.contentsOfDirectory(
                at: folder, includingPropertiesForKeys: [.isRegularFileKey])
            for file in files {
                #expect(file.pathExtension == "txt")
                #expect(try file.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile == true)
                let text = try String(contentsOf: file, encoding: .utf8)
                let name = file.deletingPathExtension().lastPathComponent
                let template = try #require(PromptTemplate(name: name, app: app, text: text))
                expected.insert(template.id)
            }
        }
        #expect(!expected.isEmpty)
        #expect(Set(menus.map(\.id)) == expected)
        #expect(menus.map(\.name) == menus.map(\.name).sorted())
    }
}
