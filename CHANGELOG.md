# Changelog

Versions follow `MAJOR.MINOR.PATCH` with a **Beta** label for now (1.0.0 Beta, 1.0.1 Beta, 1.1.0 Beta, …).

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
