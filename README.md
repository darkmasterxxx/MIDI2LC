# MIDI2LC

**Use an AKAI MIDI Mix as a hardware control surface for [LightCraft](https://github.com/storytold/lightcraft).**
Faders, knobs and buttons drive LightCraft's develop sliders and commands, with a built-in
mapping editor. macOS, open source (GPL-3.0-or-later).

> **Version 1.1.0 Alpha.** It works on the maintainer's hardware, but it is young software.
> Expect rough edges and please [report issues](../../issues).

## Inspiration and credits

MIDI2LC exists because of two projects, and we are grateful to both:

- **[MIDI2LR](https://github.com/rsjaffe/MIDI2LR)** by Rory Jaffe and contributors: the long-running app that lets a MIDI
  controller drive Adobe Lightroom Classic. It is the inspiration for this project's idea and workflow
  (map controller → develop sliders, pickup behaviour, LED feedback). **No MIDI2LR source code was copied or adapted.**
  MIDI2LC was written from scratch in Swift (MIDI2LR is C++/JUCE with a Lua plugin for Lightroom); only MIDI2LR's
  public README and user discussions were consulted for ideas. Both projects are GPL-3.0.
- **[LightCraft](https://github.com/storytold/lightcraft)**: the open-source, non-destructive photo library and raw
  developer MIDI2LC controls. MIDI2LC talks to LightCraft's documented
  [control channel](https://github.com/storytold/lightcraft/blob/main/docs/control-protocol.md) (JSON lines on `127.0.0.1:7980`).
  Also available via [Homebrew](https://formulae.brew.sh/cask/lightcraft).
- **[AKAI MIDI Mix](https://www.akaipro.com/midimix/)**: the controller this beta targets.

MIDI2LC is an independent community project. It is **not affiliated with or endorsed by** LightCraft, MIDI2LR,
AKAI Professional or Anthropic.

## Made with Claude (AI disclosure)

**All of the source code and documentation in this repository was written by an AI: Claude, made by
[Anthropic](https://www.anthropic.com).** The model was **Claude Sonnet 5.5** (API model id `claude-sonnet-5-5`),
used through [claude.ai](https://claude.ai).

How the work was split:

- **Claude** wrote the Swift code (CoreMIDI input, LightCraft client, pickup logic, SwiftUI mapping editor), the
  packaging script, CI workflows and this documentation, and researched the LightCraft and MIDI Mix details.
- **The human maintainer** set the goals, supplied the hardware, built and tested the app on a real Mac with a real
  MIDI Mix and LightCraft, and made the product decisions.

What that means for you: Claude cannot run macOS here, so the code was compiled and tested only on the maintainer's
machine and in CI. The MIDI Mix note/CC numbers came from a third-party source and were confirmed on one unit.
Review the code like any other contribution before trusting it. AI-assisted pull requests are welcome; see
[CONTRIBUTING](CONTRIBUTING.md).

## Features

- Status window plus menu-bar icon; detects the MIDI Mix and LightCraft automatically.
- **Mapping editor** for every fader, knob and button: *Learn* a control by moving it, pick the LightCraft slider
  from a list, optional min/max range, button presets (ratings, next/previous photo, undo/redo) or any custom
  LightCraft command with JSON parameters. Saved automatically.
- **Pickup (soft takeover)** so physical positions never make a slider jump.
- **Listen**: the counterpart of Learn. Learn picks the MIDI Mix control; **Listen picks the LightCraft slider**:
  click Listen on a row, then move any slider in LightCraft and MIDI2LC assigns it.
- **Mask-panel (local adjustment) sliders**: *Add slider → Mask (local adjustment)* offers Exposure, Contrast, Clarity,
  Dehaze, Temp, Tint, Saturation, Sharpness, Noise, Amount, Grain, Lens Blur and more. They drive the mask selected in
  LightCraft through `mask.adjust`, on any fader or knob. Listen can also find them (move the slider in the mask panel).
  Alpha limits: mask sliders have no pickup (the value follows the control as soon as you move it), the slider names and
  ranges are Lightroom-style defaults (edit Min/Max if LightCraft differs), and each move may add undo steps.
- **Add slider** menu: choose any LightCraft slider (global or mask), then move the fader or knob you want for it.
- **Sort** menu (*Sort by Name*, by LightCraft slider, or by CC number) for the Faders & Knobs list.
- Fader moves are grouped into a single undo step and batched for low latency.
- **Start / Restart LightCraft** buttons, because LightCraft only accepts connections when launched with its control port.

## Requirements

- Apple Silicon or Intel Mac, macOS 13 or later
- [LightCraft](https://github.com/storytold/lightcraft) (tested with 0.21.1)
- AKAI MIDI Mix (USB)

## Install

1. Download `MIDI2LC-<version>.dmg` from [Releases](../../releases).
2. Open it and drag **MIDI2LC** onto **Applications**.
3. The app is not notarized yet: the first time, right-click it → **Open** → **Open**.
   (If macOS still blocks it: `xattr -dr com.apple.quarantine /Applications/MIDI2LC.app`.)

## Use

1. Plug in the MIDI Mix and open MIDI2LC. Open it **before** LightCraft, or use **Start / Restart LightCraft**
   in the MIDI2LC window.
2. When both status dots are green, open a photo in LightCraft's Edit view and move a fader.
3. Edit the mapping in the **Faders & Knobs** and **Buttons** tabs. The file lives at
   `~/Library/Application Support/MIDI2LC/mapping.v2.json`.

## Build from source

```bash
git clone https://github.com/darkmasterxxx/MIDI2LC.git
cd MIDI2LC
./build_app.sh        # creates MIDI2LC.app and MIDI2LC-<version>.dmg
```

Requires the Xcode command-line tools (`xcode-select --install`). No third-party dependencies.

## Versioning

Releases use `MAJOR.MINOR.PATCH` with a stage label (**Alpha** or **Beta**) for now, for example **1.0.0 Beta**,
**1.1.0 Alpha** (patch = fixes, minor = new features). The maintainer decides when to drop the label. The current
version is in [`VERSION`](VERSION) (`1.1.0-alpha`); history is in [CHANGELOG](CHANGELOG.md).

## Privacy and security

- **Network:** MIDI2LC connects only to `127.0.0.1:7980` (LightCraft on your own Mac). No internet access, accounts,
  analytics or telemetry.
- **Secrets:** there are no API keys, tokens, passwords or credentials in the code or the repo, and the app does not
  read or store any. (If LightCraft ever requires a token, support will be added deliberately; never hard-coded.)
- **What it touches:** its own mapping file in `~/Library/Application Support/MIDI2LC/`; it runs `launchctl setenv
  LIGHTCRAFT_CONTROL_PORT 7980` (sets that variable for apps you launch in your login session) and opens
  `/Applications/LightCraft.app`.
- **Mapping files can trigger any LightCraft command.** Only use mapping files you trust.
- The app is not sandboxed or notarized yet. See [SECURITY](SECURITY.md) to report a vulnerability.

## Roadmap

Bank switching, LED state feedback from LightCraft, more controllers, notarized builds. Ideas and pull requests welcome.

## Contributing

Forks and pull requests are welcome, from humans and AI-assisted authors alike. Read [CONTRIBUTING](CONTRIBUTING.md)
and the [Code of Conduct](CODE_OF_CONDUCT.md).

## License

[GPL-3.0-or-later](LICENSE). MIDI2LR is GPL-3.0; LightCraft is MIT/Apache-2.0. No code from either is included.
