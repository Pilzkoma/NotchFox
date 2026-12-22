import SwiftUI

/// Settings row for the folder in which converted files may be saved beside their originals.
public struct ConversionFolderRow: View {
    @State private var folder = FolderAccess.shared.grantedFolder

    public init() {}

    public var body: some View {
        LabeledContent {
            Button(folder == nil ? "Choose…" : "Change…") {
                if let chosen = FolderAccess.shared.requestFolder() { folder = chosen }
            }
        } label: {
            Text("Conversion folder")
            Text(folder.map { "Files inside \($0.lastPathComponent) are converted in place." }
                ?? "Converted files go to the shelf. Choose a folder to save them beside the originals.")
        }
    }
}
