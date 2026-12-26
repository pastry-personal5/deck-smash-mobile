import SwiftUI
import UniformTypeIdentifiers

struct ImportView: View {
    /// By extension, because another app may have its own type for these files.
    static let fileTypes = ["apkg", "colpkg"].compactMap { UTType(filenameExtension: $0) }

    let open: ([URL]) -> Void
    @State private var isChoosing = false

    var body: some View {
        ScrollView {
            Text("Choose one or more Anki deck files (.apkg or .colpkg).")
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding()
        }
        .safeAreaInset(edge: .bottom) {
            Button {
                isChoosing = true
            } label: {
                Text("Choose Files").frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.extraLarge)
            .padding()
        }
        .navigationTitle("Import")
        .navigationBarTitleDisplayMode(.inline)
        .fileImporter(
            isPresented: $isChoosing, allowedContentTypes: Self.fileTypes,
            allowsMultipleSelection: true
        ) { result in
            if case .success(let urls) = result { open(urls) }
        }
    }
}
