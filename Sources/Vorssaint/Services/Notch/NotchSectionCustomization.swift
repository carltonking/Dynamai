// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import Foundation

/// The user's own names and Option-Command keys for the island's sections,
/// and the order the sections gallery is dragged into. Kept pure so the
/// rules hold without an island: every section keeps exactly one key, and a
/// name left empty is the section's own again.
enum NotchSectionCustomization {
    /// The agent chats share one tile in the gallery; its name lives here.
    static let agentChatID = "agentChat"
    /// Option-Command and this key bring back the gallery from any page, so
    /// no section can take it.
    static let galleryKey = "h"
    /// Long enough for any language's section name, short enough for a tile.
    static let nameLimit = 32

    // MARK: - Storage

    /// Stored as a JSON object from a section's id to its value.
    static func decode(_ raw: String?) -> [String: String] {
        guard let data = raw?.data(using: .utf8), !data.isEmpty,
              let map = try? JSONDecoder().decode([String: String].self, from: data) else { return [:] }
        return map
    }

    static func encode(_ map: [String: String]) -> String {
        guard !map.isEmpty,
              let data = try? JSONEncoder().encode(map) else { return "" }
        return String(decoding: data, as: UTF8.self)
    }

    static func names(in defaults: UserDefaults = .standard) -> [String: String] {
        decode(defaults.string(forKey: DefaultsKey.notchSectionNames))
    }

    static func keys(in defaults: UserDefaults = .standard) -> [String: String] {
        decode(defaults.string(forKey: DefaultsKey.notchSectionShortcuts))
    }

    // MARK: - Names

    /// A name the tile can show, or nil to fall back to the section's own.
    static func sanitizedName(_ name: String) -> String? {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
            .components(separatedBy: .newlines).joined(separator: " ")
        guard !trimmed.isEmpty else { return nil }
        return String(trimmed.prefix(nameLimit))
    }

    static func name(for id: String, names: [String: String]) -> String? {
        names[id].flatMap(sanitizedName)
    }

    static func renaming(_ id: String, to name: String, names: [String: String]) -> [String: String] {
        var names = names
        names[id] = sanitizedName(name)
        return names
    }

    // MARK: - Keys

    /// A key the island can bind after Option-Command: one printable ASCII
    /// character other than a space, lowercased the way the key handler
    /// compares it. The last character typed wins, so a field that already
    /// holds the old key takes the new one.
    static func sanitizedKey(_ typed: String) -> String? {
        guard let character = typed.lowercased().last, character.isASCII,
              let scalar = character.unicodeScalars.first,
              scalar.value > 0x20, scalar.value < 0x7F,
              String(character) != galleryKey else { return nil }
        return String(character)
    }

    static func shortcutKey(for module: NotchModule, keys: [String: String]) -> String {
        keys[module.rawValue].flatMap(sanitizedKey) ?? module.shortcutKey
    }

    /// Gives `module` the key. A section that held it takes `module`'s old
    /// key in exchange, so no two sections ever answer the same key and none
    /// is left without one. Keys equal to a section's own are not stored.
    static func assigning(_ typed: String, to module: NotchModule,
                          keys: [String: String]) -> [String: String] {
        guard let key = sanitizedKey(typed) else { return keys }
        let previous = shortcutKey(for: module, keys: keys)
        guard key != previous else { return keys }
        var keys = keys
        if let holder = NotchModule.allCases.first(where: { $0 != module && shortcutKey(for: $0, keys: keys) == key }) {
            keys[holder.rawValue] = previous
        }
        keys[module.rawValue] = key
        return keys.filter { id, key in NotchModule(rawValue: id).map { $0.shortcutKey != key } ?? false }
    }

    // MARK: - Order

    /// The gallery with `module` stepped `offset` places, or nil at either end.
    static func moving(_ module: NotchModule, by offset: Int, in visible: [NotchModule]) -> [NotchModule]? {
        guard let from = visible.firstIndex(of: module) else { return nil }
        let to = from + offset
        guard to != from, visible.indices.contains(to) else { return nil }
        var moved = visible
        moved.remove(at: from)
        moved.insert(module, at: to)
        return moved
    }

    /// The full stored order after the gallery was dragged into `visible`.
    /// Sections not shown (hidden, unavailable, filtered) keep their places;
    /// the shown ones take the shown places in their new order. The agent
    /// chats are one tile, so they move together where that tile went.
    static func reorderingSections(_ visible: [NotchModule], in stored: [NotchModule]) -> [NotchModule] {
        var seen = Set<NotchModule>()
        var full = (stored + NotchModule.allCases).filter { seen.insert($0).inserted }
        let agents = full.filter(\.isAgentChat)
        var placed = Set<NotchModule>()
        let expanded = visible.flatMap { $0.isAgentChat ? agents : [$0] }.filter { placed.insert($0).inserted }
        var next = expanded.makeIterator()
        for index in full.indices where placed.contains(full[index]) {
            if let module = next.next() { full[index] = module }
        }
        return full
    }
}
