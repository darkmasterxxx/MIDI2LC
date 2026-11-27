// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (c) 2026 MIDI2LC contributors
// Written by Claude (Anthropic). See LICENSE.

import SwiftUI
import AppKit

@main
struct MIDI2LCApp: App {
    @StateObject private var engine = Engine()
    @Environment(\.openWindow) private var openWindow

    var body: some Scene {
        Window("MIDI2LC", id: "main") { MainView(engine: engine) }
        MenuBarExtra("MIDI2LC", systemImage: "slider.vertical.3") {
            Text("MIDI: \(engine.midiStatus)")
            Text("LightCraft: \(engine.lcStatus)")
            Divider()
            Button("Open MIDI2LC…") {
                openWindow(id: "main")
                NSApplication.shared.activate(ignoringOtherApps: true)
            }
            Button("Quit") { NSApplication.shared.terminate(nil) }
        }
    }
}
