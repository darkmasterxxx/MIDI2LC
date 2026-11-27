# Contributing to MIDI2LC

Thanks for helping! MIDI2LC is open source under the GPL-3.0-or-later; contributions are accepted under the same license. Anyone can fork it and open a pull request.

## Workflow
1. **Fork** the repository and clone your fork.
2. Create a branch: `git checkout -b feature/short-name`
3. Build: `swift build -c release` (or `./build_app.sh` for the app and DMG).
4. Make your change and test it. If you can, test with a real AKAI MIDI Mix and LightCraft.
5. Open a **Pull Request** against `main`. CI must build successfully. A maintainer reviews and merges.

On GitHub a "merge request" is called a *pull request*. GitLab uses the other name.

## Guidelines
- Keep it dependency-free (Apple frameworks only) unless discussed in an issue first.
- Small, focused PRs. Describe what changed and how you tested it.
- Only submit code you wrote, or code under a GPL-3.0-compatible license. Keep original copyright notices and say where it came from in the PR (this includes any code taken from MIDI2LR, which is GPL-3.0 too).
- Maintainers handle version bumps (`VERSION`, `CHANGELOG.md`) when cutting a release. Versions look like `1.0.1-beta` (shown as "1.0.1 Beta").
- Never commit secrets, keys or tokens (see [SECURITY](SECURITY.md)).

## AI-assisted contributions
This project is itself written by Claude. AI-assisted PRs are welcome. Please say in the PR which tool or model
you used, and make sure you have read and tested what you submit.

## Reporting problems
Use the issue templates. For MIDI problems include your controller model, and the "Last:" readout and Log tab output.
