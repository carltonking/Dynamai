// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import AppKit
import SwiftUI

/// The Vertus settings: the switch and where the conversation stands. There
/// is one Vertus, so there is no agent to choose. The page itself is the
/// shared chat page carrying `NotchHermesChatService.hub`, with the agent's
/// screen on top of it.
struct NotchVertusHubChatSettingsControls: View {
    @ObservedObject private var chat = NotchHermesChatService.hub
    @ObservedObject private var guest = NotchVertusGuestService.shared
    @ObservedObject private var l10n = L10n.shared
    @AppStorage(DefaultsKey.notchVertusHubChatEnabled) private var enabled = false
    private var words: NotchVertusHubChatStrings { FeatureStrings.notchVertusHubChat(l10n.language) }
    private var text: NotchHermesChatStrings { chat.strings(l10n.language) }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Toggle(words.enable, isOn: $enabled)
                .disabled(!AppFeature.notchVertusHubChat.isAvailable)
            Text(words.description).font(.caption).foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            if enabled { status }
        }
        .onChange(of: enabled) { _, _ in
            chat.syncWithPreferences()
            guest.syncWithPreferences()
        }
    }

    @ViewBuilder private var status: some View {
        switch chat.state {
        case .off:
            EmptyView()
        case .connecting:
            Label(text.connecting, systemImage: "clock")
                .font(.caption).foregroundStyle(.secondary)
        case .ready:
            Label(chat.modelName ?? text.ready, systemImage: "checkmark.circle")
                .font(.caption).foregroundStyle(.secondary)
        case .failed(let failure):
            HStack(spacing: 8) {
                Label(chat.describe(failure, language: l10n.language), systemImage: "exclamationmark.triangle")
                    .font(.caption).foregroundStyle(.orange)
                    .fixedSize(horizontal: false, vertical: true)
                Button(text.retry) { chat.retry() }
                    .controlSize(.small)
            }
        }
    }
}

/// The Vertus page's top row: the VERTUS logo and, while Vertus has a
/// computer of its own, the button that shows its screen. The page talks to
/// one agent only, so there is no menu of agents.
struct NotchVertusHubBand: View {
    @ObservedObject private var guest = NotchVertusGuestService.shared
    @ObservedObject private var l10n = L10n.shared

    private var words: NotchVertusHubChatStrings { FeatureStrings.notchVertusHubChat(l10n.language) }

    var body: some View {
        HStack(spacing: 6) {
            // The VERTUS logo itself (hexagon and lettering), not the name
            // set in the system font the iMessage agents use.
            VertusWordmark(height: 13)
                .foregroundStyle(.white.opacity(0.9))
                .help(words.title)
                .accessibilityLabel(words.title)
            if guest.hasGuest {
                // Lit while the screen shows, as a toggle.
                NotchIconButton(symbol: "desktopcomputer",
                                title: guest.panelOpen ? words.hideScreen : words.showScreen,
                                selected: guest.panelOpen) {
                    guest.panelOpen.toggle()
                }
            }
        }
        .onAppear {
            // The page can be switched on from the island's content list,
            // which does not pass through the feature's settings.
            guest.syncWithPreferences()
            if !guest.agentLoaded { guest.refreshAgent() }
        }
    }
}

/// The agent's screen under the band: live while it is on screen, with who
/// holds it below, and the VM's power when it is a VM (the desktop of
/// Vertus's server is always on). While the person holds control, the
/// pointer and the keys over the picture go to the VM.
struct NotchVertusGuestPanel: View {
    @ObservedObject private var guest = NotchVertusGuestService.shared
    @ObservedObject private var l10n = L10n.shared
    @Environment(\.notchSettingsPreview) private var preview

    private var words: NotchVertusHubChatStrings { FeatureStrings.notchVertusHubChat(l10n.language) }

    var body: some View {
        VStack(spacing: 6) {
            screen
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            if guest.hasGuest { controls }
        }
        // A settings preview draws the panel without streaming anything.
        .onAppear { if !preview { guest.setPanelOnScreen(true) } }
        .onDisappear { if !preview { guest.setPanelOnScreen(false) } }
    }

    private var shape: RoundedRectangle { RoundedRectangle(cornerRadius: 10, style: .continuous) }

    @ViewBuilder private var screen: some View {
        ZStack {
            shape.fill(Color.white.opacity(0.06))
            if !guest.hasGuest {
                message(words.noGuest(guest.agentName), symbol: "desktopcomputer")
            } else if let power = guest.power {
                VStack(spacing: 8) {
                    ProgressView().controlSize(.small)
                    message(power == .booting ? words.booting : words.shuttingDown, symbol: nil)
                }
            } else if let status = guest.status {
                switch status.state {
                case .running:
                    NotchVertusGuestLive(live: guest.live, controlling: guest.controlling,
                                         waiting: message(words.waitingForScreen, symbol: nil))
                        .clipShape(shape)
                        .accessibilityLabel(words.screen)
                case .none:
                    message(words.guestNone, symbol: "desktopcomputer")
                case .stopped, .unknown:
                    // The server's desktop has no power button here, so its
                    // line says what is wrong rather than that it is off.
                    message(status.kind == .display ? words.displayDown : status.error ?? words.guestOff,
                            symbol: "power")
                }
            } else if guest.serverUnreachable {
                message(words.serverUnreachable, symbol: "exclamationmark.triangle")
            } else {
                ProgressView().controlSize(.small)
            }
        }
        .overlay {
            // The picture is live input while the person holds it.
            if guest.controlling {
                shape.strokeBorder(Color.accentColor.opacity(0.9), lineWidth: 2)
                    .allowsHitTesting(false)
            }
        }
    }

    private func message(_ text: String, symbol: String?) -> some View {
        VStack(spacing: 6) {
            if let symbol {
                Image(systemName: symbol).font(.system(size: 18)).foregroundStyle(.white.opacity(0.4))
            }
            Text(text)
                .font(.system(size: 11.5))
                .foregroundStyle(.white.opacity(0.65))
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(12)
    }

    private var controls: some View {
        HStack(spacing: 6) {
            Text(caption)
                .font(.system(size: 10.5))
                .foregroundStyle(guest.problem == nil && !guest.serverUnreachable
                                 ? Color.white.opacity(0.55) : Color.orange)
                .lineLimit(2)
                .help(caption)
            Spacer(minLength: 4)
            if guest.status?.isRunning == true {
                if guest.controlling || guest.status?.controller == .user {
                    NotchPillButton(title: words.handBack, prominent: true) { guest.handBack() }
                        .disabled(guest.changingControl)
                }
                if !guest.controlling {
                    NotchPillButton(title: words.takeControl, prominent: guest.status?.controller != .user) {
                        guest.takeControl()
                    }
                    .disabled(guest.changingControl || guest.power != nil || preview)
                }
                if VertusGuestSupport.showsPowerControls(guest.status) {
                    NotchPillButton(title: words.shutDown) { guest.stop() }
                        .disabled(guest.power != nil || preview)
                }
            } else if VertusGuestSupport.showsPowerControls(guest.status) {
                NotchPillButton(title: words.boot, prominent: true) { guest.boot() }
                    .disabled(guest.power != nil || preview)
            }
        }
    }

    /// What is happening on the screen, or what the hub last refused.
    private var caption: String {
        if guest.serverUnreachable { return words.serverUnreachable }
        if let problem = guest.problem { return problem }
        guard guest.status?.isRunning == true else { return "" }
        if guest.controlling { return words.youHaveControl }
        if guest.status?.controller == .user { return words.heldElsewhere }
        return words.agentHasControl
    }
}

/// The live picture, or what shows until the first frame: the one view a
/// new frame redraws.
private struct NotchVertusGuestLive<Waiting: View>: View {
    @ObservedObject var live: NotchVertusGuestFrame
    let controlling: Bool
    let waiting: Waiting

    var body: some View {
        if let frame = live.image {
            NotchVertusGuestScreen(frame: frame, controlling: controlling)
        } else {
            waiting
        }
    }
}

/// The VM's picture, drawn by a layer so a new frame costs no SwiftUI
/// layout, and the surface that takes the pointer and keys while the person
/// holds control.
private struct NotchVertusGuestScreen: NSViewRepresentable {
    let frame: CGImage
    let controlling: Bool

    func makeNSView(context: Context) -> NotchVertusGuestScreenView { NotchVertusGuestScreenView() }

    func updateNSView(_ view: NotchVertusGuestScreenView, context: Context) {
        view.show(frame)
        view.setControlling(controlling)
    }

    static func dismantleNSView(_ view: NotchVertusGuestScreenView, coordinator: ()) {
        view.setControlling(false)
    }
}

final class NotchVertusGuestScreenView: NSView {
    private var frameSize = CGSize.zero
    private var controlling = false
    /// The RFB mask of the buttons held down over the picture.
    private var held = 0

    private var guest: NotchVertusGuestService { .shared }

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        layer?.contentsGravity = .resizeAspect
        layer?.backgroundColor = NSColor.black.cgColor
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { nil }

    override var isFlipped: Bool { true }
    override var acceptsFirstResponder: Bool { controlling }
    // The island never activates the app; the first click on the picture is
    // already the person's click in the VM.
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    func show(_ image: CGImage) {
        frameSize = CGSize(width: image.width, height: image.height)
        if layer?.contents as AnyObject? !== image { layer?.contents = image }
    }

    func setControlling(_ on: Bool) {
        guard on != controlling else { return }
        controlling = on
        if on {
            // Take the keyboard as control is granted, so the first key
            // pressed already goes to the VM.
            DispatchQueue.main.async { [weak self] in
                guard let self, self.controlling, let window = self.window else { return }
                window.makeFirstResponder(self)
            }
        } else {
            held = 0
            if window?.firstResponder === self { window?.makeFirstResponder(nil) }
            guest.keyboardCaptured = false
        }
    }

    override func becomeFirstResponder() -> Bool {
        guest.keyboardCaptured = controlling
        return true
    }

    override func resignFirstResponder() -> Bool {
        guest.keyboardCaptured = false
        return true
    }

    // MARK: Pointer

    private func pixel(_ event: NSEvent, clamped: Bool) -> CGPoint? {
        VertusGuestSupport.pixel(at: convert(event.locationInWindow, from: nil), view: bounds.size,
                                 frame: frameSize, clamped: clamped)
    }

    private func modifierKeys(_ event: NSEvent) -> [String] {
        let flags = event.modifierFlags
        return VertusGuestSupport.modifiers(command: flags.contains(.command), control: flags.contains(.control),
                                            option: flags.contains(.option), shift: flags.contains(.shift))
    }

    private func press(_ event: NSEvent) {
        guard controlling else { return }
        if window?.firstResponder !== self { window?.makeFirstResponder(self) }
        let bit = VertusGuestSupport.buttonMask(VertusGuestSupport.button(appKitNumber: event.buttonNumber))
        guard bit != 0, let point = pixel(event, clamped: false) else { return }
        held |= bit
        // Modifiers go with the press, so Shift-click and Control-click
        // select and open menus as they would at the VM's own keyboard.
        let modifiers = modifierKeys(event)
        guest.send(modifiers.map { .key($0, down: true) }
                   + [.pointer(x: Int(point.x), y: Int(point.y), buttons: held)]
                   + modifiers.reversed().map { .key($0, down: false) })
    }

    private func move(_ event: NSEvent) {
        guard controlling, held != 0, let point = pixel(event, clamped: true) else { return }
        guest.drag(.pointer(x: Int(point.x), y: Int(point.y), buttons: held))
    }

    private func release(_ event: NSEvent) {
        guard controlling else { return }
        let bit = VertusGuestSupport.buttonMask(VertusGuestSupport.button(appKitNumber: event.buttonNumber))
        guard bit != 0, held & bit != 0, let point = pixel(event, clamped: true) else { return }
        let before = held
        held &= ~bit
        // Each request is a new VNC connection that starts with no buttons
        // down, so the press is restated before it is let go: otherwise the
        // VM would never hear the release.
        guest.send([.pointer(x: Int(point.x), y: Int(point.y), buttons: before),
                    .pointer(x: Int(point.x), y: Int(point.y), buttons: held)])
    }

    override func mouseDown(with event: NSEvent) { controlling ? press(event) : super.mouseDown(with: event) }
    override func rightMouseDown(with event: NSEvent) { controlling ? press(event) : super.rightMouseDown(with: event) }
    override func otherMouseDown(with event: NSEvent) { controlling ? press(event) : super.otherMouseDown(with: event) }
    override func mouseDragged(with event: NSEvent) { controlling ? move(event) : super.mouseDragged(with: event) }
    override func rightMouseDragged(with event: NSEvent) { controlling ? move(event) : super.rightMouseDragged(with: event) }
    override func otherMouseDragged(with event: NSEvent) { controlling ? move(event) : super.otherMouseDragged(with: event) }
    override func mouseUp(with event: NSEvent) { controlling ? release(event) : super.mouseUp(with: event) }
    override func rightMouseUp(with event: NSEvent) { controlling ? release(event) : super.rightMouseUp(with: event) }
    override func otherMouseUp(with event: NSEvent) { controlling ? release(event) : super.otherMouseUp(with: event) }

    override func scrollWheel(with event: NSEvent) {
        guard controlling, let point = pixel(event, clamped: false) else {
            super.scrollWheel(with: event)
            return
        }
        guest.scrolled(deltaY: Double(event.scrollingDeltaY), precise: event.hasPreciseScrollingDeltas, at: point)
    }

    // MARK: Keyboard

    override func keyDown(with event: NSEvent) {
        guard controlling else {
            super.keyDown(with: event)
            return
        }
        // Escape is the way out, as the panel says.
        if event.keyCode == 53 {
            guest.handBack()
            return
        }
        guard let key = VertusGuestSupport.keyName(keyCode: event.keyCode,
                                                   characters: event.charactersIgnoringModifiers) else { return }
        guest.send(VertusGuestSupport.keystroke(key, modifiers: modifierKeys(event)))
    }

    // Each keystroke is pressed and released in one batch (see
    // `VertusGuestSupport`), so a release has nothing left to say.
    override func keyUp(with event: NSEvent) {
        if !controlling { super.keyUp(with: event) }
    }

    /// Command shortcuts reach a window as key equivalents before they are
    /// key presses; while the person drives the VM they are the VM's
    /// (Command-C copies there, as Control-C), not this app's.
    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        guard controlling, window?.firstResponder === self, event.type == .keyDown else {
            return super.performKeyEquivalent(with: event)
        }
        keyDown(with: event)
        return true
    }
}
