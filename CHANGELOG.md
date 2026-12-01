# Changelog

Versions follow `MAJOR.MINOR.PATCH` with a stage label for now (**Alpha** or **Beta**), e.g. 1.0.0 Beta, 1.1.0 Alpha.

## [1.1.0 Alpha] - 2026-12-01
- **Listen**: assign the LightCraft slider of a row by moving it in LightCraft (counterpart of Learn).
- **Mask-panel (local adjustment) sliders** (Exposure, Contrast, Clarity, Dehaze, Temp, Tint, Saturation, Sharpness,
  Noise, Amount, Grain, Lens Blur, …) via `mask.adjust`, assignable to any fader or knob; found by Listen too.
- **Add slider** menu: pick any LightCraft slider (global or mask), then move the fader/knob to use.
- **Sort** menu for the Faders & Knobs list (by Name, LightCraft slider, CC number); Sort by Name for Buttons.
- Wider window; row buttons Learn / Listen.

## [1.0.0 Beta] - 2026-11-25
First public beta (`VERSION` = `1.0.0-beta`).
- AKAI MIDI Mix → LightCraft control over its JSON-lines control channel.
- Mapping editor (Learn, slider picker, min/max, button presets and custom commands), auto-saved.
- Pickup mode, single-undo fader grouping, batched sends, TCP no-delay for low latency.
- Start / Restart LightCraft with the control port enabled.
- License: GPL-3.0-or-later (see LICENSE); source files carry SPDX headers.
- Renamed from MID2LC to MIDI2LC (existing mapping is migrated).
- Removed the unused LightCraft token-file reading; the app now handles no credentials.
- Pre-release history (private alphas 0.1 to 0.2.2) is not listed.
