// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (c) 2026 MIDI2LC contributors
// Written by Claude (Anthropic). See LICENSE.

import SwiftUI
import Combine

struct MainView: View {
    @ObservedObject var engine: Engine
    private var appVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "MIDI2LCVersionLabel") as? String ?? "dev"
    }
    var body: some View {
        VStack(spacing: 0) {
            StatusBar(engine: engine)
            Divider()
            TabView {
                AnalogTab(engine: engine).tabItem { Text("Faders & Knobs") }
                ButtonsTab(engine: engine).tabItem { Text("Buttons") }
                LogTab(engine: engine).tabItem { Text("Log") }
            }
            .padding(8)
            Divider()
            Text("MIDI2LC \(appVersion) · open source (GPL-3.0-or-later) · written by Claude · not affiliated with LightCraft, MIDI2LR or AKAI")
                .font(.caption2).foregroundStyle(.secondary).padding(6)
        }
        .frame(minWidth: 1000, minHeight: 540)
    }
}

struct StatusBar: View {
    @ObservedObject var engine: Engine
    var body: some View {
        HStack(spacing: 14) {
            dot(engine.midiStatus.contains("connected"))
            Text(engine.midiStatus)
            dot(engine.lcStatus == "Connected")
            Text("LightCraft: \(engine.lcStatus)")
            if engine.lcStatus != "Connected" {
                if engine.lcRunning {
                    Text("LightCraft is open without the control port").foregroundStyle(.orange)
                    Button("Restart LightCraft") { engine.restartLightCraft() }
                } else {
                    Button("Start LightCraft") { engine.launchLightCraft() }
                }
            }
            Spacer()
            LastMidiView(model: engine.midiMonitor)
            Button("Reconnect") { engine.reconnect() }
        }
        .padding(10)
    }
    private func dot(_ on: Bool) -> some View {
        Circle().fill(on ? Color.green : Color.orange).frame(width: 10, height: 10)
    }
}

final class NumberFieldModel: ObservableObject {
    @Published var text: String
    init(_ v: Double?) { text = v.map { String($0) } ?? "" }
}

struct OptNumberField: View {
    let title: String
    @Binding var value: Double?
    @StateObject private var model: NumberFieldModel
    init(title: String, value: Binding<Double?>) {
        self.title = title
        _value = value
        _model = StateObject(wrappedValue: NumberFieldModel(value.wrappedValue))
    }
    var body: some View {
        TextField(title, text: $model.text)
            .frame(width: 64)
            .onReceive(model.$text.dropFirst()) { t in
                value = Double(t.trimmingCharacters(in: .whitespaces))
            }
    }
}

struct LastMidiView: View {
    @ObservedObject var model: MidiMonitor
    var body: some View {
        Text("Last: \(model.text)").font(.system(.body, design: .monospaced))
    }
}

struct ControlPicker: View {
    @ObservedObject var engine: Engine
    @Binding var selection: String
    private var sections: [String] { Array(Set(engine.controlList.map(\.section))).sorted() }
    private func isListed(_ id: String) -> Bool {
        if id.hasPrefix(MaskSliders.prefix) { return MaskSliders.find(String(id.dropFirst(MaskSliders.prefix.count))) != nil }
        return engine.controlList.contains(where: { $0.id == id })
    }
    var body: some View {
        Picker("", selection: $selection) {
            if !isListed(selection) { Text(engine.sliderLabel(selection)).tag(selection) }
            Section("Mask (local adjustment)") {
                ForEach(MaskSliders.all) { s in Text("\(s.label)  (mask)").tag(MaskSliders.prefix + s.key) }
            }
            ForEach(sections, id: \.self) { sec in
                Section(sec) {
                    ForEach(engine.controlList.filter { $0.section == sec }) { c in
                        Text("\(c.label)  (\(c.id))").tag(c.id)
                    }
                }
            }
        }
        .labelsHidden()
        .frame(minWidth: 260)
    }
}

struct AnalogTab: View {
    @ObservedObject var engine: Engine
    private var sections: [String] { Array(Set(engine.controlList.map(\.section))).sorted() }
    var body: some View {
        VStack(alignment: .leading) {
            Text("Each fader or knob drives one LightCraft slider. Learn = choose the MIDI Mix control: click Learn, then move a fader or knob. Listen = choose the LightCraft slider: click Listen, then move that slider in LightCraft (global or in the mask panel). Mask sliders adjust the mask selected in LightCraft. Min/Max are optional (blank = full range).")
                .font(.caption).foregroundStyle(.secondary)
            List {
                ForEach($engine.analogRows) { $row in
                    HStack {
                        VStack(alignment: .leading) {
                            Text(MidiMixNames.name(cc: row.cc)).bold()
                            Text("CC \(row.cc)").font(.caption).foregroundStyle(.secondary)
                        }
                        .frame(width: 150, alignment: .leading)
                        Button(engine.learning == row.id ? "Move control…" : "Learn") { engine.toggleLearn(row.id) }
                            .frame(width: 100)
                            .help("Learn: move a fader or knob on the MIDI Mix to assign it to this row")
                        Button(engine.listening == row.id ? "Move slider…" : "Listen") { engine.toggleListen(row.id) }
                            .frame(width: 100)
                            .disabled(engine.lcStatus != "Connected")
                            .help("Listen: move a slider in LightCraft (Edit or mask panel) to assign it to this row")
                        ControlPicker(engine: engine, selection: $row.control)
                        OptNumberField(title: "min", value: $row.min)
                        OptNumberField(title: "max", value: $row.max)
                        Button { engine.analogRows.removeAll { $0.id == row.id } } label: {
                            Image(systemName: "trash")
                        }
                    }
                }
            }
            HStack {
                Button("Add fader / knob") {
                    engine.analogRows.append(AnalogRow(cc: 16, control: "light.exposure"))
                }
                Menu("Add slider") {
                    Menu("Mask (local adjustment)") {
                        ForEach(MaskSliders.all) { s in
                            Button(s.label) { engine.addSlider(MaskSliders.prefix + s.key) }
                        }
                    }
                    ForEach(sections, id: \.self) { sec in
                        Menu(sec) {
                            ForEach(engine.controlList.filter { $0.section == sec }) { c in
                                Button(c.label) { engine.addSlider(c.id) }
                            }
                        }
                    }
                }
                .help("Pick a LightCraft slider (global, or a mask-panel slider), then move the fader or knob you want for it")
                Menu("Sort") {
                    Button("Sort by Name") { engine.sortAnalog(.name) }
                    Button("Sort by LightCraft slider") { engine.sortAnalog(.slider) }
                    Button("Sort by CC number") { engine.sortAnalog(.cc) }
                }
                Button("Reset all to defaults") { engine.resetDefaults() }
                Spacer()
                Button("Show mapping file") { engine.openFolder() }
            }
        }
        .padding(8)
    }
}

struct Preset: Identifiable { let name: String; let command: String; let params: String; var id: String { name } }
private let presets: [Preset] = [
    Preset(name: "Rate 0 stars", command: "photo.rate", params: "{\"rating\":0}"),
    Preset(name: "Rate 1 star", command: "photo.rate", params: "{\"rating\":1}"),
    Preset(name: "Rate 2 stars", command: "photo.rate", params: "{\"rating\":2}"),
    Preset(name: "Rate 3 stars", command: "photo.rate", params: "{\"rating\":3}"),
    Preset(name: "Rate 4 stars", command: "photo.rate", params: "{\"rating\":4}"),
    Preset(name: "Rate 5 stars", command: "photo.rate", params: "{\"rating\":5}"),
    Preset(name: "Next photo", command: "library.next", params: "{}"),
    Preset(name: "Previous photo", command: "library.previous", params: "{}"),
    Preset(name: "Undo", command: "edit.undo", params: "{}"),
    Preset(name: "Redo", command: "edit.redo", params: "{}")
]

struct ButtonsTab: View {
    @ObservedObject var engine: Engine
    private func presetName(_ r: ButtonRow) -> String {
        presets.first { $0.command == r.command && $0.params == r.paramsJSON }?.name ?? "Custom"
    }
    var body: some View {
        VStack(alignment: .leading) {
            Text("Each button runs one LightCraft command. Pick a preset, or choose Custom and type a command id and its JSON parameters (see LightCraft's engine.commands).")
                .font(.caption).foregroundStyle(.secondary)
            List {
                ForEach($engine.buttonRows) { $row in
                    HStack {
                        VStack(alignment: .leading) {
                            Text(MidiMixNames.buttonName(note: row.note)).bold()
                            Text("Note \(row.note)").font(.caption).foregroundStyle(.secondary)
                        }
                        .frame(width: 120, alignment: .leading)
                        Button(engine.learning == row.id ? "Press a button…" : "Learn") { engine.toggleLearn(row.id) }
                        Menu(presetName(row)) {
                            ForEach(presets) { p in
                                Button(p.name) { row.command = p.command; row.paramsJSON = p.params }
                            }
                        }
                        .frame(width: 130)
                        TextField("command", text: $row.command).frame(minWidth: 130)
                        TextField("params JSON", text: $row.paramsJSON).frame(minWidth: 130)
                        Toggle("LED", isOn: $row.led)
                        Button { engine.buttonRows.removeAll { $0.id == row.id } } label: {
                            Image(systemName: "trash")
                        }
                    }
                }
            }
            HStack {
                Button("Add button") {
                    engine.buttonRows.append(ButtonRow(note: 1, command: "photo.rate", paramsJSON: "{\"rating\":1}"))
                }
                Menu("Sort") { Button("Sort by Name") { engine.sortButtons() } }
                Button("Reset all to defaults") { engine.resetDefaults() }
                Spacer()
            }
        }
        .padding(8)
    }
}

struct LogTab: View {
    @ObservedObject var engine: Engine
    var body: some View {
        List(Array(engine.log.enumerated().reversed()), id: \.offset) { _, l in
            Text(l).font(.system(.caption, design: .monospaced))
        }
    }
}
