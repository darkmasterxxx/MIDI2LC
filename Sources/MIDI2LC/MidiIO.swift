// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (c) 2026 MIDI2LC contributors
// Written by Claude (Anthropic). See LICENSE.

import Foundation
import CoreMIDI

/// Finds the AKAI MIDI Mix, delivers 3-byte channel messages, sends LED notes back.
final class MidiIO {
    var onMessage: ((UInt8, UInt8, UInt8) -> Void)?   // status, data1, data2
    var onStatus: ((String) -> Void)?
    private var client = MIDIClientRef()
    private var inPort = MIDIPortRef()
    private var outPort = MIDIPortRef()
    private var dest: MIDIEndpointRef = 0

    func start() {
        MIDIClientCreateWithBlock("MIDI2LC" as CFString, &client) { [weak self] _ in
            DispatchQueue.main.async { self?.scan() }   // hot-plug
        }
        MIDIInputPortCreateWithBlock(client, "in" as CFString, &inPort) { [weak self] list, _ in
            for packet in list.unsafeSequence() {
                let len = Int(packet.pointee.length)
                let bytes = withUnsafeBytes(of: packet.pointee.data) { Array($0.prefix(len)) }
                var i = 0
                while i + 2 < bytes.count {
                    let s = bytes[i]
                    if s >= 0x80 && s < 0xF0 {
                        let (a, b, c) = (s, bytes[i + 1], bytes[i + 2])
                        DispatchQueue.main.async { self?.onMessage?(a, b, c) }
                        i += 3
                    } else { i += 1 }
                }
            }
        }
        MIDIOutputPortCreate(client, "out" as CFString, &outPort)
        scan()
    }

    func scan() {
        var found = false
        for i in 0..<MIDIGetNumberOfSources() {
            let src = MIDIGetSource(i)
            if name(src).lowercased().contains("midi mix") {
                MIDIPortConnectSource(inPort, src, nil); found = true
            }
        }
        dest = 0
        for i in 0..<MIDIGetNumberOfDestinations() {
            let d = MIDIGetDestination(i)
            if name(d).lowercased().contains("midi mix") { dest = d }
        }
        onStatus?(found ? "MIDI Mix connected" : "MIDI Mix not found")
    }

    private func name(_ e: MIDIEndpointRef) -> String {
        var s: Unmanaged<CFString>?
        MIDIObjectGetStringProperty(e, kMIDIPropertyDisplayName, &s)
        return (s?.takeRetainedValue() as String?) ?? ""
    }

    /// LED control: note-on velocity 127 = on, 0 = off.
    func led(note: UInt8, on: Bool) {
        guard dest != 0 else { return }
        var buf = [UInt8](repeating: 0, count: 256)
        buf.withUnsafeMutableBytes { raw in
            let pl = raw.baseAddress!.assumingMemoryBound(to: MIDIPacketList.self)
            let p = MIDIPacketListInit(pl)
            let msg: [UInt8] = [0x90, note, on ? 127 : 0]
            _ = MIDIPacketListAdd(pl, 256, p, 0, 3, msg)
            MIDISend(outPort, dest, pl)
        }
    }
}
