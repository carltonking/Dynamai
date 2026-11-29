// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import Foundation

/// Customized sections keep every section reachable: one key each, a name
/// that falls back to the section's own, and an order that only moves what
/// the gallery showed.
enum NotchSectionCustomizationTests {
    static func run(_ suite: TestSuite) {
        keyContracts(suite)
        nameContracts(suite)
        orderContracts(suite)
        lookupContracts(suite)
    }

    private static func effectiveKeys(_ keys: [String: String]) -> [String] {
        NotchModule.allCases.map { NotchSectionCustomization.shortcutKey(for: $0, keys: keys) }
    }

    private static func keyContracts(_ suite: TestSuite) {
        typealias C = NotchSectionCustomization
        suite.expect(C.sanitizedKey("K") == "k" && C.sanitizedKey("ck") == "k" && C.sanitizedKey("7") == "7"
                     && C.sanitizedKey(".") == ".",
                     "a typed key is its last character, lowercased the way the island compares it")
        suite.expect(C.sanitizedKey("") == nil && C.sanitizedKey(" ") == nil && C.sanitizedKey("é") == nil
                     && C.sanitizedKey("🙂") == nil && C.sanitizedKey("\t") == nil,
                     "a space, a control character or a non-ASCII character cannot be a section key")
        suite.expect(C.sanitizedKey("H") == nil && !effectiveKeys([:]).contains(C.galleryKey)
                     && C.assigning("h", to: .controls, keys: [:]).isEmpty,
                     "Option-Command-H stays the way home: no section has it or can take it")

        // Controls is C and the mixer is V by default.
        let traded = C.assigning("v", to: .controls, keys: [:])
        suite.expect(C.shortcutKey(for: .controls, keys: traded) == "v"
                     && C.shortcutKey(for: .mixer, keys: traded) == "c",
                     "taking another section's key trades it for the old one")
        suite.expect(Set(effectiveKeys(traded)).count == NotchModule.allCases.count,
                     "after a trade every section still has its own key")

        let taken = Set(effectiveKeys([:])).union([C.galleryKey])
        let unused = "abcdefghijklmnopqrstuvwxyz0123456789[]\\/-`".map(String.init).first { !taken.contains($0) } ?? "~"
        let free = C.assigning(unused, to: .controls, keys: [:])
        suite.expect(C.shortcutKey(for: .controls, keys: free) == unused && free.count == 1,
                     "an unused key is simply taken")
        suite.expect(C.assigning("c", to: .controls, keys: free).isEmpty,
                     "a section given its own key back stores nothing")
        suite.expect(C.assigning(" ", to: .controls, keys: free) == free,
                     "an invalid key leaves the keys as they were")

        var keys: [String: String] = [:]
        for (typed, module) in [("v", NotchModule.controls), ("m", .files), ("c", .music), ("f", .mixer)] {
            keys = C.assigning(typed, to: module, keys: keys)
        }
        suite.expect(Set(effectiveKeys(keys)).count == NotchModule.allCases.count,
                     "any series of key changes keeps every section on a key of its own")
        suite.expect(C.decode(C.encode(keys)) == keys && C.encode([:]).isEmpty && C.decode("not json").isEmpty,
                     "custom keys survive being saved, and unreadable storage means none")
    }

    private static func nameContracts(_ suite: TestSuite) {
        typealias C = NotchSectionCustomization
        let named = C.renaming("captures", to: "  Shots \n", names: [:])
        suite.expect(C.name(for: "captures", names: named) == "Shots",
                     "a section name is saved trimmed")
        suite.expect(C.renaming("captures", to: "   ", names: named).isEmpty,
                     "clearing a name gives the section its own name back")
        suite.expect(C.sanitizedName(String(repeating: "x", count: 80))?.count == C.nameLimit,
                     "a name is kept to what a tile can show")
        suite.expect(C.sanitizedName("Two\nlines") == "Two lines",
                     "a pasted line break does not split a tile's name")
    }

    private static func orderContracts(_ suite: TestSuite) {
        typealias C = NotchSectionCustomization
        let stored: [NotchModule] = [.controls, .mixer, .music, .captures, .files]
        let order = C.reorderingSections([.files, .controls, .captures], in: stored)
        suite.expect(Array(order.prefix(5)) == [.files, .mixer, .music, .controls, .captures],
                     "dragging moves only the sections the gallery showed; the others keep their places")
        suite.expect(Set(order) == Set(NotchModule.allCases) && order.count == NotchModule.allCases.count,
                     "a reordered gallery still lists every section exactly once")

        let gallery: [NotchModule] = [.controls, .mixer, .music]
        suite.expect(C.moving(.mixer, by: -1, in: gallery) == [.mixer, .controls, .music]
                     && C.moving(.mixer, by: 1, in: gallery) == [.controls, .music, .mixer],
                     "a tile's arrows step it one place earlier or later")
        suite.expect(C.moving(.controls, by: -1, in: gallery) == nil && C.moving(.music, by: 1, in: gallery) == nil
                     && C.moving(.files, by: 1, in: gallery) == nil,
                     "the first tile cannot step earlier, the last cannot step later, and a hidden one does not move")

        let agents = NotchModule.allCases.filter(\.isAgentChat)
        if let tile = agents.last {
            let full = C.reorderingSections([], in: [])
            let visible = [tile] + full.filter { !$0.isAgentChat }
            let moved = C.reorderingSections(visible, in: full)
            suite.expect(Array(moved.prefix(agents.count)) == agents,
                         "the agent chats move together to where their one tile was dragged")
        }
    }

    private static func lookupContracts(_ suite: TestSuite) {
        let domain = "com.vorssaint.tests.notch-section-customization"
        let defaults = UserDefaults(suiteName: domain)!
        defaults.removePersistentDomain(forName: domain)
        defer { defaults.removePersistentDomain(forName: domain) }
        let keys = NotchSectionCustomization.assigning("v", to: .controls, keys: [:])
        defaults.set(NotchSectionCustomization.encode(keys), forKey: DefaultsKey.notchSectionShortcuts)
        let modules = NotchModule.allCases
        suite.expect(NotchSupport.moduleShortcut("v", modules: modules, in: defaults) == .controls
                     && NotchSupport.moduleShortcut("C", modules: modules, in: defaults) == .mixer,
                     "Option-Command follows the keys the user set")
        suite.expect(NotchSupport.moduleShortcut("v", modules: modules) == .mixer,
                     "without custom keys every section keeps its own")
    }
}
