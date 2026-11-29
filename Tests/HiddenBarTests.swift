// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import Foundation

/// The menu-bar hider's behavior that matters to its user. Hidden Bar's
/// sources are not part of the test build (they need the app), so, as for the
/// island's hotkeys, the wiring is checked in the source.
enum HiddenBarTests {
    static let root = "Sources/Vorssaint/HiddenBar/"

    static func source(_ path: String) -> String {
        (try? String(contentsOfFile: root + path, encoding: .utf8)) ?? ""
    }

    static func run(_ suite: TestSuite) {
        speed(suite)
    }

    /// Hiding answers at once: the slow read of every app's icons happens
    /// while the bar shows, the arrow flips with the click, and no click is
    /// dropped.
    static func speed(_ suite: TestSuite) {
        let engine = source("Features/StatusBar/Engine/NativeVisibilityEngine.swift")
        let controller = source("Features/StatusBar/StatusBarController.swift")
        suite.expect(engine.contains("layoutForCollapse { [weak self] layout in") && engine.contains("prefetchLayout()"),
                     "a collapse hides from the reading taken while the bar showed")
        suite.expect(engine.contains("itemFrame(toggle) == cached.arrow, runningBundleIdentifiers() == cached.running")
                     && engine.contains("displays() == cached.displays, pinsSections() == cached.pins"),
                     "the reading is read again when the arrow, the apps, the displays or the section rule changed")
        suite.expect(controller.contains("if isToggle && wantsFullBar {return}")
                     && controller.contains("if userInitiated, let button = btnExpandCollapse.button {\n            button.image = collapsedArrowImage"),
                     "a click is never dropped, and the arrow answers it at once")
    }
}
