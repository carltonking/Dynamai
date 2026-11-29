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
        positionOnly(suite)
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

    /// "Hide everything left of the arrow": off by default; while on, position
    /// alone decides and the per-app choices wait, untouched, to come back.
    static func positionOnly(_ suite: TestSuite) {
        let preferences = source("Common/Preferences.swift")
        let feature = source("HiddenBarFeature.swift")
        let advanced = source("Features/Settings/AdvancedSettingsViewController.swift")
        let window = source("Features/Preferences/PreferencesWindowController.swift")
        let catalog = source("Features/StatusBar/Layout/MenuBarItemCatalog.swift")
        suite.expect(feature.contains("UserDefaults.Key.positionOnlyHiding: false"),
                     "the rule is off by default, so per-app choices work as before")
        suite.expect(preferences.contains("!positionOnlyHiding && pinnedSectionsChoice"),
                     "while the rule is on, the per-app table does not decide")
        let setter = preferences.components(separatedBy: "static var positionOnlyHiding: Bool {").last ?? ""
        let setterBody = setter.components(separatedBy: "// macOS 27, direct build: what happens").first ?? ""
        suite.expect(!setterBody.contains("removeObject") && !setterBody.contains("pinnedSections.sections"),
                     "turning the rule on never erases the per-app choices, so turning it off restores them")
        suite.expect(advanced.contains("read: { Preferences.pinnedSectionsChoice }")
                     && advanced.contains("pinned?.isEnabled = !Preferences.positionOnlyHiding"),
                     "the Pinned sections switch keeps its own value and waits, greyed, while the rule is on")
        suite.expect(window.contains("Preferences.positionOnlyHiding ? PositionOnlyNoticePane()")
                     && window.contains("forName: .positionOnlyHidingChanged"),
                     "the Icons tab says what decides instead of offering choices that would not apply")
        suite.expect(catalog.contains("Preferences.pinnedSectionsEnabled ? UserDefaultsPinnedSections().sections : [:]"),
                     "the palette's list follows position while the rule is on")
        let keys = ["Hide everything left of the arrow",
                    "Every icon left of the arrow hides and every icon right of it shows. Your choices in Icons are kept and come back when this is off. Applies at the next collapse.",
                    "Icons are placed by position while “Hide everything left of the arrow” is on in Advanced. Your choices here come back when it is off."]
        let languages = ["de", "es", "fr", "it", "ja", "ko", "pt-BR", "ru", "sk", "tr", "uk", "zh-HK", "zh-Hans", "zh-TW"]
        let missing = languages.filter { language in
            let table = (try? String(contentsOfFile: "Resources/\(language).lproj/HiddenBar.strings", encoding: .utf8)) ?? ""
            return !keys.allSatisfy { table.contains("\"\($0)\" = ") }
        }
        suite.expect(missing.isEmpty, "the rule's words are in every language (\(missing.joined(separator: ", ")))")
    }
}
