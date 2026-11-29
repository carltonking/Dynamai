// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import AppKit
import Darwin
import QuickLookThumbnailing

/// The folder Recent captures can show instead of its own history, chosen the
/// way the island's Downloads folder is. It watches only while a captures
/// surface is on screen, so a chosen folder costs nothing in the background.
final class RecentCaptureFolderService: ObservableObject {
    static let shared = RecentCaptureFolderService()

    @Published private(set) var items: [RecentCaptureFolderItem] = []
    @Published private(set) var folderName: String?
    @Published private(set) var folderUnavailable = false
    @Published private(set) var scannedOnce = false

    /// A folder is chosen, reachable or not; the page then shows it instead of
    /// the history.
    var hasFolder: Bool { folderName != nil || folderUnavailable }
    var isChoosingFolder: Bool { chooser != nil }

    private var folder: URL?
    private var securityScope = false
    private var directorySource: DispatchSourceFileSystemObject?
    private var scanWork: DispatchWorkItem?
    private var generation = UUID()
    private var viewers = 0
    private var chooser: NSOpenPanel?
    private let queue = DispatchQueue(label: "com.vorssaint.recent-captures.folder", qos: .utility)
    private let thumbnails = NSCache<NSString, NSImage>()

    private init() {
        thumbnails.countLimit = RecentCaptureFolderSupport.limit * 2
    }

    static var isAvailable: Bool {
        AppFeature.screenshot.isAvailable || AppFeature.screenRecorder.isAvailable
    }

    // MARK: - Visibility

    /// Each captures surface (menu panel, palette, island) reports itself, and
    /// the folder is watched while at least one is showing.
    func viewAppeared() {
        viewers += 1
        if viewers == 1 { resume() }
    }

    func viewDisappeared() {
        viewers = max(0, viewers - 1)
        if viewers == 0 { stopWatching() }
    }

    private func resume() {
        guard Self.isAvailable, folder == nil else { return }
        guard let bookmark = UserDefaults.standard.data(forKey: DefaultsKey.recentCapturesFolderBookmark) else {
            folderName = nil
            folderUnavailable = false
            items = []
            return
        }
        var stale = false
        guard let url = try? URL(resolvingBookmarkData: bookmark,
                                 options: [.withSecurityScope, .withoutUI, .withoutMounting],
                                 relativeTo: nil, bookmarkDataIsStale: &stale), !stale else {
            folderName = nil
            folderUnavailable = true
            items = []
            return
        }
        start(url)
    }

    // MARK: - Choosing

    func chooseFolder() {
        guard chooser == nil, Self.isAvailable else { return }
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        panel.directoryURL = folder
            ?? FileManager.default.urls(for: .desktopDirectory, in: .userDomainMask).first
        panel.prompt = FeatureStrings.notchFiles(L10n.shared.language).chooseFolder
        let notch = NotchService.shared
        let window = notch.presentationWindow
        // Begun from the island's Captures page: the chooser stands above the
        // island instead of hanging from it, and the page comes back after.
        let fromIsland = window != nil && notch.expanded && notch.selected == .captures
            && (NSApp.currentEvent?.window === window || NSApp.keyWindow === window)
        chooser = panel
        let completed: (NSApplication.ModalResponse) -> Void = { [weak self, weak panel] response in
            guard let self, let panel, self.chooser === panel else { return }
            self.chooser = nil
            if response == .OK, let url = panel.url, Self.isAvailable {
                self.remember(url)
            }
            guard fromIsland else { return }
            // Native panel dismissal restores its previous key window after
            // this callback; return to the page on the next turn.
            DispatchQueue.main.async {
                guard NotchSupport.isEnabled(), NotchSupport.modules().contains(.captures) else { return }
                NotchService.shared.open(.captures, feedback: false)
            }
        }
        if fromIsland, let window {
            panel.level = NSWindow.Level(rawValue: window.level.rawValue + 1)
            panel.hidesOnDeactivate = false
            panel.begin(completionHandler: completed)
            NSApp.activate(ignoringOtherApps: true)
            panel.makeKeyAndOrderFront(nil)
        } else {
            NSApp.activate(ignoringOtherApps: true)
            panel.begin(completionHandler: completed)
        }
    }

    /// Back to the history the page showed before any folder was chosen.
    func forgetFolder() {
        stopWatching()
        UserDefaults.standard.removeObject(forKey: DefaultsKey.recentCapturesFolderBookmark)
        folderName = nil
        folderUnavailable = false
        items = []
    }

    private func remember(_ url: URL) {
        guard let data = try? url.bookmarkData(options: .withSecurityScope,
                                               includingResourceValuesForKeys: nil, relativeTo: nil) else {
            folderUnavailable = true
            return
        }
        stopWatching()
        UserDefaults.standard.set(data, forKey: DefaultsKey.recentCapturesFolderBookmark)
        if viewers > 0 {
            resume()
        } else {
            folderName = url.lastPathComponent
            folderUnavailable = false
        }
    }

    // MARK: - Watching

    private func start(_ url: URL) {
        securityScope = url.startAccessingSecurityScopedResource()
        let descriptor = Darwin.open(url.path, O_EVTONLY | O_CLOEXEC)
        guard descriptor >= 0 else {
            if securityScope { url.stopAccessingSecurityScopedResource() }
            securityScope = false
            folderName = nil
            folderUnavailable = true
            items = []
            return
        }
        let source = DispatchSource.makeFileSystemObjectSource(
            fileDescriptor: descriptor, eventMask: [.write, .rename, .delete, .revoke], queue: .main)
        source.setEventHandler { [weak self, weak source] in
            guard let self, let source, self.directorySource === source else { return }
            // The folder itself moved or went away: its old path no longer
            // means anything, so the page asks for it again.
            if !source.data.intersection([.rename, .delete, .revoke]).isEmpty {
                self.markUnavailable()
            } else {
                self.scheduleScan()
            }
        }
        source.setCancelHandler { close(descriptor) }
        source.resume()
        folder = url.standardizedFileURL
        folderName = url.lastPathComponent
        folderUnavailable = false
        directorySource = source
        scheduleScan(after: 0)
    }

    private func markUnavailable() {
        stopWatching()
        folderName = nil
        folderUnavailable = true
        items = []
    }

    private func stopWatching() {
        generation = UUID()
        scanWork?.cancel(); scanWork = nil
        directorySource?.cancel(); directorySource = nil
        if let folder, securityScope {
            // Let a scan already running finish before releasing its scope.
            queue.async { folder.stopAccessingSecurityScopedResource() }
        }
        folder = nil
        securityScope = false
        scannedOnce = false
    }

    /// A capture lands as several writes in quick succession; one scan after
    /// they settle is enough.
    private func scheduleScan(after delay: TimeInterval = 0.3) {
        guard folder != nil, scanWork == nil else { return }
        let work = DispatchWorkItem { [weak self] in
            self?.scanWork = nil
            self?.scan()
        }
        scanWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: work)
    }

    private func scan() {
        guard let folder else { return }
        let requested = generation
        queue.async { [weak self] in
            let found = RecentCaptureFolderSupport.scan(folder)
            DispatchQueue.main.async {
                guard let self, self.generation == requested else { return }
                guard let found else { self.markUnavailable(); return }
                if self.items != found { self.items = found }
                self.scannedOnce = true
            }
        }
    }

    // MARK: - Thumbnails

    func cachedThumbnail(for item: RecentCaptureFolderItem, size: CGSize) -> NSImage? {
        thumbnails.object(forKey: Self.thumbnailKey(item, size: size))
    }

    /// Quick Look draws both images and the first frame of a video, off the
    /// main thread, and the result is kept per file version.
    func loadThumbnail(for item: RecentCaptureFolderItem, size: CGSize,
                       completion: @escaping (NSImage?) -> Void) {
        let key = Self.thumbnailKey(item, size: size)
        if let cached = thumbnails.object(forKey: key) { completion(cached); return }
        let scale = NSScreen.main?.backingScaleFactor ?? 2
        let request = QLThumbnailGenerator.Request(fileAt: item.url, size: size, scale: scale,
                                                   representationTypes: .thumbnail)
        QLThumbnailGenerator.shared.generateBestRepresentation(for: request) { [weak self] representation, _ in
            let image = representation?.nsImage
            DispatchQueue.main.async {
                if let image { self?.thumbnails.setObject(image, forKey: key) }
                completion(image)
            }
        }
    }

    /// Per file version and size: the list's icon and the page's preview of
    /// the same file are different drawings.
    private static func thumbnailKey(_ item: RecentCaptureFolderItem, size: CGSize) -> NSString {
        "\(item.url.path)|\(item.modified.timeIntervalSince1970)|\(Int(size.width))x\(Int(size.height))" as NSString
    }

    // MARK: - Actions

    func open(_ item: RecentCaptureFolderItem) {
        if !NSWorkspace.shared.open(item.url) { NSSound.beep() }
    }

    /// Puts a folder image on the clipboard both as the file and as image
    /// data, so it pastes into Finder and into a message or document alike.
    func copy(_ item: RecentCaptureFolderItem, completion: @escaping (Bool) -> Void) {
        guard !item.isVideo else { completion(false); return }
        queue.async {
            let data = try? Data(contentsOf: item.url)
            let image = data.flatMap(NSImage.init(data:))
            let tiff = image?.tiffRepresentation
            let png = item.url.pathExtension.lowercased() == "png" ? data
                : tiff.flatMap { NSBitmapImageRep(data: $0)?.representation(using: .png, properties: [:]) }
            DispatchQueue.main.async {
                guard image != nil else { NSSound.beep(); completion(false); return }
                completion(ScreenshotEditorController.copyFile(
                    item.url, payload: .init(png: png, tiff: tiff)))
            }
        }
    }

    /// Moves a folder file to the Trash, where it can still be put back.
    func trash(_ item: RecentCaptureFolderItem) {
        do {
            try FileManager.default.trashItem(at: item.url, resultingItemURL: nil)
            items.removeAll { $0 == item }
            scheduleScan()
        } catch {
            NSSound.beep()
        }
    }

    func reveal(_ item: RecentCaptureFolderItem) {
        NSWorkspace.shared.activateFileViewerSelecting([item.url])
    }
}
