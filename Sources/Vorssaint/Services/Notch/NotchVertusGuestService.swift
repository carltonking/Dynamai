// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import AppKit
import Combine
import Foundation
import ImageIO

/// The Vertus page's view of Vertus's computer: the hub's `claude` agent and
/// its Linux desktop, live, with the person able to take the screen over from
/// the agent and hand it back. The desktop is a guest VM the hub runs, or, on
/// Vertus's own server, that server's desktop, which is always on.
///
/// The conversation itself is `NotchHermesChatService.hub`; this service only
/// knows the agent and its computer, on the same hub the conversation chose
/// (`VertusHubSupport.endpoint`). Main thread only. Nothing runs while the
/// feature is off, and the screen streams only while someone can see it.
final class NotchVertusGuestService: ObservableObject {
    static let shared = NotchVertusGuestService()

    /// Boot or stop under way, so the buttons wait and the panel says so.
    enum Power: Equatable { case booting, stopping }

    /// Vertus as the hub lists it; nil until the hub says, or when it lists
    /// no `claude`.
    @Published private(set) var agent: VertusHubAgent?
    /// The hub answered the agent list at least once.
    @Published private(set) var agentLoaded = false
    /// The agent's computer as last reported; nil until the hub says.
    @Published private(set) var status: VertusGuestStatus?
    /// The newest frame of the agent's screen, published on its
    /// own: a frame arrives several times a second and must redraw only the
    /// picture, not the page around it.
    let live = NotchVertusGuestFrame()
    private(set) var frame: CGImage? {
        get { live.image }
        set { if live.image !== newValue { live.image = newValue } }
    }
    @Published private(set) var power: Power?
    /// The person holds the screen from this page: pointer and keys on the
    /// picture go to the VM.
    @Published private(set) var controlling = false
    /// A take-control or hand-back request is on its way.
    @Published private(set) var changingControl = false
    /// The last thing the hub refused or failed, in its own words.
    @Published private(set) var problem: String?
    /// Vertus's server did not answer the last request: the page says so in
    /// its own words, ahead of whatever the hub said before.
    @Published private(set) var serverUnreachable = false
    /// The screen panel is open on the page; kept while the island closes so
    /// it is there again next time.
    @Published var panelOpen = false {
        didSet { if panelOpen != oldValue { reconcile() } }
    }

    /// The picture view has the keyboard while the person holds control:
    /// the island's own key handling stands aside for it.
    var keyboardCaptured = false
    var capturesKeyboard: Bool { controlling && keyboardCaptured }

    /// The panel is on screen (its view appeared and has not gone).
    private var panelOnScreen = false
    private var active = false
    /// The hub chosen on the first request after the feature came on, read
    /// again once it stops answering: push.sh may have moved the server.
    private var hub: VertusHubSupport.Endpoint?
    private var subscriptions: Set<AnyCancellable> = []
    private var statusTimer: Timer?
    private var stream: GuestFrameStream?
    private var streamKey: String?
    /// This page took the screen, so leaving it hands it back; one taken
    /// from somewhere else is not this page's to give.
    private var tookControl = false
    private var pinnedForControl = false
    /// Counts control changes made here, so a status asked for before one
    /// cannot undo it when its answer lands after.
    private var controlEpoch = 0
    private var inputQueue = GuestInputQueue()
    private var inputInFlight = false
    private var scroll = VertusGuestSupport.ScrollAccumulator()
    private var lastPointerSent = Date.distantPast
    private var pendingPointer: GuestInput?
    private var pointerFlush: DispatchWorkItem?
    private var generation = UUID()

    private lazy var session: URLSession = {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.timeoutIntervalForRequest = 600
        return URLSession(configuration: configuration)
    }()

    private static let statusInterval: TimeInterval = 3

    private init() {}

    private static let agentID = VertusGuestSupport.agentID

    /// Vertus has a computer of its own. Before the list arrives the panel
    /// is offered, so a slow hub does not hide it.
    var hasGuest: Bool { agent?.hasGuest ?? !agentLoaded }

    /// What the page calls the agent: the hub's title for it, else its id.
    var agentName: String { agent?.displayName ?? Self.agentID }

    // MARK: Lifecycle

    /// Follows the feature and its switch; called with the chat service's.
    func syncWithPreferences() {
        let on = AppFeature.notchVertusHubChat.isAvailable
            && UserDefaults.standard.bool(forKey: DefaultsKey.notchVertusHubChatEnabled)
            && AppFeature.notch.isAvailable
        guard on != active else { return }
        active = on
        if on {
            let notch = NotchService.shared
            Publishers.CombineLatest4(notch.$expanded, notch.$selected, notch.$showingSections,
                                      notch.$showingAppPanel.combineLatest(notch.$showingCommandBar))
                .receive(on: DispatchQueue.main)
                .sink { [weak self] _ in self?.reconcile() }
                .store(in: &subscriptions)
            refreshAgent()
        } else {
            returnOwnControl()
            subscriptions.removeAll()
            stopStream()
            stopPolling()
            generation = UUID()
            agent = nil
            agentLoaded = false
            status = nil
            frame = nil
            power = nil
            problem = nil
            serverUnreachable = false
            // Chosen again next time, from the files as they are then.
            hub = nil
        }
    }

    /// Called by the panel as it comes and goes.
    func setPanelOnScreen(_ shown: Bool) {
        guard panelOnScreen != shown else { return }
        panelOnScreen = shown
        if shown { refreshStatus() }
        reconcile()
    }

    private var onPage: Bool {
        let notch = NotchService.shared
        return notch.expanded && notch.selected == .vertusHubChat
            && !notch.showingSections && !notch.showingAppPanel && !notch.showingCommandBar
    }

    /// Puts the stream, the polling and the control where the page now
    /// stands: control goes back to the agent the moment the screen is not in
    /// front of the person, and nothing streams that nobody sees.
    private func reconcile() {
        let expanded = NotchService.shared.expanded
        let page = onPage
        let visible = panelOpen && panelOnScreen
        if tookControl, !VertusGuestSupport.keepsControl(panelOpen: visible, expanded: expanded, onPage: page) {
            returnOwnControl()
        }
        guard active else { return }
        if visible && page { startPolling() } else { stopPolling() }
        if VertusGuestSupport.streams(panelOpen: visible, expanded: expanded, onPage: page,
                                      running: status?.isRunning == true) {
            startStream()
        } else {
            stopStream()
        }
    }

    // MARK: Agent

    /// Asks the hub about Vertus: its title, and whether it has a computer
    /// of its own to show.
    func refreshAgent() {
        withHub { [weak self] hub in
            guard let self else { return }
            let current = self.generation
            let request = Self.short(VertusGuestSupport.agents(token: hub.token, base: hub.baseURL))
            self.session.dataTask(with: request) { data, response, error in
                let status = (response as? HTTPURLResponse)?.statusCode ?? 0
                let listed = (200..<300).contains(status)
                let agent = listed ? VertusGuestSupport.agent(from: data) : nil
                DispatchQueue.main.async {
                    guard self.generation == current else { return }
                    self.heard(error, from: hub)
                    guard listed else { return }
                    self.agent = agent
                    self.agentLoaded = true
                    self.refreshStatus()
                }
            }.resume()
        }
    }

    // MARK: Status

    private func startPolling() {
        guard statusTimer == nil else { return }
        let timer = Timer(timeInterval: Self.statusInterval, repeats: true) { [weak self] _ in
            self?.refreshStatus()
        }
        RunLoop.main.add(timer, forMode: .common)
        statusTimer = timer
    }

    private func stopPolling() {
        statusTimer?.invalidate()
        statusTimer = nil
    }

    func refreshStatus() {
        guard active else { return }
        let epoch = controlEpoch
        withHub { [weak self] hub in
            guard let self else { return }
            let request = Self.short(VertusGuestSupport.guests(token: hub.token, base: hub.baseURL))
            self.session.dataTask(with: request) { data, response, error in
                let code = (response as? HTTPURLResponse)?.statusCode ?? 0
                let status = (200..<300).contains(code) ? VertusGuestSupport.status(from: data, agent: Self.agentID) : nil
                DispatchQueue.main.async {
                    self.heard(error, from: hub)
                    self.apply(status, epoch: epoch)
                }
            }.resume()
        }
    }

    private func apply(_ status: VertusGuestStatus?, epoch: Int? = nil) {
        guard active, let status else { return }
        // Asked before control changed here: it describes the screen as it
        // was, and would undo the change.
        if let epoch, epoch != controlEpoch { return }
        if self.status != status { self.status = status }
        // The agent took the screen back (or the hub restarted): this page
        // no longer drives it.
        if controlling, status.controller != .user { releaseControl() }
        if !status.isRunning, frame != nil { frame = nil }
        reconcile()
    }

    // MARK: Power

    func boot() { setPower(boot: true) }
    func stop() { setPower(boot: false) }

    private func setPower(boot: Bool) {
        // The server's own desktop is always on: nothing to start or stop.
        guard active, power == nil, VertusGuestSupport.showsPowerControls(status) else { return }
        let agent = Self.agentID
        if !boot { returnOwnControl() }
        power = boot ? .booting : .stopping
        problem = nil
        withHub { [weak self] hub in
            guard let self else { return }
            let request = VertusGuestSupport.power(agent, boot: boot, token: hub.token, base: hub.baseURL)
            self.session.dataTask(with: request) { data, response, error in
                let code = error == nil ? (response as? HTTPURLResponse)?.statusCode ?? 0 : 0
                let failure = VertusGuestSupport.failure(from: data, status: code)
                let status = failure == nil ? VertusGuestSupport.status(from: data, agent: agent) : nil
                DispatchQueue.main.async {
                    self.power = nil
                    self.heard(error, from: hub)
                    if let failure { self.problem = error.map(Self.reason) ?? failure }
                    if let status { self.apply(status) } else { self.refreshStatus() }
                }
            }.resume()
        }
    }

    // MARK: Control

    func takeControl() {
        guard active, !changingControl, status?.isRunning == true else { return }
        let agent = Self.agentID
        changingControl = true
        controlEpoch += 1
        problem = nil
        withHub { [weak self] hub in
            guard let self else { return }
            let request = VertusGuestSupport.control(agent, holder: .user, token: hub.token, base: hub.baseURL)
            self.session.dataTask(with: request) { data, response, error in
                let code = error == nil ? (response as? HTTPURLResponse)?.statusCode ?? 0 : 0
                let failure = VertusGuestSupport.failure(from: data, status: code)
                let status = VertusGuestSupport.status(from: data, agent: agent)
                DispatchQueue.main.async {
                    self.changingControl = false
                    guard self.active else { return }
                    self.heard(error, from: hub)
                    if let failure {
                        self.problem = error.map(Self.reason) ?? failure
                        return
                    }
                    if let status, self.status != status { self.status = status }
                    self.tookControl = true
                    self.controlling = true
                    self.scroll.reset()
                    // The island stays open while the person works in the
                    // VM, as it does while a file panel is up.
                    let notch = NotchService.shared
                    if !notch.pinned {
                        self.pinnedForControl = true
                        notch.pinned = true
                    }
                    self.reconcile()
                    // Still on the page and the panel? Otherwise the screen
                    // went back already in reconcile.
                    if self.controlling { self.restartStreamForControl() }
                }
            }.resume()
        }
    }

    /// Hand Back: gives the screen back to the agent, also when a person
    /// took it elsewhere (or a page that is gone left it taken), which would
    /// otherwise keep the agent locked out.
    func handBack() {
        guard tookControl || status?.controller == .user else { return }
        giveBack()
    }

    /// Gives back only what this page took: leaving the screen never takes
    /// it from a person driving it from somewhere else.
    private func returnOwnControl() {
        guard tookControl else { return }
        giveBack()
    }

    private func giveBack() {
        let agent = Self.agentID
        let wasControlling = controlling
        controlEpoch += 1
        releaseControl()
        inputQueue.removeAll()
        pendingPointer = nil
        pointerFlush?.cancel()
        pointerFlush = nil
        guard let hub else { return }
        let request = VertusGuestSupport.control(agent, holder: .agent, token: hub.token, base: hub.baseURL)
        session.dataTask(with: request) { [weak self] data, _, _ in
            let status = VertusGuestSupport.status(from: data, agent: agent)
            DispatchQueue.main.async { self?.apply(status) }
        }.resume()
        if wasControlling { restartStreamForControl() }
    }

    /// Before the app quits: the agent is never left locked out of its own
    /// screen by a person who is gone. Waits a moment at most.
    func handBackBeforeQuit() {
        guard tookControl, let hub else { return }
        releaseControl()
        let done = DispatchSemaphore(value: 0)
        var request = VertusGuestSupport.control(Self.agentID, holder: .agent, token: hub.token, base: hub.baseURL)
        request.timeoutInterval = 1
        session.dataTask(with: request) { _, _, _ in done.signal() }.resume()
        _ = done.wait(timeout: .now() + 1.2)
    }

    private func releaseControl() {
        tookControl = false
        if controlling { controlling = false }
        keyboardCaptured = false
        if pinnedForControl {
            pinnedForControl = false
            NotchService.shared.pinned = false
        }
    }

    private func restartStreamForControl() {
        stopStream()
        reconcile()
    }

    // MARK: Input

    /// Events from the picture, sent in order, one request at a time.
    func send(_ events: [GuestInput]) {
        guard controlling, !events.isEmpty else { return }
        flushPointer()
        inputQueue.enqueue(events)
        pump()
    }

    /// A pointer move with a button held. Moves go at most thirty times a
    /// second; the newest position always gets there.
    func drag(_ move: GuestInput) {
        guard controlling else { return }
        pendingPointer = move
        let wait = VertusGuestSupport.pointerInterval - Date().timeIntervalSince(lastPointerSent)
        if wait <= 0 {
            flushPointer()
            pump()
            return
        }
        guard pointerFlush == nil else { return }
        let work = DispatchWorkItem { [weak self] in
            self?.pointerFlush = nil
            self?.flushPointer()
            self?.pump()
        }
        pointerFlush = work
        DispatchQueue.main.asyncAfter(deadline: .now() + wait, execute: work)
    }

    func scrolled(deltaY: Double, precise: Bool, at pixel: CGPoint) {
        let clicks = scroll.clicks(deltaY: deltaY, precise: precise)
        guard clicks != 0 else { return }
        send([.scroll(x: Int(pixel.x), y: Int(pixel.y), clicks: clicks)])
    }

    private func flushPointer() {
        pointerFlush?.cancel()
        pointerFlush = nil
        guard let move = pendingPointer else { return }
        pendingPointer = nil
        lastPointerSent = Date()
        inputQueue.enqueue([move])
    }

    private func pump() {
        guard !inputInFlight, controlling, let hub, let batch = inputQueue.take() else { return }
        inputInFlight = true
        let request = VertusGuestSupport.input(Self.agentID, events: batch, token: hub.token, base: hub.baseURL)
        session.dataTask(with: request) { [weak self] data, response, error in
            let code = error == nil ? (response as? HTTPURLResponse)?.statusCode ?? 0 : 0
            let failure = VertusGuestSupport.failure(from: data, status: code)
            DispatchQueue.main.async {
                guard let self else { return }
                self.inputInFlight = false
                self.heard(error, from: hub)
                if let failure {
                    self.problem = error.map(Self.reason) ?? failure
                    // Refused because the screen is not ours (409): stop
                    // sending, and let the status say who has it now.
                    if code == 409 {
                        self.inputQueue.removeAll()
                        self.refreshStatus()
                        return
                    }
                }
                self.pump()
            }
        }.resume()
    }

    // MARK: Stream

    private func startStream() {
        let fps = VertusGuestSupport.fps(controlling: controlling)
        guard let hub else {
            stopStream()
            withHub { [weak self] _ in self?.reconcile() }
            return
        }
        // The hub is part of the key: a server set up while the stream ran
        // gets a stream of its own.
        let key = "\(hub.baseURL.absoluteString)@\(fps)"
        guard streamKey != key else { return }
        stopStream()
        streamKey = key
        let request = VertusGuestSupport.stream(Self.agentID, fps: fps, token: hub.token, base: hub.baseURL)
        let stream = GuestFrameStream(request: request) { [weak self] image in
            guard let self, self.streamKey == key else { return }
            self.frame = image
        } onEnd: { [weak self] in
            guard let self, self.streamKey == key else { return }
            // The hub ends the stream when the guest stops; the status says
            // whether to listen again.
            self.streamKey = nil
            self.stream = nil
            DispatchQueue.main.asyncAfter(deadline: .now() + 1) { self.refreshStatus() }
        }
        self.stream = stream
        stream.start()
    }

    private func stopStream() {
        stream?.cancel()
        stream = nil
        streamKey = nil
    }

    // MARK: Plumbing

    /// The hub the page talks to (Vertus's server when push.sh set one up,
    /// else this Mac's), chosen off the main thread from the files as they
    /// are now, as the conversation chooses it when it connects.
    private func withHub(_ use: @escaping (VertusHubSupport.Endpoint) -> Void) {
        if let hub {
            use(hub)
            return
        }
        let home = FileManager.default.homeDirectoryForCurrentUser
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            let hub = VertusHubSupport.endpoint(home: home)
            DispatchQueue.main.async {
                guard let self, self.active else { return }
                guard let hub else {
                    self.problem = "The VERTUS hub is not installed."
                    return
                }
                self.hub = hub
                use(hub)
            }
        }
    }

    /// What a request's answer says about the way to the hub. Vertus's
    /// server out of reach is said as such, and the hub is chosen again on
    /// the next request, so a server moved by push.sh is found. Never
    /// replaced by this Mac's hub: its agent is not this conversation.
    private func heard(_ error: Error?, from asked: VertusHubSupport.Endpoint) {
        let lost = asked.isCloud && VertusHubSupport.isUnreachable(error)
        if serverUnreachable != lost { serverUnreachable = lost }
        if lost, hub == asked { hub = nil }
    }

    private static func short(_ request: URLRequest) -> URLRequest {
        var request = request
        request.timeoutInterval = 15
        return request
    }

    private static func reason(_ error: Error) -> String {
        if let error = error as? URLError, error.code == .cannotConnectToHost {
            return "The VERTUS hub is not running."
        }
        return error.localizedDescription
    }
}

/// The picture of the agent's screen, apart from the rest of the guest's
/// state so a frame redraws only the view that shows it.
final class NotchVertusGuestFrame: ObservableObject {
    @Published fileprivate(set) var image: CGImage?
}

/// One live connection to `GET …/stream`, turning its multipart body into
/// decoded frames. A frame that arrives while the last one is still being
/// decoded replaces any waiting one: the picture shows the newest screen and
/// never falls behind.
private final class GuestFrameStream: NSObject, URLSessionDataDelegate {
    private let request: URLRequest
    private let onFrame: (CGImage) -> Void
    private let onEnd: () -> Void
    private let queue = DispatchQueue(label: "com.vorssaint.notch.vertus-guest-stream")
    private lazy var session: URLSession = {
        let operations = OperationQueue()
        operations.maxConcurrentOperationCount = 1
        operations.underlyingQueue = queue
        let configuration = URLSessionConfiguration.ephemeral
        // The hub sends a frame every half second or faster; this long a
        // silence means the stream is gone.
        configuration.timeoutIntervalForRequest = 30
        return URLSession(configuration: configuration, delegate: self, delegateQueue: operations)
    }()
    // Only touched on `queue`.
    private var parser = VertusGuestSupport.FrameParser()
    private var ended = false

    init(request: URLRequest, onFrame: @escaping (CGImage) -> Void, onEnd: @escaping () -> Void) {
        self.request = request
        self.onFrame = onFrame
        self.onEnd = onEnd
    }

    func start() {
        queue.async { self.session.dataTask(with: self.request).resume() }
    }

    func cancel() {
        queue.async {
            guard !self.ended else { return }
            self.ended = true
            self.session.invalidateAndCancel()
        }
    }

    func urlSession(_ session: URLSession, dataTask: URLSessionDataTask, didReceive response: URLResponse,
                    completionHandler: @escaping (URLSession.ResponseDisposition) -> Void) {
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        completionHandler((200..<300).contains(status) ? .allow : .cancel)
    }

    func urlSession(_ session: URLSession, dataTask: URLSessionDataTask, didReceive data: Data) {
        guard !ended else { return }
        // Only the newest whole frame of this chunk is worth decoding.
        guard let png = parser.append(data).last,
              let source = CGImageSourceCreateWithData(png as CFData, nil),
              let image = CGImageSourceCreateImageAtIndex(
                source, 0, [kCGImageSourceShouldCacheImmediately: true] as CFDictionary) else { return }
        DispatchQueue.main.async { [onFrame] in onFrame(image) }
    }

    func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
        let wasEnded = ended
        ended = true
        session.finishTasksAndInvalidate()
        guard !wasEnded else { return }
        DispatchQueue.main.async { [onEnd] in onEnd() }
    }
}
