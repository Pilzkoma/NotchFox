import AppKit
import Foundation
import OSLog

/// Remembers one user-granted folder (normally Home) so the sandboxed app can save results beside originals.
@MainActor
public final class FolderAccess {
    public static let shared = FolderAccess()

    private let defaults: UserDefaults
    private let logger = Logger(subsystem: "com.lasse.notchfox", category: "FolderAccess")
    private enum Key {
        static let bookmark = "notchfox.writableFolderBookmark"
        static let didAsk = "notchfox.didAskForWritableFolder"
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    /// The granted folder, resolved with its security scope; nil when none was granted.
    public var grantedFolder: URL? {
        guard let data = defaults.data(forKey: Key.bookmark) else { return nil }
        var isStale = false
        guard let url = try? URL(resolvingBookmarkData: data, options: .withSecurityScope, bookmarkDataIsStale: &isStale)
        else { return nil }
        if isStale { store(url) }
        return url
    }

    /// Asks once for a folder to save into. Later calls return the stored grant without asking again.
    public func grantedFolderAskingOnce() -> URL? {
        if let granted = grantedFolder { return granted }
        guard !defaults.bool(forKey: Key.didAsk) else { return nil }
        defaults.set(true, forKey: Key.didAsk)
        return requestFolder()
    }

    /// Shows the folder picker, preselecting the user's real Home folder.
    @discardableResult
    public func requestFolder() -> URL? {
        NSApp.activate(ignoringOtherApps: true)
        let panel = NSOpenPanel()
        panel.message = "NotchFox saves converted files next to the originals. Choose your Home folder to allow this."
        panel.prompt = "Allow"
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.allowsMultipleSelection = false
        panel.directoryURL = Self.realHomeFolder
        guard panel.runModal() == .OK, let url = panel.url else { return nil }
        store(url)
        return url
    }

    /// Whether `url` lies inside `folder`, comparing whole path components.
    nonisolated static func folder(_ folder: URL, contains url: URL) -> Bool {
        let root = folder.standardizedFileURL.path
        let rootWithSlash = root.hasSuffix("/") ? root : root + "/"
        return url.standardizedFileURL.path.hasPrefix(rootWithSlash)
    }

    private func store(_ url: URL) {
        do {
            let data = try url.bookmarkData(options: .withSecurityScope, includingResourceValuesForKeys: nil, relativeTo: nil)
            defaults.set(data, forKey: Key.bookmark)
        } catch {
            logger.error("Storing folder access failed: \(error.localizedDescription, privacy: .public)")
        }
    }

    /// Inside the sandbox `homeDirectoryForCurrentUser` is the container, so read the account's home instead.
    private static var realHomeFolder: URL {
        guard let entry = getpwuid(getuid()), let home = entry.pointee.pw_dir else {
            return FileManager.default.homeDirectoryForCurrentUser
        }
        return URL(filePath: String(cString: home), directoryHint: .isDirectory)
    }
}
