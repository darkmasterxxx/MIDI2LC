// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (c) 2026 MIDI2LC contributors
// Written by Claude (Anthropic). See LICENSE.

import Foundation
import Network

/// JSON-lines client for LightCraft's control channel (127.0.0.1:7980).
final class LCClient {
    var onStatus: ((String) -> Void)?
    var onLine: ((String) -> Void)?
    private var conn: NWConnection?
    private var buffer = Data()
    private var nextId = 1
    let port: UInt16 = 7980

    func connect() {
        conn?.cancel()
        let tcp = NWProtocolTCP.Options()
        tcp.noDelay = true   // send small messages immediately (lower latency)
        let c = NWConnection(host: "127.0.0.1", port: NWEndpoint.Port(rawValue: port)!,
                             using: NWParameters(tls: nil, tcp: tcp))
        conn = c
        c.stateUpdateHandler = { [weak self] st in
            guard let self = self else { return }
            switch st {
            case .ready:
                self.onStatus?("Connected")
                self.receive()
            case .failed, .waiting:
                self.onStatus?("Not connected (start LightCraft with --control \(self.port))")
                c.cancel()
                DispatchQueue.main.asyncAfter(deadline: .now() + 2) { self.connect() }
            default: break
            }
        }
        c.start(queue: .main)
    }

    @discardableResult
    func send(_ obj: [String: Any]) -> Int {
        var o = obj; let id = nextId; nextId += 1; o["id"] = id
        if let d = try? JSONSerialization.data(withJSONObject: o) {
            conn?.send(content: d + Data("\n".utf8), completion: .contentProcessed { _ in })
        }
        return id
    }

    private func receive() {
        conn?.receive(minimumIncompleteLength: 1, maximumLength: 65536) { [weak self] data, _, done, err in
            guard let self = self else { return }
            if let d = data { self.buffer.append(d) }
            while let nl = self.buffer.firstIndex(of: 0x0A) {
                let line = self.buffer.subdata(in: self.buffer.startIndex..<nl)
                self.buffer.removeSubrange(self.buffer.startIndex...nl)
                if let s = String(data: line, encoding: .utf8) { self.onLine?(s) }
            }
            if done || err != nil { return }
            self.receive()
        }
    }

    func setSlider(_ id: String, _ value: Double) {
        send(["method": "engine.execute",
              "params": ["command": "develop.set", "params": ["values": [id: value]]]])
    }
    func setSliders(_ values: [String: Double]) {
        send(["method": "engine.execute",
              "params": ["command": "develop.set", "params": ["values": values]]])
    }
    func setMask(_ values: [String: Double]) {
        send(["method": "engine.execute",
              "params": ["command": "mask.adjust", "params": ["values": values]]])
    }
    @discardableResult
    func requestInspect() -> Int {
        send(["method": "engine.execute", "params": ["command": "photo.inspect", "params": [String: Any]()]])
    }
    func run(_ command: String, _ params: [String: Any]) {
        send(["method": "engine.execute", "params": ["command": command, "params": params]])
    }
    @discardableResult
    func requestControls() -> Int {
        send(["method": "engine.execute", "params": ["command": "develop.controls", "params": [String: Any]()]])
    }
}
