# GROK_CONTEXT — Portora

> Concise, public-safe technical orientation for Grok Bot and other AI coding agents evaluating or extending Portora.

## 1. Project Identity

- **Name:** Portora (`app.portora.Portora`)
- **Current Release:** `v1.1.0` (build `4`)
- **Platform:** Native macOS 15+ on Apple Silicon (`arm64`)
- **Language & Frameworks:** Swift 6.2, SwiftUI, AppKit. Optional on-device log summary uses mlx-swift, mlx-swift-lm, and swift-transformers.
- **Purpose:** Local handoff tray. It keeps clipboard history, stores reusable text on shelves, and builds a paste block the user can read before pasting. It never runs the block.

## 2. Target & Module Architecture

Defined in `Package.swift`:

| Target | Kind | Role |
| :--- | :--- | :--- |
| `PortoraCore` | Library | Rules and saved data: tray, shelves, compose, logs, history, settings. No windows, clipboard access, or model. |
| `PortoraSummary` | Library | Optional on-device summary. The only module that uses MLX. |
| `PortoraUI` | Library | Window, six tabs, themes, and reusable parts. |
| `PortoraApp` | Executable | App entry point (`Sources/PortoraApp/main.swift`). |
| `PortoraTests` | Test target | 66 tests for features, saved data, windows, and the no-execution promise. |

There is no CLI helper.

Entrypoints and notable files:

- `Sources/PortoraApp/main.swift` — starts one window and one store.
- `Sources/PortoraUI/Model/AppModel.swift` — tabs and app state.
- `Sources/PortoraUI/Theme.swift` — System, Dark, Light, HUDdy, and HUDdy Slate.
- `Sources/PortoraCore/Tray/`, `Shelves/`, `Compose/`, `Logs/`, `History/`, `Settings/`.
- `scripts/build_dmg.sh`, `scripts/launch_check.sh`, `scripts/make_icon.swift`.

## 3. Data Paths & Storage Contracts

- **Data folder:** `~/Library/Application Support/Portora/`
  - `settings.json` — Settings choices. Theme starts as `system`.
  - `tray.json` — clipboard history.
  - `shelves.json` — shelves and undo history.
  - `block.json` — the Compose block.
- **Preferences:** `~/Library/Preferences/app.portora.Portora.plist` — window position and a few keyboard settings. No clip, shelf, or block text.
- **Override for tests and checks:** `PORTORA_STORE` points the store at a scratch folder. `PORTORA_PASTEBOARD` gives the app a clipboard of its own.
- A pasted log is never saved. Files are readable only by the current user and are not encrypted.

## 4. Build, Test & Packaging Commands

```bash
swift build
swift test
swift build -c release
scripts/build_dmg.sh
scripts/launch_check.sh path/to/Portora.app
```

- `PORTORA_MODEL` enables the two tests that write a real summary. Leave it unset unless a model folder is already present and a summary check is intended.
- `PORTORA_RENDERS` keeps tab pictures from the window tests.
- The published release is `Portora-1.1.0.dmg` plus `SHA256SUMS`. Do not replace the release DMG as part of a documentation update.

## 5. Invariants

- Clipboard capture starts off. Portora does not read the clipboard until capture is on or **Paste log** is used.
- Portora never runs a block, a command, or another program, and never connects to the network.
- Private copies marked by other apps, recognised private keys, and recognised access tokens are skipped. Text over 256 KB is skipped.
- A paste block has no trailing line ending, so pasting does not press Return.
- The optional summary never downloads a model. Without a model, everything else still works.
- A settings file that cannot be read is left unchanged.

## 6. Visual & Design Lock

- Default theme is **System**, which follows macOS: the Dark look when macOS is dark, the Light look when macOS is light. System never uses HUDdy or HUDdy Slate.
- Dark, Light, HUDdy, and HUDdy Slate remain choices in Settings.
- Keep blurred transparency and the established palette, section display, and window background. Rearranging elements for logical flow is allowed; changing the locked appearance is not.
- README screenshots are curated Light and Dark views of version 1.1.0, using sample data only.

## 7. Explicit Non-Goals

- No command execution, shell runner, or automation of pasted blocks.
- No network sync, account, telemetry, or connection to another Mac.
- No bundled model and no model download.
- No CLI helper.
- Documentation updates must not change Swift source, binaries, tags, or release DMGs.
