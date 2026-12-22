import Foundation

/// Tells a deleted file from one on a disk that just isn't connected.
public enum OfflineVolume {
    /// Whether the bookmarked file lives on a volume that isn't mounted right now.
    public static func contains(bookmark: Data) -> Bool {
        guard let path = path(ofBookmark: bookmark), let volume = volumeRoot(of: path) else { return false }
        return !FileManager.default.fileExists(atPath: volume)
    }

    /// The file's last known name, readable without the file itself.
    public static func fileName(ofBookmark bookmark: Data) -> String? {
        path(ofBookmark: bookmark).map { URL(filePath: $0).lastPathComponent }
    }

    /// `/Volumes/Disk` for files on an additional volume, nil for files on the startup disk.
    static func volumeRoot(of path: String) -> String? {
        let parts = path.split(separator: "/")
        guard parts.count > 2, parts[0] == "Volumes" else { return nil }
        return "/Volumes/\(parts[1])"
    }

    private static func path(ofBookmark bookmark: Data) -> String? {
        URL.resourceValues(forKeys: [.pathKey], fromBookmarkData: bookmark)?.path
    }
}
