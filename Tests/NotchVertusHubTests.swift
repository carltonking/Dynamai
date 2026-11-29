// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import Carbon.HIToolbox
import CoreGraphics
import Foundation

/// The Vertus page's wire to the hub: which hub it talks to (Vertus's server
/// or this Mac's), the one agent it talks to, the computer's status, the live
/// frames and the person's pointer and keys, all exercised without a hub or
/// a VM.
enum NotchVertusHubTests {
    typealias Support = VertusGuestSupport

    static func run(_ suite: TestSuite) {
        agents(suite)
        hubChoice(suite)
        requests(suite)
        frames(suite)
        pointer(suite)
        keyboard(suite)
        control(suite)
        page(suite)
        integration(suite)
    }

    /// Vertus reached from the rest of the app: its own shortcut, the Command
    /// Bar's question, and the reminder a closed island keeps while an
    /// approval waits.
    private static func integration(_ suite: TestSuite) {
        let role = GlobalShortcutRole.vertusChat
        suite.expect(GlobalShortcut.vertusDefault == GlobalShortcut(keyCode: Int64(kVK_ANSI_A), modifiers: [.control, .option, .command])
                     && role.defaultShortcut == .vertusDefault
                     && Defaults.registeredDefaults[DefaultsKey.notchVertusShortcut] as? String == GlobalShortcut.vertusDefault.storageValue
                     && Defaults.registeredDefaults[DefaultsKey.notchVertusShortcutEnabled] as? Bool == true,
                     "Control-Option-Command-A opens the Vertus page by default")
        // Vertus yields to any of the app's own shortcuts rather than take one
        // (the island's was on Shift-Command-J when Vertus first claimed it).
        func taken(_ shortcut: GlobalShortcut) -> GlobalShortcutRole? {
            GlobalShortcutRole.conflict(for: shortcut, excluding: .vertusChat, isOn: { _ in true },
                                        isAvailable: { _ in true }, radialMenuShortcuts: { [] })
        }
        suite.expect(taken(GlobalShortcutRole.notch.savedShortcut) == .notch,
                     "a combination the island's shortcut holds is reported as taken")
        suite.expect(taken(.vertusDefault) == nil,
                     "Vertus's default is free of every other shortcut the app registers")
        suite.expect(GlobalShortcutRole.allCases.filter { $0 != role }.allSatisfy { $0.defaultShortcut != .vertusDefault },
                     "no other shortcut starts on Vertus's")
        suite.expect(role.feature == .notchVertusHubChat
                     && role.requiredEnableKeys.contains(DefaultsKey.notchVertusShortcutEnabled)
                     && role.requiredEnableKeys.contains(DefaultsKey.notchEnabled),
                     "the shortcut belongs to the Vertus page: off with the page, the island or its own switch")

        for language in AppLanguage.allCases {
            let ask = FeatureStrings.notchVertusHubChat(language).ask
            suite.expect(VertusHubSupport.question(afterName: ask, in: ask + " What is left on my List?") == "What is left on my List?",
                         "the words after \"\(ask)\" are the question, as typed")
            suite.expect(VertusHubSupport.question(afterName: ask, in: ask) == nil
                         && VertusHubSupport.question(afterName: ask, in: ask + "   ") == nil
                         && VertusHubSupport.question(afterName: ask, in: String(ask.dropLast(2))) == nil,
                         "no question yet: the name, or part of it, asks for one")
        }
        suite.expect(VertusHubSupport.question(afterName: "Ask Vertus", in: "ask vertus hi") == "hi",
                     "the name matches however it is capitalized")

        suite.expect(VertusHubSupport.showsApprovalReminder(pending: true, expanded: false, peeking: false, noticeShowing: false),
                     "a waiting approval shows beside the camera of a closed island")
        suite.expect(!VertusHubSupport.showsApprovalReminder(pending: true, expanded: true, peeking: false, noticeShowing: false)
                     && !VertusHubSupport.showsApprovalReminder(pending: true, expanded: false, peeking: true, noticeShowing: false)
                     && !VertusHubSupport.showsApprovalReminder(pending: true, expanded: false, peeking: false, noticeShowing: true)
                     && !VertusHubSupport.showsApprovalReminder(pending: false, expanded: false, peeking: false, noticeShowing: false),
                     "an open island shows the card itself, another notice keeps its place, and nothing waiting shows nothing")
    }

    private static func json(_ object: Any) -> Data {
        (try? JSONSerialization.data(withJSONObject: object)) ?? Data()
    }

    private static func agents(_ suite: TestSuite) {
        suite.run("the hub's agents, and which of them has a VM") {
            let data = json(["agents": [
                ["id": "primary", "name": "Primary", "title": "Vertus", "model": "qwen", "provider": "lmstudio",
                 "computer_use": true, "cua_targets": NSNull()],
                ["id": "claude", "name": "claude", "title": "claude", "model": "claude-opus-5-5",
                 "provider": "anthropic", "computer_use": true, "cua_targets": ["guest"]],
                ["id": "quiet", "name": "quiet", "title": "", "computer_use": false, "cua_targets": ["guest"]],
                ["name": "no id"],
            ]])
            let agents = Support.agents(from: data)
            suite.expect(agents.map(\.id) == ["primary", "claude", "quiet"], "every agent with an id is listed, in order")
            suite.expect(!agents[0].hasGuest && agents[1].hasGuest && !agents[2].hasGuest,
                         "only computer use pointed at a guest means a VM; null targets mean this Mac")
            suite.expect(agents[0].displayName == "Vertus" && agents[2].displayName == "quiet"
                         && agents[1].model == "claude-opus-5-5",
                         "an agent goes by its title, else its name")
            suite.expect(Support.agents(from: Data("nope".utf8)).isEmpty && Support.agents(from: nil).isEmpty,
                         "an answer that is not a list lists nothing")
        }

        suite.run("the hub client talks to the agent it was given") {
            let claude = VertusHubSupport.prompt("hi", token: "t", agent: "claude")
            let body = claude.httpBody.flatMap { try? JSONSerialization.jsonObject(with: $0) } as? [String: Any]
            suite.expect(body?["agent_id"] as? String == "claude", "a prompt names the chosen agent")
            let primary = VertusHubSupport.prompt("hi", token: "t")
            let primaryBody = primary.httpBody.flatMap { try? JSONSerialization.jsonObject(with: $0) } as? [String: Any]
            suite.expect(primaryBody?["agent_id"] as? String == "primary", "without one it is still the hub's own agent")
            let line = #"data: {"type":"done","agent_id":"claude","run_id":"x"}"#
            suite.expect(VertusHubSupport.watchEvent(line: line, agent: "claude") != nil
                         && VertusHubSupport.watchEvent(line: line) == nil,
                         "the watch keeps the chosen agent's events and drops the others'")
            let list = json(["agents": [["id": "primary", "model": "a"], ["id": "claude", "model": "b"]]])
            suite.expect(VertusHubSupport.modelName(from: list, agent: "claude") == "b"
                         && VertusHubSupport.modelName(from: list) == "a",
                         "the model named is the chosen agent's")
            suite.expect(VertusHubSupport.routines(token: "t", agent: "claude").url?.query == "agent_id=claude",
                         "routines are the chosen agent's")
            let ledger = json(["approvals": [["approval_id": "a1", "agent_id": "claude", "action": "x"],
                                             ["approval_id": "a2", "agent_id": "primary", "action": "y"]]])
            suite.expect(VertusHubSupport.pendingApprovals(from: ledger, agent: "claude").map(\.id) == ["a1"],
                         "waiting approvals are the chosen agent's")
        }

        suite.run("the page talks to Vertus only, with no agent to choose") {
            let fleet = json(["agents": [
                ["id": "primary", "title": "VERTUS", "computer_use": true],
                ["id": "vertus-imessage", "title": "iMessage"],
                ["id": "claude", "name": "claude", "title": "Vertus", "computer_use": true, "cua_targets": ["guest"]],
            ]])
            let vertus = Support.agent(from: fleet)
            suite.expect(Support.agentID == "claude" && vertus?.id == "claude" && vertus?.displayName == "Vertus"
                         && vertus?.hasGuest == true,
                         "of the hub's agents, the page knows only claude, titled Vertus")
            suite.expect(Support.agent(from: json(["agents": [["id": "primary"], ["id": "vertus-imessage"]]])) == nil,
                         "a hub without claude offers no other agent in its place")
            let body = VertusHubSupport.prompt("hi", token: "t", agent: Support.agentID).httpBody
                .flatMap { try? JSONSerialization.jsonObject(with: $0) } as? [String: Any]
            suite.expect(body?["agent_id"] as? String == "claude", "the page's prompts go to claude")
            suite.expect(Defaults.registeredDefaults[DefaultsKey.notchVertusHubAgent] == nil
                         && !SettingsBackupSupport.exportKeys().contains(DefaultsKey.notchVertusHubAgent)
                         && Defaults.registeredDefaults[DefaultsKey.notchVertusHubChatEnabled] as? Bool == false,
                         "the retired agent choice is neither registered nor backed up; the page is off by default")
        }
    }

    private static func hubChoice(_ suite: TestSuite) {
        let fileManager = FileManager.default

        func home(_ files: [String: String]) -> URL {
            let root = fileManager.temporaryDirectory
                .appendingPathComponent("vertus-hub-choice-\(UUID().uuidString)", isDirectory: true)
            for (path, contents) in files {
                let url = root.appendingPathComponent(path, isDirectory: false)
                try? fileManager.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
                try? contents.write(to: url, atomically: true, encoding: .utf8)
            }
            return root
        }

        suite.run("Vertus's server is the hub once push.sh has recorded it") {
            let local = [".vertus/token": "local-token\n", ".vertus/approver-token": "local-approver\n"]
            var both = local
            both[".vertus/remote-hubs/cloud.url"] = "http://100.101.102.103:8787\n"
            both[".vertus/remote-hubs/cloud.token"] = "cloud-token\n"
            both[".vertus/remote-hubs/cloud.approver-token"] = "cloud-approver\n"

            let cloudHome = home(both)
            defer { try? fileManager.removeItem(at: cloudHome) }
            let cloud = VertusHubSupport.endpoint(home: cloudHome)
            suite.expect(cloud?.isCloud == true && cloud?.baseURL.absoluteString == "http://100.101.102.103:8787"
                         && cloud?.token == "cloud-token" && cloud?.approverToken == "cloud-approver"
                         && cloud?.approverTokenURL.path.hasSuffix(".vertus/remote-hubs/cloud.approver-token") == true,
                         "with the server's address and token on disk, the page talks to the server with its tokens")
            let onlyLocal = VertusHubSupport.endpoint(home: cloudHome, allowCloud: false)
            suite.expect(onlyLocal?.isCloud == false && onlyLocal?.baseURL == VertusHubSupport.baseURL
                         && onlyLocal?.token == "local-token",
                         "a conversation that never goes to the server still gets this Mac's hub")

            let localHome = home(local)
            defer { try? fileManager.removeItem(at: localHome) }
            let mac = VertusHubSupport.endpoint(home: localHome)
            suite.expect(mac?.isCloud == false && mac?.baseURL.absoluteString == "http://127.0.0.1:8787"
                         && mac?.token == "local-token" && mac?.approverToken == "local-approver",
                         "without the server's files, the page talks to this Mac's hub as before")

            var emptyToken = both
            emptyToken[".vertus/remote-hubs/cloud.token"] = " \n"
            let emptyHome = home(emptyToken)
            defer { try? fileManager.removeItem(at: emptyHome) }
            suite.expect(VertusHubSupport.endpoint(home: emptyHome)?.isCloud == false,
                         "an empty server token is no server: this Mac's hub")

            var noURL = both
            noURL[".vertus/remote-hubs/cloud.url"] = nil
            let noURLHome = home(noURL)
            defer { try? fileManager.removeItem(at: noURLHome) }
            suite.expect(VertusHubSupport.endpoint(home: noURLHome)?.token == "local-token",
                         "a token without an address (the server not on Tailscale yet) is no server either")

            let nothing = home([:])
            defer { try? fileManager.removeItem(at: nothing) }
            suite.expect(VertusHubSupport.endpoint(home: nothing) == nil, "no hub at all is no hub")
            let cloudOnly = home([".vertus/remote-hubs/cloud.url": "http://100.64.0.9:8787",
                                  ".vertus/remote-hubs/cloud.token": "t"])
            defer { try? fileManager.removeItem(at: cloudOnly) }
            let server = VertusHubSupport.endpoint(home: cloudOnly)
            suite.expect(server?.isCloud == true && server?.approverToken == nil,
                         "the server needs no hub on this Mac; without its approver token approvals cannot be answered")

            suite.expect(VertusHubSupport.cloudBaseURL("ftp://100.1.2.3") == nil
                         && VertusHubSupport.cloudBaseURL("not a url") == nil
                         && VertusHubSupport.cloudBaseURL("  https://agent.example.ts.net:8787 ")?.host
                            == "agent.example.ts.net",
                         "only an http(s) address of a host is an address")
        }

        suite.run("a server out of reach is said as such, never answered by this Mac's hub") {
            suite.expect(VertusHubSupport.isUnreachable(URLError(.cannotConnectToHost))
                         && VertusHubSupport.isUnreachable(URLError(.timedOut))
                         && VertusHubSupport.isUnreachable(URLError(.notConnectedToInternet))
                         && !VertusHubSupport.isUnreachable(URLError(.cancelled))
                         && !VertusHubSupport.isUnreachable(nil),
                         "a refused, timed-out or offline request is the server out of reach; a cancel is not")
            suite.expect(AppLanguage.allCases.allSatisfy { language in
                let words = FeatureStrings.notchVertusHubChat(language)
                return words.serverUnreachable.contains("Tailscale") && words.serverUnreachable.contains("Vertus")
                    && !words.displayDown.isEmpty
            }, "every language says the server cannot be reached and points at Tailscale")

            let cursor = VertusWatchCursor()
            let mac = URL(string: "http://127.0.0.1:8787")!
            cursor.follow(hub: mac)
            cursor.advance(to: 40)
            cursor.follow(hub: mac)
            suite.expect(cursor.value == 40, "a retry on the same hub resumes where the watch stopped")
            cursor.follow(hub: URL(string: "http://100.101.102.103:8787")!)
            suite.expect(cursor.value == nil, "another hub's numbering starts over")

            let info = NSDictionary(contentsOfFile: "Resources/Info.plist") as? [String: Any]
            let ats = info?["NSAppTransportSecurity"] as? [String: Any]
            let tailnet = (ats?["NSExceptionDomains"] as? [String: Any])?["100.64.0.0/10"] as? [String: Any]
            suite.expect(tailnet?["NSExceptionAllowsInsecureHTTPLoads"] as? Bool == true
                         && ats?["NSAllowsArbitraryLoads"] == nil && ats?["NSAllowsLocalNetworking"] == nil,
                         "App Transport Security lets plain HTTP through to Tailscale's range only")
        }
    }

    private static func requests(_ suite: TestSuite) {
        suite.run("the guest's requests and answers") {
            let stream = Support.stream("claude", fps: 8, token: "t")
            suite.expect(stream.url?.path == "/api/fleet/guests/claude/stream" && stream.url?.query == "fps=8"
                         && stream.value(forHTTPHeaderField: "Authorization") == "Bearer t",
                         "the stream asks for its rate with the hub's token")
            suite.expect(Support.stream("a b/c", fps: 2, token: "t").url?.absoluteString
                            .hasSuffix("/api/fleet/guests/a%20b%2Fc/stream?fps=2") == true,
                         "an agent id is one path segment, whatever it contains")
            let boot = Support.power("claude", boot: true, token: "t")
            suite.expect(boot.httpMethod == "POST" && boot.url?.path == "/api/fleet/guests/claude/boot"
                         && boot.timeoutInterval >= 300,
                         "boot is a POST allowed to take minutes")
            suite.expect(Support.power("claude", boot: false, token: "t").url?.path == "/api/fleet/guests/claude/stop",
                         "stop has its own route")
            let take = Support.control("claude", holder: .user, token: "t")
            let takeBody = take.httpBody.flatMap { try? JSONSerialization.jsonObject(with: $0) } as? [String: Any]
            suite.expect(take.url?.path == "/api/fleet/guests/claude/control" && takeBody?["holder"] as? String == "user",
                         "taking control names the person as holder")
            let input = Support.input("claude", events: [.click(x: 1, y: 2, button: 1, count: 2)], token: "t")
            let inputBody = input.httpBody.flatMap { try? JSONSerialization.jsonObject(with: $0) } as? [String: Any]
            let events = inputBody?["events"] as? [[String: Any]]
            suite.expect(inputBody?["actor"] as? String == "user" && events?.count == 1
                         && events?.first?["type"] as? String == "click" && events?.first?["count"] as? Int == 2,
                         "input goes as the person's, in the hub's event shapes")

            let fleet = json(["guests": [
                "claude": ["state": "running", "controller": "user", "vnc_port": 5902, "error": NSNull()],
                "primary": ["state": "stopped", "controller": "agent", "error": "boot failed"],
            ], "runtime": [:]])
            suite.expect(Support.status(from: fleet, agent: "claude")
                            == VertusGuestStatus(state: .running, controller: .user, error: nil)
                         && Support.status(from: fleet, agent: "primary")
                            == VertusGuestStatus(state: .stopped, controller: .agent, error: "boot failed")
                         && Support.status(from: fleet, agent: "other") == .absent,
                         "each agent's guest is read from the fleet list, a missing one as never made")
            suite.expect(Support.status(from: json(["state": "running", "controller": "agent"]), agent: "claude")?.isRunning == true
                         && Support.status(from: json(["state": "rebooting"]), agent: "x")?.state == .unknown
                         && Support.status(from: json(["ok": true]), agent: "x") == nil,
                         "a single status (boot, stop, control) reads the same way")
            suite.expect(Support.failure(from: json(["error": "the agent has control — take control before sending input"]),
                                         status: 409) == "the agent has control — take control before sending input"
                         && Support.failure(from: nil, status: 500) == "HTTP 500"
                         && Support.failure(from: nil, status: 200) == nil,
                         "the hub's refusal is shown in its own words")
        }

        suite.run("every request of the page goes to the chosen hub with its tokens") {
            let base = URL(string: "http://100.101.102.103:8787")!
            let id = Support.agentID
            func at(_ request: URLRequest, _ path: String, token: String = "cloud") -> Bool {
                request.url?.scheme == "http" && request.url?.host == "100.101.102.103" && request.url?.port == 8787
                    && request.url?.path == path && request.value(forHTTPHeaderField: "Authorization") == "Bearer \(token)"
            }
            suite.expect(at(VertusHubSupport.prompt("hi", token: "cloud", agent: id, base: base), "/api/prompt")
                         && at(VertusHubSupport.events(run: "r1", token: "cloud", base: base), "/api/events")
                         && at(VertusHubSupport.watch(token: "cloud", since: 3, base: base), "/api/events")
                         && at(VertusHubSupport.cancel(run: "r1", token: "cloud", base: base), "/api/runs/r1/cancel")
                         && at(VertusHubSupport.pendingApprovals(token: "cloud", base: base), "/api/approvals")
                         && at(VertusHubSupport.routines(token: "cloud", agent: id, base: base), "/api/routines")
                         && at(VertusHubSupport.run("r1", token: "cloud", base: base), "/api/runs/r1"),
                         "the conversation's requests go to the server")
            let answer = VertusHubSupport.answer("a1", choice: .once, token: "cloud", approverToken: "cloud-approver",
                                                 base: base)
            suite.expect(at(answer, "/api/approvals/a1")
                         && answer.value(forHTTPHeaderField: "X-Vertus-Approver") == "cloud-approver",
                         "an approval is answered on the server with the server's approver token")
            suite.expect(at(Support.agents(token: "cloud", base: base), "/api/agents")
                         && at(Support.guests(token: "cloud", base: base), "/api/fleet/guests")
                         && at(Support.power(id, boot: true, token: "cloud", base: base), "/api/fleet/guests/claude/boot")
                         && at(Support.control(id, holder: .user, token: "cloud", base: base),
                               "/api/fleet/guests/claude/control")
                         && at(Support.input(id, events: [.key("a", down: true)], token: "cloud", base: base),
                               "/api/fleet/guests/claude/input")
                         && at(Support.stream(id, fps: 2, token: "cloud", base: base), "/api/fleet/guests/claude/stream"),
                         "the agent list and every screen request, the live stream included, go to the server")
            suite.expect(Support.stream(id, fps: 2, token: "cloud", base: base).url?.query == "fps=2",
                         "the stream keeps its rate on the server")
            suite.expect(VertusHubSupport.prompt("hi", token: "t").url?.absoluteString == "http://127.0.0.1:8787/api/prompt"
                         && Support.guests(token: "t").url?.absoluteString == "http://127.0.0.1:8787/api/fleet/guests",
                         "a caller that names no hub still talks to this Mac's")
        }

        suite.run("the server's own desktop has no power buttons") {
            let fleet = json(["guests": [
                "claude": ["agent_id": "claude", "state": "running", "kind": "display", "controller": "agent",
                           "vnc_port": 5901, "error": NSNull()],
            ], "runtime": ["mode": "display", "display": "127.0.0.1:5901"]])
            let display = Support.status(from: fleet, agent: "claude")
            suite.expect(display?.kind == .display && display?.isRunning == true,
                         "a guest of kind display is the server's desktop")
            suite.expect(!Support.showsPowerControls(display), "there is nothing to start or shut down")
            let down = Support.status(from: json(["state": "stopped", "kind": "display",
                                                  "error": "desktop not answering on 127.0.0.1:5901"]), agent: "claude")
            suite.expect(down?.kind == .display && !Support.showsPowerControls(down),
                         "a desktop that stopped answering still offers no power button")
            let vm = Support.status(from: json(["guests": ["claude": ["state": "stopped", "controller": "agent"]]]),
                                    agent: "claude")
            suite.expect(vm?.kind == .vm && Support.showsPowerControls(vm)
                         && Support.status(from: json(["state": "running", "kind": "something-new"]), agent: "x")?.kind == .vm,
                         "a guest that names no kind (or one this build does not know) is a VM, with its buttons")
            suite.expect(!Support.showsPowerControls(nil), "before the hub says what the computer is, no buttons")
        }
    }

    private static func frames(_ suite: TestSuite) {
        func part(_ bytes: [UInt8]) -> Data {
            var data = Data("--vertusframe\r\nContent-Type: image/png\r\nContent-Length: \(bytes.count)\r\n\r\n".utf8)
            data.append(contentsOf: bytes)
            data.append(contentsOf: Array("\r\n".utf8))
            return data
        }

        suite.run("the live screen's frames are cut from the multipart stream") {
            var parser = Support.FrameParser()
            let first: [UInt8] = [0x89, 0x50, 0x4E, 0x47, 1, 2, 3]
            // The boundary's own bytes inside an image must not cut it.
            let second: [UInt8] = Array("x--vertusframe\r\ny".utf8)
            let stream = part(first) + part(second)
            suite.expect(parser.append(stream) == [Data(first), Data(second)], "whole parts come out as their frames")

            var split = Support.FrameParser()
            var out: [Data] = []
            for byte in stream { out += split.append(Data([byte])) }
            suite.expect(out == [Data(first), Data(second)], "a frame split across any chunks comes out whole once")

            var noisy = Support.FrameParser()
            let garbage = Data("HTTP junk before the first part\r\n".utf8)
            let unsized = Data("--vertusframe\r\nContent-Type: image/png\r\n\r\nabc\r\n".utf8)
            suite.expect(noisy.append(garbage + unsized + part(first)) == [Data(first)],
                         "bytes before a part and a part without a length are skipped")
            suite.expect(Support.FrameParser.contentLength("Content-Type: image/png\r\ncontent-length:  42") == 42,
                         "the length header is read whatever its case and spacing")
        }
    }

    private static func pointer(_ suite: TestSuite) {
        suite.run("a point on the picture is a pixel of the VM's screen") {
            let frame = CGSize(width: 1280, height: 800)
            // 400×400 view: the 1.6:1 picture is 400×250, with 75pt bars above and below.
            let view = CGSize(width: 400, height: 400)
            suite.expect(Support.fittedRect(frame: frame, in: view) == CGRect(x: 0, y: 75, width: 400, height: 250),
                         "the picture is fitted whole and centred")
            suite.expect(Support.pixel(at: CGPoint(x: 0, y: 75), view: view, frame: frame) == CGPoint(x: 0, y: 0)
                         && Support.pixel(at: CGPoint(x: 200, y: 200), view: view, frame: frame) == CGPoint(x: 640, y: 400)
                         && Support.pixel(at: CGPoint(x: 399.9, y: 324.9), view: view, frame: frame) == CGPoint(x: 1279, y: 799),
                         "corners and centre map to the VM's corners and centre")
            suite.expect(Support.pixel(at: CGPoint(x: 200, y: 40), view: view, frame: frame) == nil,
                         "a click on the bars is not a click in the VM")
            suite.expect(Support.pixel(at: CGPoint(x: -30, y: 40), view: view, frame: frame, clamped: true) == CGPoint(x: 0, y: 0)
                         && Support.pixel(at: CGPoint(x: 900, y: 900), view: view, frame: frame, clamped: true)
                            == CGPoint(x: 1279, y: 799),
                         "a drag that leaves the picture ends on its nearest edge")
            let wide = CGSize(width: 800, height: 250)
            suite.expect(Support.pixel(at: CGPoint(x: 400, y: 125), view: wide, frame: frame) == CGPoint(x: 640, y: 400)
                         && Support.pixel(at: CGPoint(x: 100, y: 125), view: wide, frame: frame) == nil,
                         "a wide view puts the bars at the sides")
            suite.expect(Support.pixel(at: .zero, view: view, frame: .zero) == nil, "no frame yet, no pixel")

            suite.expect(Support.button(appKitNumber: 0) == 1 && Support.button(appKitNumber: 1) == 3
                         && Support.button(appKitNumber: 2) == 2
                         && Support.buttonMask(1) == 1 && Support.buttonMask(2) == 2 && Support.buttonMask(3) == 4,
                         "AppKit's left, right and middle are X's 1, 3 and 2, in the RFB mask's bits")

            var scroll = Support.ScrollAccumulator()
            suite.expect(scroll.clicks(deltaY: -5, precise: true) == 0 && scroll.clicks(deltaY: -10, precise: true) == 1,
                         "small trackpad deltas add up to a click, content moving up scrolls down")
            var wheel = Support.ScrollAccumulator()
            suite.expect(wheel.clicks(deltaY: 3, precise: false) == -3, "a wheel scrolls a click per line, up as up")
        }

        suite.run("queued input keeps every press and only the newest move") {
            var queue = GuestInputQueue()
            queue.enqueue([.pointer(x: 1, y: 1, buttons: 1), .pointer(x: 2, y: 2, buttons: 1)])
            queue.enqueue([.pointer(x: 3, y: 3, buttons: 1)])
            queue.enqueue([.pointer(x: 3, y: 3, buttons: 1), .pointer(x: 3, y: 3, buttons: 0)])
            queue.enqueue([.key("a", down: true), .key("a", down: false)])
            suite.expect(queue.take() == [.pointer(x: 3, y: 3, buttons: 1), .pointer(x: 3, y: 3, buttons: 0),
                                          .key("a", down: true), .key("a", down: false)],
                         "moves with the same buttons collapse; a release and keys stay in order")
            suite.expect(queue.take() == nil && queue.isEmpty, "a taken batch leaves nothing behind")
        }
    }

    private static func keyboard(_ suite: TestSuite) {
        suite.run("keys are the hub's names, Command is the guest's Control") {
            suite.expect(Support.keyName(keyCode: 36, characters: "\r") == "enter"
                         && Support.keyName(keyCode: 51, characters: "\u{7F}") == "backspace"
                         && Support.keyName(keyCode: 123, characters: "\u{F702}") == "left"
                         && Support.keyName(keyCode: 122, characters: "\u{F704}") == "f1"
                         && Support.keyName(keyCode: 49, characters: " ") == "space",
                         "keys that are not characters go by name")
            suite.expect(Support.keyName(keyCode: 0, characters: "a") == "a"
                         && Support.keyName(keyCode: 24, characters: "+") == "+"
                         && Support.keyName(keyCode: 0, characters: "") == nil
                         && Support.keyName(keyCode: 200, characters: "\u{F727}") == nil,
                         "a character is itself; nothing and AppKit's private keys are nothing")
            suite.expect(Support.modifiers(command: true, control: false, option: true, shift: true) == ["ctrl", "alt", "shift"]
                         && Support.modifiers(command: true, control: true, option: false, shift: false) == ["ctrl"],
                         "Command and Control both press the guest's Control, once")
            suite.expect(Support.keystroke("l", modifiers: ["ctrl", "shift"]) == [
                .key("ctrl", down: true), .key("shift", down: true), .key("l", down: true),
                .key("l", down: false), .key("shift", down: false), .key("ctrl", down: false),
            ], "a keystroke presses its modifiers around the key and lets go in reverse, in one batch")
            suite.expect(GuestInput.key("enter", down: false).json["down"] as? Bool == false
                         && GuestInput.scroll(x: 1, y: 2, clicks: -3).json["clicks"] as? Int == -3
                         && GuestInput.keys(["ctrl", "l"]).json["keys"] as? [String] == ["ctrl", "l"]
                         && GuestInput.type("hi").json["text"] as? String == "hi",
                         "every event takes the hub's shape")
        }
    }

    private static func control(_ suite: TestSuite) {
        suite.run("the screen goes back to the agent once it leaves the person's sight") {
            suite.expect(Support.keepsControl(panelOpen: true, expanded: true, onPage: true),
                         "the panel open on the page keeps control")
            suite.expect(!Support.keepsControl(panelOpen: false, expanded: true, onPage: true)
                         && !Support.keepsControl(panelOpen: true, expanded: false, onPage: true)
                         && !Support.keepsControl(panelOpen: true, expanded: true, onPage: false),
                         "closing the panel, the island or the page hands it back")
            suite.expect(Support.streams(panelOpen: true, expanded: true, onPage: true, running: true)
                         && !Support.streams(panelOpen: true, expanded: false, onPage: true, running: true)
                         && !Support.streams(panelOpen: true, expanded: true, onPage: true, running: false),
                         "the screen streams only while it is seen and the VM runs")
            suite.expect(Support.fps(controlling: false) == 2 && Support.fps(controlling: true) == 8,
                         "watching is a glance; driving follows the pointer")
        }
    }

    private static func page(_ suite: TestSuite) {
        suite.run("Vertus is an island page of its own, beside Hermes") {
            suite.expect(AppFeature.notchVertusHubChat.group == .dynamicIsland
                         && !AppFeature.notchVertusHubChat.installedByDefault
                         && AppFeature.notchVertusHubChat.permissions.isEmpty,
                         "Vertus is an uninstalled island extension that needs no permission")
            suite.expect(NotchModule.vertusHubChat.isAgentChat
                         && NotchModule.vertusHubChat.symbol == AppFeature.notchVertusHubChat.symbolName
                         && NotchAgentReplySupport.noticeName("vertus-hub") == "VERTUS"
                         && NotchAgentReplySupport.noticeName("vertus") == "HERMES",
                         "Vertus has an agent page of its own, and Hermes keeps its own name")
            suite.expect(AppLanguage.allCases.allSatisfy { language in
                let words = FeatureStrings.notchVertusHubChat(language)
                return words.title == "Vertus" && words.unreachableFormat.contains("%1$@")
                    && words.noGuestFormat.contains("%1$@") && words.noGuest("claude").contains("claude")
                    && ![words.takeControl, words.handBack, words.boot, words.shutDown, words.youHaveControl,
                         words.agentHasControl, words.showScreen, words.hideScreen].contains("")
            }, "every language names Vertus and words the screen's controls")
        }
    }
}
