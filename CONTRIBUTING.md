# Contributing to Portora

Thank you for your interest in contributing to Portora. This guide covers development setup, coding standards, testing expectations, and the public-privacy rules every commit must satisfy.

## Development Setup

- **Platform:** Apple Silicon Mac (`arm64`) running **macOS 15.0+**.
- **Toolchain:** Xcode / Swift **6.2+** (`swift-tools-version: 6.2`).
- **Build & Test:**
  ```bash
  swift build
  swift test
  ```
- **Release DMG Packaging:**
  ```bash
  scripts/build_dmg.sh
  ```

## Architecture & Coding Standards

1. **Module boundaries:**
   - `PortoraCore`: rules and saved data for the tray, shelves, compose, logs, history, and settings. No windows, no clipboard, and no model.
   - `PortoraSummary`: the optional on-device summary. This is the only module that uses MLX.
   - `PortoraUI`: the window, tabs, and themes.
   - `PortoraApp`: the thin macOS app entry point.
2. **Safety promises:** Portora never runs a block, a command, or another program, and never opens a network connection. Do not add code that launches processes, opens sockets, or searches for SSH keys. A test reads the source and fails if it finds that kind of code.
3. **Visual & theme preservation:** The established looks are locked: System (macOS Light or Dark), Dark, Light, HUDdy, and HUDdy Slate, including blurred transparency. Rearranging elements for logical flow is allowed. Do not change the color palette, the display of sections and elements, or the interface background unless a change is an approved fix.
4. **Zero compiler warnings:** New code must build cleanly with `swift build -c release`.

## Testing Requirements

- Add or update tests in `Tests/PortoraTests/` for every behavioral change or bug fix.
- Run `swift test` before submitting a pull request. The suite has 66 tests. The two tests that write a real summary run only when `PORTORA_MODEL` names an MLX model folder already on the Mac.
- For UI changes, check every tab in Light and Dark at the standard size and at the minimum window size (`1200 × 700`) without clipping.

## Privacy & Public-Sanitization Rules

Never commit private or environment-specific data to this repository:

- No API keys, tokens, private keys, or credentials.
- No real private IPv4/IPv6 addresses (loopback `127.0.0.1` / `::1` and documentation ranges such as `192.0.2.0/24` are fine).
- No personal usernames, home-directory paths, real hostnames, or personal email addresses.
- Use the built-in sample data in screenshots and fixtures.
- Ensure committed screenshots contain no location metadata or private paths.

## Licensing

By contributing to Portora, you agree that your contributions will be licensed under the **MIT License** (see [LICENSE](LICENSE)). Third-party attribution stays in [NOTICE.md](NOTICE.md) and `LICENSES/`.
