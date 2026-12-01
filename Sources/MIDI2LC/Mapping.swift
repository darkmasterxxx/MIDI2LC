// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (c) 2026 MIDI2LC contributors
// Written by Claude (Anthropic). See LICENSE.

import Foundation

struct AnalogRow: Identifiable, Codable, Equatable {
    var id = UUID()
    var cc: Int
    var control: String
    var min: Double? = nil
    var max: Double? = nil
    enum CodingKeys: String, CodingKey { case cc, control, min, max }
}

struct ButtonRow: Identifiable, Codable, Equatable {
    var id = UUID()
    var note: Int
    var command: String
    var paramsJSON: String = "{}"
    var led: Bool = false
    enum CodingKeys: String, CodingKey { case note, command, paramsJSON, led }
}

struct MappingFile: Codable { var analog: [AnalogRow]; var buttons: [ButtonRow] }

/// LightCraft mask panel (local adjustment) sliders, driven with `mask.adjust {values: {key: value}}`.
/// A row targets one with control id "mask:<key>". Ranges are Lightroom-style defaults; LightCraft clamps values.
struct MaskSlider: Identifiable { let key: String; let label: String; let min: Double; let max: Double; var id: String { key } }
enum MaskSliders {
    static let prefix = "mask:"
    private static func s(_ k: String, _ l: String, _ lo: Double = -100, _ hi: Double = 100) -> MaskSlider {
        MaskSlider(key: k, label: l, min: lo, max: hi)
    }
    static let all: [MaskSlider] = [
        s("amount", "Amount", 0, 100),
        s("temp", "Temp"), s("tint", "Tint"), s("exposure", "Exposure", -5, 5),
        s("contrast", "Contrast"), s("highlights", "Highlights"), s("shadows", "Shadows"),
        s("whites", "Whites"), s("blacks", "Blacks"),
        s("texture", "Texture"), s("clarity", "Clarity"), s("dehaze", "Dehaze"),
        s("hue", "Hue"), s("saturation", "Saturation"),
        s("sharpness", "Sharpness"), s("noise", "Noise"), s("moire", "Moiré"), s("defringe", "Defringe"),
        s("color_hue", "Color tone: Hue", 0, 360), s("color_sat", "Color tone: Saturation", 0, 100),
        s("grain", "Grain", 0, 100),
        s("lens_blur", "Lens Blur", 0, 100), s("lens_blur_boost", "Lens Blur: Boost", 0, 100),
        s("lens_blur_transition", "Lens Blur: Transition", 0, 100)
    ]
    static let keys = Set(all.map { $0.key })
    static func find(_ key: String) -> MaskSlider? { all.first { $0.key == key } }
}

enum MidiMixNames {
    static let faders = [19, 23, 27, 31, 49, 53, 57, 61]
    static let knobTop = [16, 20, 24, 28, 46, 50, 54, 58]
    static func name(cc: Int) -> String {
        if let i = faders.firstIndex(of: cc) { return "Fader \(i + 1)" }
        if cc == 62 { return "Master fader" }
        for r in 0..<3 { if let i = knobTop.firstIndex(of: cc - r) { return "Knob row \(r + 1), col \(i + 1)" } }
        return "CC \(cc)"
    }
    static func buttonName(note n: Int) -> String {
        if (1...24).contains(n) { return "\(["Mute", "Solo", "Rec Arm"][(n - 1) % 3]) \((n - 1) / 3 + 1)" }
        switch n {
        case 25: return "Bank Left"
        case 26: return "Bank Right"
        case 27: return "Solo (all)"
        default: return "Note \(n)"
        }
    }
}

enum MappingStore {
    static var dir: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        let new = base.appendingPathComponent("MIDI2LC")
        let old = base.appendingPathComponent("MID2LC")   // pre-rename folder: copy once
        if !FileManager.default.fileExists(atPath: new.path), FileManager.default.fileExists(atPath: old.path) {
            try? FileManager.default.copyItem(at: old, to: new)
        }
        return new
    }
    static var file: URL { dir.appendingPathComponent("mapping.v2.json") }

    static func load() -> MappingFile {
        if let d = try? Data(contentsOf: file), let m = try? JSONDecoder().decode(MappingFile.self, from: d) { return m }
        return defaults()
    }

    static func save(_ m: MappingFile) {
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let enc = JSONEncoder(); enc.outputFormatting = [.prettyPrinted, .sortedKeys]
        if let d = try? enc.encode(m) { try? d.write(to: file, options: .atomic) }
    }

    static func defaults() -> MappingFile {
        var a: [AnalogRow] = []
        let faderIds = ["light.exposure", "light.contrast", "light.highlights", "light.shadows",
                        "light.whites", "light.blacks", "wb.temp", "wb.tint"]
        for (cc, c) in zip(MidiMixNames.faders, faderIds) {
            a.append(AnalogRow(cc: cc, control: c, min: c == "wb.temp" ? 2500 : nil, max: c == "wb.temp" ? 10000 : nil))
        }
        a.append(AnalogRow(cc: 62, control: "color.saturation"))
        let rows: [[String]] = [
            ["color.vibrance", "color.saturation", "effects.texture", "effects.clarity",
             "effects.dehaze", "vignette.amount", "grain.amount", "detail.sharpenAmount"],
            ["grading.shadows.hue", "grading.shadows.sat", "grading.midtones.hue", "grading.midtones.sat",
             "grading.highlights.hue", "grading.highlights.sat", "grading.balance", "grading.blending"],
            ["curve.highlights", "curve.lights", "curve.darks", "curve.shadows",
             "crop.angle", "detail.nrLuminance", "detail.nrColor", "vignette.midpoint"]]
        for (r, ids) in rows.enumerated() {
            for (i, c) in ids.enumerated() { a.append(AnalogRow(cc: MidiMixNames.knobTop[i] + r, control: c)) }
        }
        var b: [ButtonRow] = []
        for (n, r) in zip([1, 4, 7, 10, 13, 16], [1, 2, 3, 4, 5, 0]) {
            b.append(ButtonRow(note: n, command: "photo.rate", paramsJSON: "{\"rating\":\(r)}"))
        }
        b.append(ButtonRow(note: 3, command: "edit.undo"))
        b.append(ButtonRow(note: 6, command: "edit.redo"))
        b.append(ButtonRow(note: 25, command: "library.previous"))
        b.append(ButtonRow(note: 26, command: "library.next"))
        return MappingFile(analog: a, buttons: b)
    }
}
