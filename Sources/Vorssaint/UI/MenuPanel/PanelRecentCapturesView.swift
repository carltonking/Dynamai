// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import SwiftUI

struct PanelRecentCapturesView: View {
    var onClose: () -> Void

    var body: some View {
        RecentCapturesView(onClose: onClose)
        .onAppear {
            PanelInteractionState.shared.viewKeepsPopoverOpen = true
        }
        .onDisappear { PanelInteractionState.shared.viewKeepsPopoverOpen = false }
    }
}

/// The same history surface is used by the menu panel and by the floating
/// palette opened from editors and the Command Bar.
struct RecentCapturesView: View {
    @ObservedObject private var l10n = L10n.shared
    @ObservedObject private var history = RecentCaptureService.shared
    @ObservedObject private var folder = RecentCaptureFolderService.shared
    @Environment(\.notchPresentation) private var inNotch
    @State private var confirmingClear = false

    var onClose: (() -> Void)?
    /// Inside the island the list and its preview fill this area.
    var notchSize: CGSize? = nil

    private var text: RecentCaptureStrings {
        FeatureStrings.recentCaptures(l10n.language)
    }

    private var visibleEntries: [RecentCaptureEntry] { Self.visible(history.entries) }

    private var files: NotchFilesStrings { FeatureStrings.notchFiles(l10n.language) }

    static func visible(_ entries: [RecentCaptureEntry]) -> [RecentCaptureEntry] {
        entries.filter { entry in
            entry.kind == .screenshot
                ? AppFeature.screenshot.isAvailable
                : AppFeature.screenRecorder.isAvailable
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if notchSize == nil { header }
            content
        }
        .onAppear {
            history.reload()
            folder.viewAppeared()
        }
        .onDisappear { folder.viewDisappeared() }
        .confirmationDialog(text.clear,
                            isPresented: $confirmingClear,
                            titleVisibility: .visible) {
            Button(text.clear, role: .destructive) {
                history.clear()
            }
            Button(l10n.s.uninstallerCancel, role: .cancel) {}
        }
    }

    private var header: some View {
        HStack(spacing: 8) {
            Label(text.title, systemImage: "clock.arrow.circlepath")
                .font(.system(size: 12, weight: .semibold))
            Spacer()
            folderMenu
            // Clearing empties the app's own history; a chosen folder's
            // files are the user's and are never deleted from here.
            if !folder.hasFolder {
                Button {
                    if inNotch { Self.confirmClearAboveIsland() } else { confirmingClear = true }
                } label: {
                    Image(systemName: "trash")
                        .font(.system(size: 11, weight: .semibold))
                        .frame(width: 22, height: 22)
                }
                .buttonStyle(.plain)
                .help(text.clear)
                .accessibilityLabel(text.clear)
                .disabled(visibleEntries.isEmpty)
            }
            if let onClose {
                Button(action: onClose) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 14))
                        .foregroundStyle(.secondary)
                        .frame(width: 22, height: 22)
                }
                .buttonStyle(.plain)
                .help(l10n.s.uninstallerCancel)
                .accessibilityLabel(l10n.s.uninstallerCancel)
            }
        }
    }

    /// The dialog would hang from the island as a sheet; there it asks on its own.
    static func confirmClearAboveIsland() {
        DispatchQueue.main.async {
            let l10n = L10n.shared
            let text = FeatureStrings.recentCaptures(l10n.language)
            guard NSAlert.confirmAboveIsland(text.clear, message: "", action: text.clear, destructive: true,
                                             cancel: l10n.s.uninstallerCancel) else { return }
            RecentCaptureService.shared.clear()
        }
    }

    /// Which folder the page shows, or the choice of one. Forgetting it brings
    /// back the history.
    private var folderMenu: some View {
        Menu {
            Button(files.chooseFolder, action: folder.chooseFolder)
            if folder.hasFolder {
                Button(files.clearFolder, action: folder.forgetFolder)
            }
        } label: {
            HStack(spacing: 4) {
                Image(systemName: "folder")
                    .font(.system(size: 11, weight: .semibold))
                if let name = folder.folderName {
                    Text(name)
                        .font(.system(size: 10.5, weight: .medium))
                        .lineLimit(1)
                        .truncationMode(.middle)
                        .frame(maxWidth: 140)
                }
            }
            .frame(height: 22)
        }
        .menuStyle(.borderlessButton)
        .menuIndicator(.hidden)
        .fixedSize()
        .help(folder.folderName ?? files.chooseFolder)
        .accessibilityLabel(files.chooseFolder)
        .accessibilityValue(folder.folderName ?? "")
    }

    /// Every row the list shows, from the chosen folder or else the history.
    private var rows: [RecentCaptureRow] {
        folder.hasFolder ? folder.items.map(RecentCaptureRow.file) : visibleEntries.map(RecentCaptureRow.history)
    }

    @ViewBuilder
    private var content: some View {
        if folder.hasFolder, folder.folderUnavailable {
            VStack(spacing: 8) {
                Text(files.folderUnavailable)
                    .font(.system(size: 10.5))
                    .foregroundStyle(.orange)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                Button(files.chooseFolder, action: folder.chooseFolder)
                    .controlSize(.small)
            }
            .frame(maxWidth: .infinity)
            .frame(height: notchSize == nil ? 92 : nil)
            .frame(maxHeight: notchSize == nil ? nil : .infinity)
            .panelCard()
        } else if rows.isEmpty {
            // A folder still being read shows nothing rather than "empty".
            Text(folder.hasFolder && !folder.scannedOnce ? "" : text.empty)
                .font(.system(size: 10.5))
                .foregroundStyle(.tertiary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
                .frame(height: notchSize == nil ? 92 : nil)
                .frame(maxHeight: notchSize == nil ? nil : .infinity)
                .panelCard()
        } else {
            RecentCaptureBrowser(rows: rows, size: notchSize)
        }
    }
}

/// One entry of the list, from the app's own history or from a chosen folder.
enum RecentCaptureRow: Identifiable, Equatable {
    case history(RecentCaptureEntry)
    case file(RecentCaptureFolderItem)

    var id: String {
        switch self {
        case .history(let entry): return "history:" + entry.id.uuidString
        case .file(let item): return "file:" + item.id
        }
    }

    var date: Date {
        switch self {
        case .history(let entry): return entry.createdAt
        case .file(let item): return item.modified
        }
    }

    var isVideo: Bool {
        switch self {
        case .history(let entry): return entry.kind == .recording
        case .file(let item): return item.isVideo
        }
    }

    var isFile: Bool {
        if case .file = self { return true }
        return false
    }

    /// Only a still image goes to the clipboard.
    var canCopy: Bool { !isVideo }

    /// A history screenshot lives in the app's cache, which Finder should
    /// not be sent to; every other row has a real file to show.
    var canReveal: Bool {
        switch self {
        case .history(let entry): return entry.kind == .recording
        case .file: return true
        }
    }
}

/// A list of captures on one side and the selected one's preview on the
/// other, as Finder's column view shows a file beside its folder. Narrow
/// surfaces put the preview above the list instead.
private struct RecentCaptureBrowser: View {
    let rows: [RecentCaptureRow]
    let size: CGSize?
    @ObservedObject private var l10n = L10n.shared
    @State private var selectedID: String?
    @StateObject private var keys = RecentCaptureKeyMonitor()

    private var text: RecentCaptureStrings { FeatureStrings.recentCaptures(l10n.language) }

    /// The moment a capture was taken, the same way in every language, as
    /// asked for: month, day and year, then the time to the second.
    static let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "MM/dd/yyyy, HH:mm:ss"
        return formatter
    }()

    private var selected: RecentCaptureRow? {
        rows.first { $0.id == selectedID } ?? rows.first
    }

    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            if width >= 400 {
                HStack(spacing: 0) {
                    list.frame(width: min(320, max(180, width * 0.4)))
                    Divider().padding(.horizontal, 8)
                    preview.frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            } else {
                VStack(spacing: 8) {
                    preview.frame(height: proxy.size.height * 0.45)
                    Divider()
                    list
                }
            }
        }
        .frame(height: size?.height ?? 320)
        .background(RecentCaptureWindowReader(monitor: keys))
        .onAppear(perform: keys.install)
        .onDisappear(perform: keys.remove)
        .onReceive(keys.$press) { press in
            if let press { step(by: press.offset) }
        }
    }

    /// The arrow keys walk the list, the preview following the selection.
    private func step(by offset: Int) {
        guard !rows.isEmpty else { return }
        let index = selected.flatMap { current in rows.firstIndex { $0.id == current.id } } ?? 0
        selectedID = rows[min(rows.count - 1, max(0, index + offset))].id
    }

    private var list: some View {
        ScrollViewReader { reader in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 2) {
                    ForEach(rows) { row in
                        rowView(row).id(row.id)
                    }
                }
                .padding(.vertical, 2)
            }
            // A row reached by the keys scrolls into view.
            .onChange(of: selectedID) { _, id in
                guard let id else { return }
                withAnimation(.easeOut(duration: 0.12)) { reader.scrollTo(id) }
            }
        }
    }

    private func title(_ row: RecentCaptureRow) -> String {
        switch row {
        case .history(let entry):
            if entry.kind == .recording, let name = entry.recordingURL?.lastPathComponent { return name }
            return entry.kind == .screenshot ? text.screenshot : text.recording
        case .file(let item): return item.name
        }
    }

    private func rowView(_ row: RecentCaptureRow) -> some View {
        let isSelected = row.id == selected?.id
        return HStack(spacing: 8) {
            RecentCaptureThumbnail(row: row, size: CGSize(width: 26, height: 18), cornerRadius: 3)
            VStack(alignment: .leading, spacing: 1) {
                Text(title(row))
                    .font(.system(size: 11.5, weight: .medium))
                    .lineLimit(1)
                    .truncationMode(.middle)
                Text(Self.dateFormatter.string(from: row.date))
                    .font(.system(size: 9).monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 4)
            if row.canCopy {
                RecentCaptureCopyButton { copy(row, completion: $0) }
            }
            if row.canReveal {
                RecentCaptureRevealButton { reveal(row) }
            }
            RecentCaptureIconButton(symbol: "trash", title: row.isFile ? text.moveToTrash : text.remove) {
                delete(row)
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 5)
        .background(
            RoundedRectangle(cornerRadius: 7, style: .continuous)
                .fill(isSelected ? Color.primary.opacity(0.14) : Color.clear)
        )
        .contentShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
        // Double-click opens, as in Finder: a history screenshot back into
        // its editor, anything else in its own app.
        .onTapGesture(count: 2) { open(row) }
        .onTapGesture { selectedID = row.id }
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    @ViewBuilder
    private var preview: some View {
        if let selected {
            VStack(spacing: 6) {
                RecentCaptureThumbnail(row: selected, size: CGSize(width: 640, height: 420),
                                       cornerRadius: 8, fullSize: true)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .onTapGesture(count: 2) { open(selected) }
                Text(title(selected))
                    .font(.system(size: 11, weight: .semibold))
                    .lineLimit(1)
                    .truncationMode(.middle)
                Text(Self.dateFormatter.string(from: selected.date))
                    .font(.system(size: 9.5).monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            .id(selected.id)
        }
    }

    private func copy(_ row: RecentCaptureRow, completion: @escaping (Bool) -> Void) {
        switch row {
        case .history(let entry): RecentCaptureService.shared.copy(entry, completion: completion)
        case .file(let item): RecentCaptureFolderService.shared.copy(item, completion: completion)
        }
    }

    /// A folder file goes to the Trash; a history entry leaves the history.
    /// The selection moves on to the row that takes its place.
    private func delete(_ row: RecentCaptureRow) {
        if let index = rows.firstIndex(of: row), row.id == selected?.id {
            let remaining = rows.filter { $0.id != row.id }
            selectedID = remaining.isEmpty ? nil : remaining[min(index, remaining.count - 1)].id
        }
        switch row {
        case .history(let entry): RecentCaptureService.shared.remove(entry)
        case .file(let item): RecentCaptureFolderService.shared.trash(item)
        }
    }

    private func reveal(_ row: RecentCaptureRow) {
        switch row {
        case .history(let entry): RecentCaptureService.shared.reveal(entry)
        case .file(let item): RecentCaptureFolderService.shared.reveal(item)
        }
    }

    private func open(_ row: RecentCaptureRow) {
        switch row {
        case .history(let entry): RecentCaptureService.shared.open(entry)
        case .file(let item): RecentCaptureFolderService.shared.open(item)
        }
    }
}

/// Copies a screenshot to the clipboard in place, and answers with a check for
/// a moment so the copy is seen without leaving the list.
private struct RecentCaptureCopyButton: View {
    let copy: (@escaping (Bool) -> Void) -> Void
    @ObservedObject private var l10n = L10n.shared
    @State private var copied = false
    @State private var resetWork: DispatchWorkItem?

    var body: some View {
        let strings = FeatureStrings.clipboard(l10n.language)
        Button {
            copy { succeeded in
                guard succeeded else { return }
                copied = true
                resetWork?.cancel()
                let work = DispatchWorkItem { copied = false }
                resetWork = work
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.2, execute: work)
            }
        } label: {
            Image(systemName: copied ? "checkmark" : "doc.on.doc")
                .font(.system(size: 10.5, weight: .semibold))
                .foregroundStyle(copied ? Color.green : Color.secondary)
                .frame(width: 22, height: 22)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(copied ? strings.copied : strings.copy)
        .accessibilityLabel(copied ? strings.copied : strings.copy)
        .onDisappear { resetWork?.cancel() }
    }
}

private struct RecentCaptureRevealButton: View {
    let action: () -> Void
    @ObservedObject private var l10n = L10n.shared

    var body: some View {
        RecentCaptureIconButton(symbol: "folder", title: l10n.s.mediaOpenInFinder, action: action)
    }
}

/// A row's small plain action: an icon, named for VoiceOver and the pointer.
private struct RecentCaptureIconButton: View {
    let symbol: String
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 10.5, weight: .semibold))
                .foregroundStyle(.secondary)
                .frame(width: 22, height: 22)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(title)
        .accessibilityLabel(title)
    }
}

/// Up and Down, in whichever window the list is drawn: the island, the menu
/// panel or the palette. A field being typed in keeps its own arrows, and
/// another window's keys are never taken.
private final class RecentCaptureKeyMonitor: ObservableObject {
    struct Press: Equatable {
        let serial: Int
        let offset: Int
    }

    @Published private(set) var press: Press?
    weak var window: NSWindow?
    private var monitor: Any?
    private var serial = 0

    func install() {
        guard monitor == nil else { return }
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self, let window = self.window, event.window === window, window.isKeyWindow,
                  !(window.firstResponder is NSTextView),
                  event.modifierFlags.intersection([.command, .control, .option, .shift]).isEmpty
            else { return event }
            let offset: Int
            switch event.keyCode {
            case 125: offset = 1
            case 126: offset = -1
            default: return event
            }
            self.serial += 1
            self.press = Press(serial: self.serial, offset: offset)
            return nil
        }
    }

    func remove() {
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
    }

    deinit { remove() }
}

/// Tells the key monitor which window the list is in.
private struct RecentCaptureWindowReader: NSViewRepresentable {
    let monitor: RecentCaptureKeyMonitor

    func makeNSView(context: Context) -> NSView {
        let view = ReaderView()
        view.monitor = monitor
        return view
    }

    func updateNSView(_ view: NSView, context: Context) {
        (view as? ReaderView)?.monitor = monitor
        monitor.window = view.window
    }

    private final class ReaderView: NSView {
        weak var monitor: RecentCaptureKeyMonitor?

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            monitor?.window = window
        }
    }
}

/// A capture's picture at the size asked for, drawn off the main thread so a
/// long list never stalls: the list's small icons, or the full preview.
private struct RecentCaptureThumbnail: View {
    let row: RecentCaptureRow
    let size: CGSize
    var cornerRadius: CGFloat = 7
    /// The preview pane: fills its space instead of a fixed frame, and reads
    /// a history screenshot at full resolution rather than its thumbnail.
    var fullSize = false
    @State private var image: NSImage?

    var body: some View {
        ZStack {
            if let image {
                Image(nsImage: image)
                    .resizable()
                    .interpolation(.high)
                    .scaledToFit()
                    .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            } else {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(Color.primary.opacity(0.08))
                Image(systemName: row.isVideo ? "film" : "photo")
                    .font(.system(size: fullSize ? 28 : 10, weight: .medium))
                    .foregroundStyle(.tertiary)
            }
        }
        .frame(width: fullSize ? nil : size.width, height: fullSize ? nil : size.height)
        .onAppear(perform: load)
        .onChange(of: row) { _, _ in load() }
    }

    private func load() {
        let requested = row
        switch row {
        case .history(let entry):
            let history = RecentCaptureService.shared
            if fullSize {
                image = history.thumbnail(for: entry)
                history.previewImage(for: entry) { loaded in
                    guard requested == row, let loaded else { return }
                    image = loaded
                }
            } else {
                image = history.thumbnail(for: entry)
            }
        case .file(let item):
            let service = RecentCaptureFolderService.shared
            image = service.cachedThumbnail(for: item, size: size)
            guard image == nil else { return }
            service.loadThumbnail(for: item, size: size) { loaded in
                guard requested == row else { return }
                image = loaded
            }
        }
    }
}

/// Borderless palette content. Its compact fixed width keeps the same list
/// readable over either editor without covering the work area.
struct RecentCapturesWindowView: View {
    var onClose: () -> Void

    var body: some View {
        RecentCapturesView(onClose: onClose)
            .padding(14)
            .frame(width: 440)
            .background(HUDBackdrop(cornerRadius: 18, contrast: .high))
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}
