# Security

## Reporting a vulnerability
Please report privately: on GitHub open the **Security** tab → **Report a vulnerability** (private vulnerability
reporting). Do not open a public issue for security problems. Only the latest release is supported.

## Scope and design
- MIDI2LC talks only to LightCraft on `127.0.0.1:7980` and to your MIDI hardware. No internet access, no telemetry.
- The code contains no secrets, keys, tokens or credentials and handles no authentication.
- Releases are built by GitHub Actions using GitHub's built-in per-run `GITHUB_TOKEN` only. Pull-request builds from
  forks run with read-only permissions and no secrets.

## Rules for contributors
- Never commit secrets, keys, tokens or certificates. Secret scanning and push protection are enabled.
- If notarization is added later, signing credentials must live in GitHub encrypted secrets, never in the repo.
- Treat mapping files as executable configuration: they can trigger any LightCraft command.
