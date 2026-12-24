import Foundation

/// Umbenannte oder verschobene Dateien bzw. ein ganzer Ordner: ordnet alten Pfaden die neuen zu, alle anderen bleiben.
public struct PathMove: Sendable {
    private let files: [String: String]
    private let folder: (old: String, new: String)?

    public init(files: [URL: URL]) {
        self.files = Dictionary(files.map { ($0.key.standardizedFileURL.path, $0.value.standardizedFileURL.path) }, uniquingKeysWith: { a, _ in a })
        folder = nil
    }

    public init(folder: URL, to new: URL) {
        files = [:]
        self.folder = (folder.standardizedFileURL.path, new.standardizedFileURL.path)
    }

    /// Bei einem Ordner zählt er selbst mit: Quellordner stehen ohne Schrägstrich am Ende in den Einstellungen.
    public func callAsFunction(_ path: String) -> String {
        guard let folder else { return files[path] ?? path }
        return FinishedPhotoScanner.isInside(path, folder.old) ? folder.new + path.dropFirst(folder.old.count) : path
    }

    public func callAsFunction(_ url: URL) -> URL {
        let path = url.path, new = self(path)
        return new == path ? url : URL(filePath: new, directoryHint: url.hasDirectoryPath ? .isDirectory : .notDirectory)
    }

    /// Betrifft die Änderung etwas in diesem Ordner oder ihn selbst?
    public func affects(folder path: String) -> Bool {
        guard let folder else { return files.keys.contains { FinishedPhotoScanner.isInside($0, path) } }
        return FinishedPhotoScanner.isInside(path, folder.old) || FinishedPhotoScanner.isInside(folder.old, path)
    }
}
