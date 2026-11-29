// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import Foundation
import UniformTypeIdentifiers

/// One image or video found in the folder Recent captures shows.
struct RecentCaptureFolderItem: Identifiable, Equatable {
    let url: URL
    let name: String
    let modified: Date
    let isVideo: Bool

    var id: String { url.path }
}

/// The pure half of the captures folder: which files count as captures and in
/// what order they show, kept apart from the watcher so it runs without an app.
enum RecentCaptureFolderSupport {
    /// A captures folder can hold years of screenshots; the page is for the
    /// recent ones, and every row costs a thumbnail.
    static let limit = 60

    static let keys: Set<URLResourceKey> = [.isRegularFileKey, .contentModificationDateKey,
                                            .contentTypeKey]

    /// Whether a file type is a capture the page shows: `true` for a video,
    /// `false` for an image, nil for anything else.
    static func captureKind(of type: UTType?) -> Bool? {
        guard let type else { return nil }
        if type.conforms(to: .movie) || type.conforms(to: .video) { return true }
        if type.conforms(to: .image) { return false }
        return nil
    }

    /// Newest first, then by name so equal dates keep a stable order, capped
    /// at `limit`.
    static func ordered(_ items: [RecentCaptureFolderItem]) -> [RecentCaptureFolderItem] {
        Array(items.sorted {
            $0.modified != $1.modified ? $0.modified > $1.modified
                : $0.name.localizedStandardCompare($1.name) == .orderedAscending
        }.prefix(limit))
    }

    /// The folder's own images and videos, without descending into subfolders
    /// or listing hidden files. Nil when the folder itself cannot be read, which
    /// the page reports as unavailable rather than empty.
    static func scan(_ folder: URL, fileManager: FileManager = .default) -> [RecentCaptureFolderItem]? {
        guard let urls = try? fileManager.contentsOfDirectory(
            at: folder, includingPropertiesForKeys: Array(keys),
            options: [.skipsHiddenFiles, .skipsSubdirectoryDescendants, .skipsPackageDescendants]
        ) else { return nil }
        let items = urls.compactMap { url -> RecentCaptureFolderItem? in
            guard let values = try? url.resourceValues(forKeys: keys),
                  values.isRegularFile == true,
                  let isVideo = captureKind(of: values.contentType
                                            ?? UTType(filenameExtension: url.pathExtension))
            else { return nil }
            return RecentCaptureFolderItem(url: url, name: url.lastPathComponent,
                                           modified: values.contentModificationDate ?? .distantPast,
                                           isVideo: isVideo)
        }
        return ordered(items)
    }
}
