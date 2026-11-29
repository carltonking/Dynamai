// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import Foundation

/// What the island's chat page needs from whatever carries its conversation:
/// the `hermes acp` server it starts itself, or the VERTUS hub already running.
protocol NotchAgentChatTransport: AnyObject {
    func start()
    func send(_ text: String)
    /// Words with files. An agent on this Mac gets the files' paths.
    func send(_ text: String, attachments: [URL])
    func cancel()
    func end()
    /// Answers an approval the agent is waiting on.
    func answer(_ approval: String, choice: NotchAgentApproval.Choice)
    /// The person cleared the page. A transport that carries the
    /// conversation on its side (Siri's model session) starts a new one.
    func startOver()
    /// A button on one of the agent's cards was tapped (Siri's Send).
    func perform(action: String, button: String)
    /// A tapback on the agent's newest message (Messages threads only).
    func react(_ tapback: MessagesTapback)
    /// Moves the conversation to another of the agent's models (Hermes only).
    func setModel(_ modelId: String)
}

/// Files go to an agent on this Mac by path; Messages carries them as files.
extension NotchAgentChatTransport {
    func send(_ text: String, attachments: [URL]) {
        send(NotchAgentReplySupport.prompt(text, attachments: attachments))
    }

    /// The agent keeps its conversation on its side; the page only empties.
    func startOver() {}

    /// Only Siri's cards have buttons.
    func perform(action: String, button: String) {}

    /// Only a Messages thread takes tapbacks.
    func react(_ tapback: MessagesTapback) {}

    /// Only Hermes offers a choice of model.
    func setModel(_ modelId: String) {}
}

/// `hermes acp` never reaches an approval card: the island refuses its
/// permission requests on arrival, so there is nothing to answer.
extension NotchHermesChatClient: NotchAgentChatTransport {
    func answer(_ approval: String, choice: NotchAgentApproval.Choice) {}
}

/// The island's conversation with the VERTUS hub. The hub keeps the agent's
/// session, memory and model on its side, so a turn here is one queued prompt
/// and the stream of its run; nothing is started or kept alive by the island.
///
/// Like the Hermes client, nothing here touches the island's state: events
/// arrive on the main thread and the service decides what they mean.
final class NotchVertusHubClient: NSObject, NotchAgentChatTransport, URLSessionDataDelegate {
    /// A run may think and use tools for minutes between events; the stream
    /// gives up only when the hub has said nothing for this long.
    private static let streamIdleTimeout: TimeInterval = 900
    private static let requestTimeout: TimeInterval = 15
    /// How long a dropped watch waits before listening again.
    private static let watchRetryDelay: TimeInterval = 5

    typealias Event = NotchHermesChatClient.Event

    private let home: URL
    /// The hub agent this conversation is with: VERTUS's own (`primary`) by
    /// default, or the Vertus page's `claude`.
    private let agentID: String
    /// Whether this conversation goes to Vertus's own server when push.sh
    /// has recorded one (the Vertus page), or only ever to this Mac's hub.
    private let allowCloud: Bool
    /// What the page calls the agent, when the hub gives it a title.
    private let agentName: String?
    private let onEvent: (Event) -> Void
    private let queue = DispatchQueue(label: "com.vorssaint.notch.vertus-hub")
    private lazy var session: URLSession = {
        let operations = OperationQueue()
        operations.maxConcurrentOperationCount = 1
        operations.underlyingQueue = queue
        let configuration = URLSessionConfiguration.ephemeral
        configuration.timeoutIntervalForRequest = Self.streamIdleTimeout
        return URLSession(configuration: configuration, delegate: self, delegateQueue: operations)
    }()

    // Only touched on `queue`.
    /// The hub chosen at start, with its token: every request of this
    /// conversation goes there. Its approver credential, read at start too,
    /// is what answers an approval; without it the island can show one but
    /// not answer it.
    private var hub: VertusHubSupport.Endpoint?
    private var approverToken: String?
    private var run: String?
    private var stream: URLSessionDataTask?
    private var reader = VertusHubSupport.LineReader()
    /// The agent-wide stream, held for the whole conversation, from which
    /// approvals and routine replies are taken: a turn the island did not
    /// start can still stop and ask, or have something to tell, and nobody
    /// would see either otherwise.
    private var watch: URLSessionDataTask?
    private var watchReader = VertusHubSupport.LineReader()
    /// The last event the watch saw, to resume after it on reconnect. Owned
    /// by the service, so a client started by a retry resumes after the
    /// last event the one before it heard.
    private let watchCursor: VertusWatchCursor
    /// The ledger's waiting approvals are read once per client, before its
    /// first watch: a cursor carried over from an earlier client says where
    /// the stream stopped, not which approvals still wait.
    private var readLedger = false
    /// Routine runs heard on the watch, collected until each one ends.
    private var routineReplies = VertusRoutineReplies()
    /// Routine names by id, asked for when a routine nobody has named yet
    /// fires.
    private var routineNames: [String: String] = [:]
    private var askingRoutineNames = false
    /// Routines that came up unnamed while the names were being asked for;
    /// asked again when that answer is in and still lacks them.
    private var unnamedRoutines: Set<String> = []
    private var askAgainForNames = false
    /// Messages whose routine is being named right now, sent once the
    /// answer is in: the name decides whether a housekeeping routine may
    /// interrupt at all.
    private var awaitingNames: [VertusRoutineReplies.Message] = []
    /// Stop pressed while the prompt was still being queued: sent as soon as
    /// the hub names the run.
    private var cancelPending = false
    private var turnEnded = false
    private var ended = false

    init(home: URL, agentID: String = VertusHubSupport.agentID, agentName: String? = nil, allowCloud: Bool = false,
         watchCursor: VertusWatchCursor = VertusWatchCursor(), onEvent: @escaping (Event) -> Void) {
        self.home = home
        self.agentID = agentID
        self.allowCloud = allowCloud
        self.agentName = agentName
        self.watchCursor = watchCursor
        self.onEvent = onEvent
    }

    /// Chooses the hub, reads its token and asks which model its agent
    /// answers with. A hub that does not answer fails the page, as a server
    /// that will not start does.
    func start() {
        queue.async {
            guard !self.ended else { return }
            guard let hub = VertusHubSupport.endpoint(home: self.home, allowCloud: self.allowCloud) else {
                self.finish(.failed("The VERTUS hub is not installed."))
                return
            }
            self.hub = hub
            self.approverToken = hub.approverToken
            self.watchCursor.follow(hub: hub.baseURL)
            var request = VertusHubSupport.request("api/agents", token: hub.token, base: hub.baseURL)
            request.timeoutInterval = Self.requestTimeout
            self.session.dataTask(with: request) { [weak self] data, response, error in
                guard let self else { return }
                self.queue.async {
                    guard !self.ended else { return }
                    let status = (response as? HTTPURLResponse)?.statusCode ?? 0
                    guard error == nil, (200..<300).contains(status) else {
                        self.finish(self.failure(error, status: status))
                        return
                    }
                    self.emit(.ready(agent: self.agentName ?? VertusHubSupport.agentName,
                                     model: VertusHubSupport.modelName(from: data, agent: self.agentID)))
                    self.emit(.session)
                    self.listen()
                }
            }.resume()
        }
    }

    func send(_ text: String) {
        queue.async {
            guard !self.ended, let hub = self.hub else { return }
            var request = VertusHubSupport.prompt(text, token: hub.token, agent: self.agentID, base: hub.baseURL)
            request.timeoutInterval = Self.requestTimeout
            self.turnEnded = false
            self.cancelPending = false
            self.session.dataTask(with: request) { [weak self] data, response, error in
                guard let self else { return }
                self.queue.async {
                    guard !self.ended else { return }
                    let status = (response as? HTTPURLResponse)?.statusCode ?? 0
                    if let error {
                        self.failTurn(error, status: status)
                        return
                    }
                    switch VertusHubSupport.runID(from: data, status: status) {
                    case .success(let run): self.follow(run, hub: hub)
                    case .failure(let failure): self.endTurn(.turnFailed(failure.reason))
                    }
                }
            }.resume()
        }
    }

    /// Asks the hub to stop the run; it answers with a `cancelled` event,
    /// which ends the turn the usual way.
    func cancel() {
        queue.async {
            guard !self.ended, !self.turnEnded, let hub = self.hub else { return }
            guard let run = self.run else {
                self.cancelPending = true
                return
            }
            self.session.dataTask(with: VertusHubSupport.cancel(run: run, token: hub.token, base: hub.baseURL)).resume()
        }
    }

    /// The hub routes the answer to the waiting engine; the stream then
    /// reports it settled, which is what clears the card. An approval the hub
    /// says is already settled is cleared with how it ended; an answer that
    /// did not get through leaves the card answerable.
    func answer(_ approval: String, choice: NotchAgentApproval.Choice) {
        queue.async {
            guard !self.ended, let hub = self.hub else { return }
            // An older hub without an approver credential: answering is not
            // possible, so the card stays answerable for another surface.
            guard let approverToken = self.approverToken
                    ?? VertusHubSupport.approverToken(at: hub.approverTokenURL) else {
                self.emit(.approvalAnswerFailed(approval))
                return
            }
            self.approverToken = approverToken
            var request = VertusHubSupport.answer(approval, choice: choice, token: hub.token,
                                                  approverToken: approverToken, base: hub.baseURL)
            request.timeoutInterval = Self.requestTimeout
            self.session.dataTask(with: request) { [weak self] data, response, error in
                guard let self else { return }
                self.queue.async {
                    guard !self.ended else { return }
                    let status = error == nil ? (response as? HTTPURLResponse)?.statusCode ?? 0 : 0
                    switch VertusHubSupport.answerResult(status: status, data: data) {
                    case .accepted: break
                    case .settled(let outcome): self.emit(.approvalSettled(approval, outcome))
                    case .retry: self.emit(.approvalAnswerFailed(approval))
                    }
                }
            }.resume()
        }
    }

    /// Stops listening. A run in flight keeps going on the hub, which owns it.
    func end() {
        queue.async {
            guard !self.ended else { return }
            self.ended = true
            self.stream?.cancel()
            self.stream = nil
            self.watch?.cancel()
            self.watch = nil
            self.session.invalidateAndCancel()
        }
    }

    // MARK: Streaming

    private func follow(_ run: String, hub: VertusHubSupport.Endpoint) {
        self.run = run
        routineReplies.ignore(run: run)
        emit(.runStarted(run))
        reader = VertusHubSupport.LineReader()
        let task = session.dataTask(with: VertusHubSupport.events(run: run, token: hub.token, base: hub.baseURL))
        stream = task
        task.resume()
        if cancelPending {
            cancelPending = false
            session.dataTask(with: VertusHubSupport.cancel(run: run, token: hub.token, base: hub.baseURL)).resume()
        }
    }

    /// Holds the agent-wide watch. The first time, it starts from the ledger's
    /// waiting approvals, which a live stream cannot replay; after a drop, or
    /// in a client started by a retry, it resumes from the last event seen,
    /// so nothing raised in between is missed.
    private func listen() {
        guard !ended, watch == nil, let hub else { return }
        watchReader = VertusHubSupport.LineReader()
        if readLedger, let since = watchCursor.value {
            openWatch(VertusHubSupport.watch(token: hub.token, since: since, base: hub.baseURL))
            return
        }
        var pending = VertusHubSupport.pendingApprovals(token: hub.token, base: hub.baseURL)
        pending.timeoutInterval = Self.requestTimeout
        session.dataTask(with: pending) { [weak self] data, response, _ in
            guard let self else { return }
            self.queue.async {
                guard !self.ended, self.watch == nil else { return }
                self.readLedger = true
                if let status = (response as? HTTPURLResponse)?.statusCode, (200..<300).contains(status) {
                    for approval in VertusHubSupport.pendingApprovals(from: data, agent: self.agentID) {
                        self.emit(.approval(approval))
                    }
                }
                self.openWatch(VertusHubSupport.watch(token: hub.token, since: self.watchCursor.value, base: hub.baseURL))
            }
        }.resume()
    }

    private func openWatch(_ request: URLRequest) {
        let task = session.dataTask(with: request)
        watch = task
        task.resume()
    }

    func urlSession(_ session: URLSession, dataTask: URLSessionDataTask, didReceive data: Data) {
        if dataTask === watch, !ended {
            for line in watchReader.append(data) {
                if let seq = VertusHubSupport.sequence(line: line) { watchCursor.advance(to: seq) }
                guard let watched = VertusHubSupport.watchEvent(line: line, agent: agentID) else { continue }
                switch watched.event {
                case .approval(let approval): emit(.approval(approval))
                case .approvalSettled(let id, let outcome): emit(.approvalSettled(id, outcome))
                case .routineFired(let routine, _): nameRoutine(routine)
                default: break
                }
                switch routineReplies.receive(watched.event, run: watched.run) {
                case .lookup(let run)?: classify(run)
                case .message(let message)?: deliver(message)
                case nil: break
                }
            }
            return
        }
        guard dataTask === stream, !ended, let run else { return }
        for line in reader.append(data) {
            switch VertusHubSupport.event(line: line, run: run) {
            case .text(let words): emit(.text(words))
            case .tool(let name): emit(.tool(name))
            case .done: endTurn(.finished(.endTurn))
            case .cancelled: endTurn(.finished(.cancelled))
            case .error(let reason): endTurn(.turnFailed(reason))
            case .approval(let approval): emit(.approval(approval))
            case .approvalSettled(let id, let outcome): emit(.approvalSettled(id, outcome))
            case .routineFired, .ignored, nil: break
            }
        }
    }

    /// Asks the hub what a run the watch just heard of is. The hub stores
    /// the run before its first event, so the answer is there to give; one
    /// that does not come counts as not a routine, keeping the island quiet
    /// rather than showing words nobody may have meant for it.
    private func classify(_ run: String) {
        guard !ended, let hub else { return }
        var request = VertusHubSupport.run(run, token: hub.token, base: hub.baseURL)
        request.timeoutInterval = Self.requestTimeout
        session.dataTask(with: request) { [weak self] data, response, error in
            guard let self else { return }
            self.queue.async {
                guard !self.ended else { return }
                let status = (response as? HTTPURLResponse)?.statusCode ?? 0
                let kind = error == nil && (200..<300).contains(status)
                    ? VertusHubSupport.runKind(from: data) ?? .other : .other
                if case .routine(let routine?) = kind { self.nameRoutine(routine) }
                if let message = self.routineReplies.classify(run: run, as: kind) { self.deliver(message) }
            }
        }.resume()
    }

    /// Sends a routine's message on, named when the hub has named it. One
    /// whose routine is being named waits for that answer, which is quick.
    private func deliver(_ message: VertusRoutineReplies.Message) {
        if let routine = message.routine, routineNames[routine] == nil, askingRoutineNames {
            awaitingNames.append(message)
            return
        }
        emit(.proactive(message.text, routine: message.routine.flatMap { routineNames[$0] }))
    }

    /// Asks the hub what its routines are called, once per routine the
    /// island has not heard named. The run takes far longer than this
    /// answer, so the name is almost always in before the message is. A
    /// routine that comes up while an answer is on its way is asked about
    /// again once that answer is in, if it did not name it.
    private func nameRoutine(_ routine: String) {
        guard routineNames[routine] == nil, !ended, let hub else { return }
        unnamedRoutines.insert(routine)
        guard !askingRoutineNames else {
            askAgainForNames = true
            return
        }
        askingRoutineNames = true
        askAgainForNames = false
        var request = VertusHubSupport.routines(token: hub.token, agent: agentID, base: hub.baseURL)
        request.timeoutInterval = Self.requestTimeout
        session.dataTask(with: request) { [weak self] data, response, error in
            guard let self else { return }
            self.queue.async {
                self.askingRoutineNames = false
                guard !self.ended else { return }
                if error == nil, let status = (response as? HTTPURLResponse)?.statusCode, (200..<300).contains(status) {
                    self.routineNames.merge(VertusHubSupport.routineNames(from: data)) { _, new in new }
                }
                self.unnamedRoutines.subtract(self.routineNames.keys)
                if self.askAgainForNames, let next = self.unnamedRoutines.first {
                    self.nameRoutine(next)
                }
                // Whatever the answer, the waiting messages go: a routine
                // still unnamed reads as the plain line.
                let waiting = self.awaitingNames
                self.awaitingNames = []
                for message in waiting {
                    if self.askingRoutineNames, let routine = message.routine, self.routineNames[routine] == nil,
                       self.unnamedRoutines.contains(routine) {
                        self.awaitingNames.append(message)
                    } else {
                        self.emit(.proactive(message.text, routine: message.routine.flatMap { self.routineNames[$0] }))
                    }
                }
            }
        }.resume()
    }

    func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
        if task === watch {
            // A hub restart or an idle timeout ends the watch; listen again.
            watch = nil
            guard !ended else { return }
            queue.asyncAfter(deadline: .now() + Self.watchRetryDelay) { [weak self] in self?.listen() }
            return
        }
        guard task === stream, !ended else { return }
        stream = nil
        // The hub closes a run's stream after its terminal event; closing
        // before one means the run's end was never heard.
        let status = (task.response as? HTTPURLResponse)?.statusCode ?? 0
        if error == nil, (200..<300).contains(status) {
            endTurn(.turnFailed("The reply ended before it finished."))
        } else {
            failTurn(error, status: status)
        }
    }

    /// A turn that could not reach the hub. Vertus's server out of reach
    /// is not this turn's problem but the conversation's: the page says so
    /// in its own words and offers to try again, as when it first connects.
    private func failTurn(_ error: Error?, status: Int) {
        if hub?.isCloud == true, VertusHubSupport.isUnreachable(error) {
            finish(.serverUnreachable)
        } else {
            endTurn(.turnFailed(Self.reason(error, status: status)))
        }
    }

    /// Why the conversation could not start or go on.
    private func failure(_ error: Error?, status: Int) -> Event {
        hub?.isCloud == true && VertusHubSupport.isUnreachable(error)
            ? .serverUnreachable : .failed(Self.reason(error, status: status))
    }

    /// One terminal event per turn: the hub can repeat `done`, and the stream
    /// closing after it is not a failure.
    private func endTurn(_ event: Event) {
        guard !turnEnded else { return }
        turnEnded = true
        run = nil
        stream?.cancel()
        stream = nil
        emit(event)
    }

    /// The conversation cannot go on. The session is released here too: the
    /// service's later end() finds the client already ended, and a session
    /// left alive would keep this client (its delegate) alive with it.
    private func finish(_ event: Event) {
        guard !ended else { return }
        ended = true
        stream?.cancel()
        stream = nil
        watch?.cancel()
        watch = nil
        session.invalidateAndCancel()
        emit(event)
    }

    private static func reason(_ error: Error?, status: Int) -> String {
        if let error = error as? URLError, error.code == .cannotConnectToHost {
            return "The VERTUS hub is not running."
        }
        if let error { return error.localizedDescription }
        return status == 0 ? NotchHermesChatClient.Event.unreachable : "HTTP \(status)"
    }

    private func emit(_ event: Event) {
        DispatchQueue.main.async { [onEvent] in onEvent(event) }
    }
}
