# Publishing checklist (maintainer)

1. On github.com create a **Public** repo named `MIDI2LC` (do not add a README or license; they are included).
2. From the project folder:
   ```bash
   git init -b main
   git add .
   git commit -m "MIDI2LC 1.0.0 Beta"
   git remote add origin https://github.com/darkmasterxxx/MIDI2LC.git
   git push -u origin main
   git tag v1.0.0-beta && git push origin v1.0.0-beta   # CI builds the DMG and creates a pre-release
   ```
3. Settings → General: Issues on; allow squash merging; "Always suggest updating pull request branches".
   Public repos can be forked by anyone (nothing to switch on).
4. Settings → Branches → add a rule for `main`: require a pull request and the `build` check before merging.
5. About box: description *"Use an AKAI MIDI Mix as a hardware control surface for LightCraft. macOS, open source. Written by Claude."*
   Topics: `midi`, `akai`, `midi-mix`, `lightcraft`, `macos`, `swift`, `swiftui`, `midi-controller`, `photo-editing`, `ai-generated`.
6. Settings → Code security: enable **private vulnerability reporting**, **secret scanning** and **push protection**
   (free on public repos). `.github/dependabot.yml` already keeps the workflow actions up to date.
7. Next release: set `VERSION` to e.g. `1.0.1-beta` (shown as "1.0.1 Beta"), update `CHANGELOG.md`, tag `v1.0.1-beta`.
   To leave beta later, change `VERSION` to `1.0.0` or higher without a suffix.
