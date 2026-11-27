// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (c) 2026 MIDI2LC contributors
// Written by Claude (Anthropic). See LICENSE.

import Foundation
import AppKit

final class MidiMonitor: ObservableObject {
    @Published var text = "—"
    var lastUpdate = Date.distantPast
}

struct Ctl { var min: Double; var max: Double; var value: Double }
struct CtlInfo: Identifiable, Hashable { let id: String; let label: String; let section: String }

final class Engine: ObservableObject {
    @Published var midiStatus = "Searching…"
    @Published var lcStatus = "Disconnected"
    @Published var lcRunning = false
    let midiMonitor = MidiMonitor()
    @Published var log: [String] = []
    @Published var controlList: [CtlInfo] = []
    @Published var learning: UUID? = nil
    @Published var analogRows: [AnalogRow] = [] { didSet { changed() } }
    @Published var buttonRows: [ButtonRow] = [] { didSet { changed() } }

    private let midi = MidiIO()
    private let lc = LCClient()
    private var analogByCC: [Int: AnalogRow] = [:]
    private var buttonByNote: [Int: ButtonRow] = [:]
    private var controls: [String: Ctl] = [:]
    private var meta: [String: CtlInfo] = [:]
    private var engaged = Set<Int>()
    private var lastCC: [Int: Int] = [:]
    private var ledOn = Set<Int>()
    private var controlsIds = Set<Int>()
    private var lastMove = Date.distantPast
    private var interacting = false
    private var endTimer: DispatchWorkItem?
    private var poll: Timer?
    private var pending: [String: Double] = [:]
    private var flushScheduled = false

    init() {
        let m = MappingStore.load()
        analogRows = m.analog
        buttonRows = m.buttons
        rebuild()
        midi.onStatus = { [weak self] in self?.midiStatus = $0 }
        midi.onMessage = { [weak self] s, a, b in self?.handle(s, a, b) }
        lc.onStatus = { [weak self] st in
            self?.lcStatus = st
            if st == "Connected" { self?.pollControls(force: true) }
        }
        lc.onLine = { [weak self] in self?.handleLine($0) }
        exportControlPort()
        midi.start()
        lc.connect()
        poll = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] _ in
            guard let self = self else { return }
            let r = self.lcApp() != nil
            if self.lcRunning != r { self.lcRunning = r }
            self.pollControls(force: false)
        }
    }

    // MARK: mapping
    private func changed() {
        rebuild()
        engaged.removeAll()
        MappingStore.save(MappingFile(analog: analogRows, buttons: buttonRows))
    }
    private func rebuild() {
        analogByCC = Dictionary(analogRows.map { ($0.cc, $0) }, uniquingKeysWith: { a, _ in a })
        buttonByNote = Dictionary(buttonRows.map { ($0.note, $0) }, uniquingKeysWith: { a, _ in a })
    }
    func resetDefaults() {
        let d = MappingStore.defaults()
        analogRows = d.analog
        buttonRows = d.buttons
    }

    // MARK: app actions
    func openFolder() { NSWorkspace.shared.open(MappingStore.dir) }
    func reconnect() { midi.scan(); lc.connect() }
    // MARK: LightCraft launch / control port
    private func lcApp() -> NSRunningApplication? {
        NSWorkspace.shared.runningApplications.first { $0.localizedName == "LightCraft" }
    }
    /// Apps launched from the Dock/Spotlight after this inherit the control-port setting.
    private func exportControlPort() {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/bin/launchctl")
        p.arguments = ["setenv", "LIGHTCRAFT_CONTROL_PORT", "7980"]
        try? p.run()
    }
    func launchLightCraft() {
        let url = URL(fileURLWithPath: "/Applications/LightCraft.app")
        guard FileManager.default.fileExists(atPath: url.path) else {
            note("LightCraft not found in /Applications"); return
        }
        exportControlPort()
        let cfg = NSWorkspace.OpenConfiguration()
        cfg.environment = ["LIGHTCRAFT_CONTROL_PORT": "7980"]
        cfg.arguments = ["--control", "7980"]
        NSWorkspace.shared.openApplication(at: url, configuration: cfg) { [weak self] _, err in
            DispatchQueue.main.async {
                self?.note(err.map { "Could not start LightCraft: \($0.localizedDescription)" }
                           ?? "Starting LightCraft with control port…")
            }
        }
    }
    /// For LightCraft that was started normally (no control port): quit it, relaunch with the port.
    func restartLightCraft() {
        exportControlPort()
        if let app = lcApp() {
            note("Restarting LightCraft…")
            app.terminate()
            relaunchWhenClosed(0)
        } else { launchLightCraft() }
    }
    private func relaunchWhenClosed(_ n: Int) {
        if lcApp() == nil || n > 30 { launchLightCraft(); return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in self?.relaunchWhenClosed(n + 1) }
    }

    /// Coalesce fader moves: at most one develop.set per ~16 ms, latest value wins.
    private func queueSet(_ id: String, _ v: Double) {
        pending[id] = v
        guard !flushScheduled else { return }
        flushScheduled = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.016) { [weak self] in
            guard let self = self else { return }
            self.flushScheduled = false
            let vals = self.pending; self.pending = [:]
            if !vals.isEmpty { self.lc.setSliders(vals) }
        }
    }

    private func note(_ s: String) {
        log.append(s); if log.count > 100 { log.removeFirst(log.count - 100) }
    }

    private func pollControls(force: Bool) {
        guard lcStatus == "Connected" else { return }
        if !force && Date().timeIntervalSince(lastMove) < 1.0 { return }
        controlsIds.insert(lc.requestControls())
    }

    // MARK: MIDI input
    private func handle(_ status: UInt8, _ d1: UInt8, _ d2: UInt8) {
        let kind = status & 0xF0
        let now = Date()
        if now.timeIntervalSince(midiMonitor.lastUpdate) > 0.15 {   // throttle UI updates
            if kind == 0xB0 { midiMonitor.text = "CC \(d1) = \(d2)"; midiMonitor.lastUpdate = now }
            else if kind == 0x90 && d2 > 0 { midiMonitor.text = "Note \(d1)"; midiMonitor.lastUpdate = now }
        }

        if let l = learning {   // "Learn": the next matching control moves into the row
            if kind == 0xB0, let i = analogRows.firstIndex(where: { $0.id == l }) {
                analogRows[i].cc = Int(d1); learning = nil
            } else if kind == 0x90, d2 > 0, let i = buttonRows.firstIndex(where: { $0.id == l }) {
                buttonRows[i].note = Int(d1); learning = nil
            }
            return
        }
        switch kind {
        case 0xB0: handleCC(Int(d1), Int(d2))
        case 0x90 where d2 > 0:
            guard let b = buttonByNote[Int(d1)] else { note("note \(d1) unmapped"); return }
            let params = (try? JSONSerialization.jsonObject(with: Data(b.paramsJSON.utf8))) as? [String: Any] ?? [:]
            lc.run(b.command, params)
            let n = Int(d1)
            if b.led {
                if ledOn.contains(n) { ledOn.remove(n) } else { ledOn.insert(n) }
                midi.led(note: d1, on: ledOn.contains(n))
            }
            note("\(MidiMixNames.buttonName(note: n)) → \(b.command)")
        default: break
        }
    }

    private func handleCC(_ cc: Int, _ val: Int) {
        guard let m = analogByCC[cc] else { return }
        let norm = Double(val) / 127.0
        var lo = m.min, hi = m.max
        if let c = controls[m.control] {
            lo = lo ?? c.min; hi = hi ?? c.max
            if !engaged.contains(cc) {   // pickup: wait until the control reaches the on-screen value
                let cur = min(1, max(0, (c.value - lo!) / (hi! - lo!)))
                let prev = lastCC[cc]; lastCC[cc] = val
                let crossed = prev.map { (Double($0) / 127 - cur) * (norm - cur) <= 0 } ?? false
                if abs(norm - cur) > 0.03 && !crossed { return }
                engaged.insert(cc)
            }
        }
        guard let lo = lo, let hi = hi, hi > lo else { note("no range for \(m.control)"); return }
        let v = lo + norm * (hi - lo)
        controls[m.control]?.value = v
        lastMove = Date()
        if !interacting { interacting = true; lc.run("develop.beginInteraction", ["label": "MIDI"]) }
        queueSet(m.control, v)
        endTimer?.cancel()
        let w = DispatchWorkItem { [weak self] in
            self?.interacting = false
            self?.lc.run("develop.endInteraction", [:])
        }
        endTimer = w
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4, execute: w)
    }

    // MARK: LightCraft replies
    private func handleLine(_ line: String) {
        guard let d = line.data(using: .utf8),
              let o = try? JSONSerialization.jsonObject(with: d) as? [String: Any] else { return }
        let ok = (o["ok"] as? Bool) ?? true
        if let id = o["id"] as? Int, controlsIds.remove(id) != nil {
            if !ok { note("controls: " + String(describing: o["error"] ?? "?")); return }
            if Date().timeIntervalSince(lastMove) < 1.0 { return }
            let first = controls.isEmpty
            collect(o["result"] ?? [])
            if first {
                note("loaded \(controls.count) slider definitions")
                controlList = meta.values.sorted { ($0.section, $0.id) < ($1.section, $1.id) }
            }
        } else if !ok {
            note("LightCraft: " + String(describing: o["error"] ?? line.prefix(120)))
        }
    }

    private func collect(_ any: Any) {
        if let a = any as? [Any] { a.forEach(collect) }
        else if let o = any as? [String: Any] {
            if let id = o["id"] as? String, let lo = (o["min"] as? NSNumber)?.doubleValue,
               let hi = (o["max"] as? NSNumber)?.doubleValue, hi > lo {
                let v = (o["value"] as? NSNumber)?.doubleValue ?? (o["default"] as? NSNumber)?.doubleValue ?? lo
                if let old = controls[id], abs(old.value - v) > 0.02 * (hi - lo) { engaged.removeAll() }
                controls[id] = Ctl(min: lo, max: hi, value: v)
                meta[id] = CtlInfo(id: id, label: (o["label"] as? String) ?? id,
                                   section: (o["section"] as? String) ?? "other")
            }
            o.values.forEach(collect)
        }
    }
}
