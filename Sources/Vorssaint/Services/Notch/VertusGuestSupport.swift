// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import CoreGraphics
import Foundation

/// One agent of the VERTUS hub's fleet, as `GET /api/agents` lists it.
struct VertusHubAgent: Equatable, Identifiable {
    let id: String
    let name: String
    let title: String
    let model: String?
    let provider: String?
    let computerUse: Bool
    let cuaTargets: [String]

    /// The agent has a Linux desktop of its own to work in: computer use is
    /// on and the hub points it at its guest VM, not at this Mac's screen.
    /// The primary agent has computer use with no targets, which means this
    /// Mac, so it has no screen to show.
    var hasGuest: Bool { computerUse && cuaTargets.contains("guest") }

    /// What the page calls it: the title the person gave it, else its id.
    var displayName: String {
        let named = title.trimmingCharacters(in: .whitespacesAndNewlines)
        if !named.isEmpty { return named }
        let plain = name.trimmingCharacters(in: .whitespacesAndNewlines)
        return plain.isEmpty ? id : plain
    }
}

/// The agent's computer as `GET /api/fleet/guests` reports it: a guest VM
/// the hub runs, or, on Vertus's own server, that server's desktop.
struct VertusGuestStatus: Equatable {
    /// What the computer is. A hub that names no kind runs VMs.
    enum Kind: String {
        /// A VM the hub boots and shuts down.
        case vm
        /// The desktop of the machine the hub runs on (Vertus's server):
        /// always on, so there is nothing to start or stop; the hub refuses
        /// stop and reset with 409.
        case display
    }

    enum State: String {
        /// Never created: booting builds it from the base image first.
        case none
        case running, stopped
        /// A state this build does not know; shown as not running.
        case unknown
    }

    enum Controller: String {
        case agent, user
    }

    var state: State
    var controller: Controller
    /// What the hub says went wrong with the guest, if anything.
    var error: String?
    var kind: Kind = .vm

    static let absent = VertusGuestStatus(state: .none, controller: .agent, error: nil)

    var isRunning: Bool { state == .running }
}

/// Everything the island needs to watch and drive an agent's guest VM through
/// the hub, as pure translations of the wire so they can be tested without a
/// hub or a VM. `NotchVertusGuestService` only carries the bytes.
///
/// The hub opens one VNC connection per `POST …/input`, and QEMU releases the
/// modifier keys a client held when it disconnects. A key held in one request
/// is therefore not held in the next, so each keystroke goes as one batch that
/// presses its modifiers, the key, and releases them again. The mouse buttons
/// do survive the reconnect, which is what lets a drag span requests.
enum VertusGuestSupport {
    /// The one agent the page talks to and whose screen it shows: Vertus,
    /// the hub's Claude agent. The hub's other agents (`primary`, the
    /// iMessage ones) have surfaces of their own and never appear here.
    static let agentID = "claude"

    /// Frames per second while only watching, and while the person drives:
    /// watching is a glance at what the agent does, driving needs the screen
    /// to follow the pointer.
    static let watchingFPS = 2
    static let controllingFPS = 8

    static func fps(controlling: Bool) -> Int { controlling ? controllingFPS : watchingFPS }

    /// Pointer moves are sent no more often than this while a button is held.
    static let pointerInterval: TimeInterval = 1.0 / 30

    // MARK: Requests

    /// A request under one agent's guest. The id is escaped as a single
    /// path segment here, after the shared builder, which would otherwise
    /// escape the escapes or read a slash in it as a separator.
    private static func guest(_ agent: String, _ rest: String, token: String, method: String = "GET",
                              body: [String: Any]? = nil, query: [URLQueryItem] = [], base: URL) -> URLRequest {
        var request = VertusHubSupport.request("api/fleet/guests", token: token, method: method, body: body,
                                               query: query, base: base)
        let id = agent.addingPercentEncoding(withAllowedCharacters: .alphanumerics.union(CharacterSet(charactersIn: "-_.")))
            ?? agent
        if let url = request.url, var components = URLComponents(url: url, resolvingAgainstBaseURL: false) {
            components.percentEncodedPath += "/\(id)/\(rest)"
            request.url = components.url ?? url
        }
        return request
    }

    // Each request goes to the hub the page chose (`VertusHubSupport.Endpoint`),
    // this Mac's by default.

    static func agents(token: String, base: URL = VertusHubSupport.baseURL) -> URLRequest {
        VertusHubSupport.request("api/agents", token: token, base: base)
    }

    static func guests(token: String, base: URL = VertusHubSupport.baseURL) -> URLRequest {
        VertusHubSupport.request("api/fleet/guests", token: token, base: base)
    }

    /// Boot or stop. Booting may first build the VM, which takes minutes, so
    /// the request is allowed to wait that long.
    static func power(_ agent: String, boot: Bool, token: String, base: URL = VertusHubSupport.baseURL) -> URLRequest {
        var request = guest(agent, boot ? "boot" : "stop", token: token, method: "POST", body: [:], base: base)
        request.timeoutInterval = boot ? 600 : 120
        return request
    }

    static func control(_ agent: String, holder: VertusGuestStatus.Controller, token: String,
                        base: URL = VertusHubSupport.baseURL) -> URLRequest {
        var request = guest(agent, "control", token: token, method: "POST", body: ["holder": holder.rawValue],
                            base: base)
        request.timeoutInterval = 15
        return request
    }

    static func input(_ agent: String, events: [GuestInput], token: String,
                      base: URL = VertusHubSupport.baseURL) -> URLRequest {
        var request = guest(agent, "input", token: token, method: "POST",
                            body: ["actor": "user", "events": events.map(\.json)], base: base)
        request.timeoutInterval = 10
        return request
    }

    static func stream(_ agent: String, fps: Int, token: String, base: URL = VertusHubSupport.baseURL) -> URLRequest {
        var request = guest(agent, "stream", token: token, query: [URLQueryItem(name: "fps", value: String(fps))],
                            base: base)
        request.setValue("multipart/x-mixed-replace", forHTTPHeaderField: "Accept")
        return request
    }

    // MARK: Responses

    static func agents(from data: Data?) -> [VertusHubAgent] {
        let object = data.flatMap { try? JSONSerialization.jsonObject(with: $0) }
        let rows = (object as? [String: Any])?["agents"] as? [[String: Any]] ?? object as? [[String: Any]] ?? []
        return rows.compactMap { row in
            guard let id = row["id"] as? String, !id.isEmpty else { return nil }
            func text(_ key: String) -> String? { (row[key] as? String).flatMap { $0.isEmpty ? nil : $0 } }
            return VertusHubAgent(id: id, name: text("name") ?? id, title: text("title") ?? "",
                                  model: text("model"), provider: text("provider"),
                                  computerUse: row["computer_use"] as? Bool ?? false,
                                  cuaTargets: row["cua_targets"] as? [String] ?? [])
        }
    }

    /// Vertus itself from the hub's agent list, whatever else the hub runs.
    static func agent(from data: Data?) -> VertusHubAgent? {
        agents(from: data).first { $0.id == agentID }
    }

    /// One agent's guest from the fleet list, or from a single status (what
    /// boot, stop and control answer with). An agent the list leaves out has
    /// no guest yet.
    static func status(from data: Data?, agent: String) -> VertusGuestStatus? {
        guard let object = data.flatMap({ try? JSONSerialization.jsonObject(with: $0) }) as? [String: Any]
        else { return nil }
        if let guests = object["guests"] as? [String: Any] {
            guard let row = guests[agent] as? [String: Any] else { return .absent }
            return status(row)
        }
        if let nested = object["guest"] as? [String: Any] { return status(nested) }
        return object["state"] == nil && object["controller"] == nil ? nil : status(object)
    }

    private static func status(_ row: [String: Any]) -> VertusGuestStatus {
        let state = (row["state"] as? String).map { VertusGuestStatus.State(rawValue: $0) ?? .unknown } ?? .unknown
        let controller = (row["controller"] as? String).flatMap(VertusGuestStatus.Controller.init) ?? .agent
        let error = (row["error"] as? String).flatMap { $0.isEmpty ? nil : $0 }
        let kind = (row["kind"] as? String).flatMap(VertusGuestStatus.Kind.init) ?? .vm
        return VertusGuestStatus(state: state, controller: controller, error: error, kind: kind)
    }

    /// Start and Shut Down are offered only for a VM. The server's own
    /// desktop is always on (the hub answers stop with 409), and before the
    /// hub has said what the computer is there is nothing to power yet.
    static func showsPowerControls(_ status: VertusGuestStatus?) -> Bool {
        guard let status else { return false }
        return status.kind == .vm
    }

    /// The hub's own reason for refusing a request ("the agent has control —
    /// take control before sending input"), or the status when it gave none.
    static func failure(from data: Data?, status: Int) -> String? {
        guard !(200..<300).contains(status) else { return nil }
        let object = data.flatMap { try? JSONSerialization.jsonObject(with: $0) } as? [String: Any]
        if let reason = (object?["error"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines), !reason.isEmpty {
            return reason
        }
        return status == 0 ? "The VERTUS hub did not answer." : "HTTP \(status)"
    }

    // MARK: Frames

    /// Splits the hub's `multipart/x-mixed-replace; boundary=vertusframe`
    /// stream into its PNG frames. Each part carries a `Content-Length`, so a
    /// frame is cut by its length rather than by looking for the boundary
    /// inside image bytes, where it could occur by chance.
    struct FrameParser {
        static let boundary = Data("--vertusframe".utf8)
        private static let headerEnd = Data("\r\n\r\n".utf8)
        /// Anything bigger is not a frame of this stream; the parser starts
        /// over at the next boundary rather than buffering without end.
        static let maxFrameBytes = 32 * 1024 * 1024

        private var buffer = Data()
        /// The length of the part whose headers were read, while its bytes
        /// are still arriving.
        private var pending: Int?

        mutating func append(_ chunk: Data) -> [Data] {
            buffer.append(chunk)
            var frames: [Data] = []
            while true {
                if let length = pending {
                    guard buffer.count >= length else { break }
                    frames.append(Data(buffer.prefix(length)))
                    buffer.removeSubrange(buffer.startIndex..<buffer.startIndex + length)
                    pending = nil
                    continue
                }
                guard let start = buffer.range(of: Self.boundary) else {
                    // Keep only what could still be the start of a boundary.
                    if buffer.count > Self.boundary.count {
                        buffer.removeSubrange(buffer.startIndex..<buffer.endIndex - Self.boundary.count)
                    }
                    break
                }
                guard let end = buffer.range(of: Self.headerEnd, in: start.upperBound..<buffer.endIndex) else {
                    if buffer.distance(from: start.lowerBound, to: buffer.endIndex) > 4096 {
                        // Headers this long are not this stream's: skip past
                        // the boundary and look for the next one.
                        buffer.removeSubrange(buffer.startIndex..<start.upperBound)
                        continue
                    }
                    if start.lowerBound > buffer.startIndex { buffer.removeSubrange(buffer.startIndex..<start.lowerBound) }
                    break
                }
                let headers = String(decoding: buffer[start.upperBound..<end.lowerBound], as: UTF8.self)
                buffer.removeSubrange(buffer.startIndex..<end.upperBound)
                guard let length = Self.contentLength(headers), length > 0, length <= Self.maxFrameBytes else { continue }
                pending = length
            }
            return frames
        }

        static func contentLength(_ headers: String) -> Int? {
            // By scalars: "\r\n" is one Character, which a split on "\r" or
            // "\n" would never find.
            for line in headers.components(separatedBy: .newlines) {
                let parts = line.split(separator: ":", maxSplits: 1)
                guard parts.count == 2,
                      parts[0].trimmingCharacters(in: .whitespaces).lowercased() == "content-length" else { continue }
                return Int(parts[1].trimmingCharacters(in: .whitespaces))
            }
            return nil
        }
    }

    // MARK: Pointer

    /// Where a frame of `frame` pixels sits when fitted, aspect kept, into a
    /// view of `view` points: centred, with bars on two sides.
    static func fittedRect(frame: CGSize, in view: CGSize) -> CGRect {
        guard frame.width > 0, frame.height > 0, view.width > 0, view.height > 0 else { return .zero }
        let scale = min(view.width / frame.width, view.height / frame.height)
        let size = CGSize(width: frame.width * scale, height: frame.height * scale)
        return CGRect(x: (view.width - size.width) / 2, y: (view.height - size.height) / 2,
                      width: size.width, height: size.height)
    }

    /// The VM pixel under a point of the view (top-left origin), or nil over
    /// the bars around the picture. With `clamped`, a point outside the
    /// picture maps to its nearest edge pixel, so a drag that leaves the
    /// picture still ends somewhere on the VM's screen.
    static func pixel(at point: CGPoint, view: CGSize, frame: CGSize, clamped: Bool = false) -> CGPoint? {
        let rect = fittedRect(frame: frame, in: view)
        guard rect.width > 0, rect.height > 0 else { return nil }
        if !clamped, !rect.contains(point) { return nil }
        let x = (point.x - rect.minX) / rect.width * frame.width
        let y = (point.y - rect.minY) / rect.height * frame.height
        return CGPoint(x: min(max(floor(x), 0), frame.width - 1), y: min(max(floor(y), 0), frame.height - 1))
    }

    /// The RFB button mask bit of a mouse button (1 left, 2 middle, 3 right).
    static func buttonMask(_ button: Int) -> Int {
        switch button {
        case 1: return 1
        case 2: return 2
        case 3: return 4
        default: return 0
        }
    }

    /// AppKit numbers the buttons left 0, right 1, middle 2; X numbers them
    /// left 1, middle 2, right 3.
    static func button(appKitNumber: Int) -> Int {
        switch appKitNumber {
        case 0: return 1
        case 1: return 3
        case 2: return 2
        default: return 0
        }
    }

    /// Turns scroll deltas into wheel clicks. A trackpad reports many small
    /// precise deltas, a wheel a line at a time; both become whole clicks, the
    /// remainder kept for the next event. AppKit's deltas are already in the
    /// direction the person chose (natural or not), positive meaning the
    /// content moves down, which on X is a scroll up (a negative click).
    struct ScrollAccumulator {
        /// Points of precise scrolling per wheel click.
        static let pointsPerClick = 14.0
        private var remainder = 0.0

        mutating func clicks(deltaY: Double, precise: Bool) -> Int {
            guard deltaY.isFinite, deltaY != 0 else { return 0 }
            remainder += precise ? deltaY / Self.pointsPerClick : deltaY
            let whole = remainder.rounded(.towardZero)
            remainder -= whole
            return -Int(whole)
        }

        mutating func reset() { remainder = 0 }
    }

    // MARK: Keyboard

    /// Mac virtual key codes of the keys that are not a character, by the
    /// name the hub knows them by.
    static let namedKeys: [UInt16: String] = [
        36: "enter", 76: "enter", 48: "tab", 49: "space", 51: "backspace", 53: "escape",
        117: "delete", 114: "insert", 115: "home", 119: "end", 116: "pageup", 121: "pagedown",
        123: "left", 124: "right", 125: "down", 126: "up",
        122: "f1", 120: "f2", 99: "f3", 118: "f4", 96: "f5", 97: "f6",
        98: "f7", 100: "f8", 101: "f9", 109: "f10", 103: "f11", 111: "f12",
    ]

    /// What a key press is to the hub: its name, or the one character it
    /// types without modifiers. Nil for a key the hub cannot express.
    static func keyName(keyCode: UInt16, characters: String?) -> String? {
        if let named = namedKeys[keyCode] { return named }
        guard let characters, characters.count == 1, let scalar = characters.unicodeScalars.first,
              scalar.value >= 0x20, scalar.value != 0x7F,
              // AppKit's private-use range is its function keys, which the
              // table above already names when the hub has them.
              !(0xF700...0xF8FF).contains(scalar.value) else { return nil }
        return characters
    }

    /// The guest's modifiers for the Mac's. The guest is Linux, where Control
    /// does what Command does here, so both become Control; Option is Alt.
    static func modifiers(command: Bool, control: Bool, option: Bool, shift: Bool) -> [String] {
        var keys: [String] = []
        if command || control { keys.append("ctrl") }
        if option { keys.append("alt") }
        if shift { keys.append("shift") }
        return keys
    }

    /// One keystroke as real key presses and releases in a single batch:
    /// modifiers down, the key down and up, modifiers up in reverse.
    static func keystroke(_ key: String, modifiers: [String]) -> [GuestInput] {
        modifiers.map { .key($0, down: true) }
            + [.key(key, down: true), .key(key, down: false)]
            + modifiers.reversed().map { .key($0, down: false) }
    }

    // MARK: Control

    /// Whether the person still holds the screen. Control goes back to the
    /// agent as soon as the screen stops being in front of them: the panel
    /// closed, the island collapsed, another page chosen.
    static func keepsControl(panelOpen: Bool, expanded: Bool, onPage: Bool) -> Bool {
        panelOpen && expanded && onPage
    }

    /// The frame stream runs only while someone can see it.
    static func streams(panelOpen: Bool, expanded: Bool, onPage: Bool, running: Bool) -> Bool {
        panelOpen && expanded && onPage && running
    }
}

/// One mouse or keyboard event for the guest, in VM framebuffer pixels.
enum GuestInput: Equatable {
    case click(x: Int, y: Int, button: Int, count: Int)
    case pointer(x: Int, y: Int, buttons: Int)
    case scroll(x: Int, y: Int, clicks: Int)
    case key(String, down: Bool)
    case keys([String])
    case type(String)

    var json: [String: Any] {
        switch self {
        case .click(let x, let y, let button, let count):
            return ["type": "click", "x": x, "y": y, "button": button, "count": count]
        case .pointer(let x, let y, let buttons):
            return ["type": "pointer", "x": x, "y": y, "buttons": buttons]
        case .scroll(let x, let y, let clicks):
            return ["type": "scroll", "x": x, "y": y, "clicks": clicks]
        case .key(let key, let down):
            return ["type": "key", "key": key, "down": down]
        case .keys(let keys):
            return ["type": "keys", "keys": keys]
        case .type(let text):
            return ["type": "type", "text": text]
        }
    }

    var isPointerMove: Bool {
        if case .pointer = self { return true }
        return false
    }
}

/// The events waiting to go to the guest, sent one batch at a time so they
/// arrive in order. Pointer moves that pile up behind a slow request collapse
/// into the newest one with the same buttons: only where the pointer is now
/// matters, while a press, a release or a key is never dropped.
struct GuestInputQueue {
    private(set) var pending: [GuestInput] = []

    var isEmpty: Bool { pending.isEmpty }

    mutating func enqueue(_ events: [GuestInput]) {
        for event in events {
            if case .pointer(_, _, let buttons) = event, let last = pending.last,
               case .pointer(_, _, let held) = last, held == buttons {
                pending[pending.count - 1] = event
            } else {
                pending.append(event)
            }
        }
    }

    /// Everything waiting, as the next request's batch.
    mutating func take() -> [GuestInput]? {
        guard !pending.isEmpty else { return nil }
        defer { pending = [] }
        return pending
    }

    mutating func removeAll() { pending = [] }
}
