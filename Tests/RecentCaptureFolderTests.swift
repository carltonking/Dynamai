// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import Foundation
import UniformTypeIdentifiers

/// The captures folder lists the folder's own images and videos, newest first,
/// and reports a folder it cannot read instead of showing it as empty.
enum RecentCaptureFolderTests {
    static func run(_ suite: TestSuite) {
        let manager = FileManager.default
        let folder = manager.temporaryDirectory
            .appendingPathComponent("vorssaint-capture-folder-\(UUID().uuidString)", isDirectory: true)
        try? manager.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? manager.removeItem(at: folder) }

        let now = Date()
        func write(_ name: String, age: TimeInterval) {
            let url = folder.appendingPathComponent(name)
            manager.createFile(atPath: url.path, contents: Data([0]))
            try? manager.setAttributes([.modificationDate: now.addingTimeInterval(-age)], ofItemAtPath: url.path)
        }
        write("older.png", age: 300)
        write("newest.mov", age: 10)
        write("middle.jpg", age: 100)
        write("notes.txt", age: 1)
        write(".hidden.png", age: 1)
        let inner = folder.appendingPathComponent("Archive", isDirectory: true)
        try? manager.createDirectory(at: inner, withIntermediateDirectories: true)
        manager.createFile(atPath: inner.appendingPathComponent("nested.png").path, contents: Data([0]))

        let items = RecentCaptureFolderSupport.scan(folder) ?? []
        suite.expect(items.map(\.name) == ["newest.mov", "middle.jpg", "older.png"],
                     "a captures folder lists its own images and videos newest first, skipping other files, hidden files and subfolders")
        suite.expect(items.first?.isVideo == true && items.dropFirst().allSatisfy { !$0.isVideo },
                     "a captures folder tells videos from images")

        suite.expect(RecentCaptureFolderSupport.scan(folder.appendingPathComponent("missing")) == nil,
                     "a folder that cannot be read reports unavailable rather than empty")

        suite.expect(RecentCaptureFolderSupport.captureKind(of: .png) == false
                     && RecentCaptureFolderSupport.captureKind(of: .quickTimeMovie) == true
                     && RecentCaptureFolderSupport.captureKind(of: .mpeg4Movie) == true
                     && RecentCaptureFolderSupport.captureKind(of: .plainText) == nil
                     && RecentCaptureFolderSupport.captureKind(of: nil) == nil,
                     "only images and videos count as captures")

        let base = Date(timeIntervalSince1970: 1_000_000)
        let many = (0..<(RecentCaptureFolderSupport.limit + 5)).map { index in
            RecentCaptureFolderItem(url: URL(fileURLWithPath: "/tmp/\(index).png"), name: "\(index).png",
                                    modified: base.addingTimeInterval(TimeInterval(index)), isVideo: false)
        }
        let ordered = RecentCaptureFolderSupport.ordered(many)
        suite.expect(ordered.count == RecentCaptureFolderSupport.limit
                     && ordered.first?.name == "\(RecentCaptureFolderSupport.limit + 4).png",
                     "a long folder keeps only its most recent captures")
        let tied = RecentCaptureFolderSupport.ordered([
            RecentCaptureFolderItem(url: URL(fileURLWithPath: "/tmp/b.png"), name: "b.png", modified: base, isVideo: false),
            RecentCaptureFolderItem(url: URL(fileURLWithPath: "/tmp/a.png"), name: "a.png", modified: base, isVideo: false),
        ])
        suite.expect(tied.map(\.name) == ["a.png", "b.png"],
                     "captures saved in the same instant keep a stable order")
    }
}
