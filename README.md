# Portora

Native macOS handoff tray for Apple Silicon that keeps clipboard history, organizes reusable text on shelves, and builds paste blocks you can read before you use them.

![Version](https://img.shields.io/github/v/release/davidprush/portora?label=Version)
![Platform](https://img.shields.io/badge/Platform-macOS%2015%2B%20Apple%20Silicon-0A84FF)
![Stack](https://img.shields.io/badge/Stack-Swift%206%20%7C%20SwiftUI-F05138)
![License](https://img.shields.io/github/license/davidprush/portora?label=License)

![Portora Tray tab with built-in sample data (Dark)](docs/screenshots/hero-tray-dark.png)

## At a Glance

| Field | Value |
| :--- | :--- |
| **Current Release** | `v1.1.0` (build `4`) |
| **Platform** | macOS 15+ (Apple Silicon / `arm64`) |
| **Stack** | Swift 6.2, SwiftUI, AppKit; optional on-device MLX summary via mlx-swift |
| **CLI Helper** | None (native window app only) |
| **Local Data Path** | `~/Library/Application Support/Portora/` |
| **License** | MIT (`LICENSE`, `NOTICE.md`, `LICENSES/`) |

## Why Portora

Copying commands, checksums, and notes between apps is easy to lose and hard to review. Portora keeps a local clipboard history, lets you pin the useful pieces onto shelves, and builds a paste block whose exact text you can read before you paste it. It stays on this Mac, starts with clipboard capture off, and never runs a block, a command, or another program.

## Features

- **Clipboard history** with search and seven filters: all, blocks, checksums, paths, log lines, links, and text. Copying the same text again moves it to the top instead of storing a duplicate.
- **Retention you choose**: 1 day, 7 days, 30 days, or until you delete them. Up to 500 clips are kept. Pinned clips stay.
- **Shelves** for reusable text. Each item has a title, a body, and an optional note. Six shelves start the app: Nuzeva, OpsDeck, HiveDeck, Nestora, Keynora, and General. Rename, add, or delete them.
- **Paste blocks** built from shelf items and typed lines, with an exact preview and notes on lines worth a second look. Portora copies the block and never runs it.
- **Log reading** by fixed rules: errors, warnings, results, and files, with repeats counted and line numbers kept. An on-device MLX summary is optional.
- **Undo and redo** for shelves and pins, with the text before and after each change.
- **System appearance by default**, following macOS light or dark. Dark, Light, HUDdy, and HUDdy Slate can be chosen in Settings.

## Screenshots

System is the default theme and follows macOS. These pictures use the built-in sample data only.

| Tray (Light) | Shelves (Light) |
| :---: | :---: |
| ![Tray tab in Light mode](docs/screenshots/tray-light.png) | ![Shelves tab in Light mode](docs/screenshots/shelves-light.png) |

| Compose (Dark) | Logs (Light) |
| :---: | :---: |
| ![Compose tab in Dark mode](docs/screenshots/compose-dark.png) | ![Logs tab in Light mode](docs/screenshots/logs-light.png) |

| History (Dark) |
| :---: |
| ![History tab in Dark mode](docs/screenshots/history-dark.png) |

## Requirements & Installation

- **Requirements:** Apple Silicon Mac (`arm64`) running **macOS 15.0 or later**. No administrator tools or background services are installed.
- **Optional:** a folder with an MLX language model already on the Mac, for the log summary. Portora never downloads a model.
- **Install from Release DMG:**
  1. Download `Portora-1.1.0.dmg` and `SHA256SUMS` from the [v1.1.0 release](https://github.com/davidprush/portora/releases/tag/v1.1.0).
  2. Check the download. In the folder that holds both files:

     ```sh
     shasum -a 256 -c SHA256SUMS
     ```

  3. Open the DMG and drag Portora to Applications.
  4. Open it. The app has an ad-hoc signature and is not notarized by Apple, so the first time macOS may refuse. Open System Settings, then Privacy & Security, and choose **Open Anyway** next to Portora.
- **Build from source** on an Apple Silicon Mac with Xcode and Swift 6.2 or later:

  ```sh
  git clone https://github.com/davidprush/portora.git
  cd portora
  swift build -c release
  swift test
  scripts/build_dmg.sh
  ```

  The first build downloads the Swift packages listed in `Package.resolved`. The script writes `dist/Portora.dmg` and `dist/Portora.dmg.sha256`.

## Quick Start & Usage

1. Open Portora and choose **Try it with sample data** on the first screen. **Remove sample data** in Settings takes it away again.
2. Choose **Turn capture on** when you want Portora to keep what you copy. macOS may ask whether Portora can read the clipboard.
3. Pin a clip to a shelf, or write a new item with ⌘N.
4. On Compose, add items from the shelves, read the preview, and choose **Copy block**.

Expected result with the sample data: the Tray tab lists 12 clips, the sidebar shows 6 shelves, capture stays off, and the status bar reads `CAPTURE off`, `CLIPS 12`, `SHELVES 6`, `KEEP 7 days`, `MODEL none`, and `NETWORK not used`. Compose shows the exact text that **Copy block** will place on the clipboard. Nothing is run.

### Tabs

| Tab | What it does |
| --- | --- |
| **Tray** | A searchable history of the text you copy. Pin, copy back, or delete. Capture is off until you turn it on. |
| **Shelves** | Pinned and written items, each with a title, a body, and an optional note. |
| **Compose** | Put shelf items and typed lines in order, add a `[y/n]` question, read the exact text, and copy it. |
| **Logs** | Paste a terminal log and see its errors, warnings, results, and files. A summary is optional. |
| **History** | Undo and redo changes to shelves and pins, with before and after. |
| **Settings** | Theme (System, Dark, Light, HUDdy, or HUDdy Slate), capture, retention, and the optional local model. |

### Paste blocks

- **PLAIN** copies the lines as they are.
- **IN ( … )** puts the block in brackets, so answering no ends the block and leaves the terminal open. It turns on by itself when you add a question.
- There is no line end after the last line, so pasting does not press Return.

The notes under the preview point out lines that erase files, scripts that are downloaded and run straight away, `sudo`, curly quotes, characters you cannot see, placeholders still to fill in, and anything that looks like a private key or token. They help you look, and cannot promise that a block is safe.

### Keys

| Keys | What |
| --- | --- |
| ⌘1 to ⌘6 | The tabs |
| ⌘, | Settings |
| ⇧⌘F | Search the clips |
| ⌘N, ⇧⌘N | New item, new shelf |
| ⇧⌘C | Copy the block |
| ⌥⌘Z, ⌥⇧⌘Z | Undo and redo a shelf change |

## Architecture & Repository Layout

Portora is a Swift package with four modules. Rules and saved data stay in `PortoraCore`. The optional summary is the only module that uses MLX. The window and themes live in `PortoraUI`.

```
.
├── README.md                 This file
├── CONTRIBUTING.md           Development, testing, and public-privacy rules
├── GROK_CONTEXT.md           Public-safe orientation for future Grok Bot sessions
├── CHANGELOG.md              Changes by version
├── LICENSE                   MIT License
├── NOTICE.md                 Open source parts built into the app
├── LICENSES/                 Full license texts for those parts
├── Package.swift             Swift package: modules, products, and tests
├── Package.resolved          Exact versions of the packages used
├── Resources/                Info.plist and the app icon
├── Sources/
│   ├── PortoraCore/          Rules and saved data: tray, shelves, compose, logs, history, settings
│   ├── PortoraSummary/       Optional on-device summary, the only module that uses MLX
│   ├── PortoraUI/            Window, tabs, and themes
│   └── PortoraApp/           App entry point
├── Tests/PortoraTests/       Feature, saved-data, window, and promise tests
├── scripts/                  Build the DMG, make the icon, check a launch
└── docs/screenshots/         Curated Light and Dark screenshots used in this README
```

`swift test` runs 66 tests. They cover capture rules, retention, shelves, undo, paste blocks, log reading, saved files, and the layout of every tab. One test reads the source and fails if it finds code that would run a program, open a connection, or look for SSH keys.

| Setting | What it adds |
| --- | --- |
| `PORTORA_MODEL` | An MLX model folder. Without it, the two tests that write a real summary are skipped. |
| `PORTORA_RENDERS` | A folder in which to keep pictures of the tabs. |
| `PORTORA_STORE` | A scratch data folder, used by tests and checks instead of Application Support. |

`scripts/launch_check.sh path/to/Portora.app` opens a built app with scratch data and a clipboard of its own. It checks that one window appears, with no network connection and no other program started.

## Configuration

| Place | What |
| --- | --- |
| `~/Library/Application Support/Portora/settings.json` | The choices on the Settings tab |
| `~/Library/Application Support/Portora/tray.json` | The clipboard history |
| `~/Library/Application Support/Portora/shelves.json` | Shelves and their undo history |
| `~/Library/Application Support/Portora/block.json` | The block on the Compose tab |
| `~/Library/Preferences/app.portora.Portora.plist` | The window position and a few keyboard settings kept by macOS. No clip, shelf, or block text goes there |

Only the current user can read the four data files, and they are not encrypted. Text deleted from a shelf stays in the history until it is cleared. A pasted log is never saved.

**Appearance:** Settings defaults to System, which follows macOS light or dark. Dark, Light, HUDdy, and HUDdy Slate stay available.

**Optional summary:** In Settings, choose a folder that holds an MLX language model already on the Mac (`config.json`, `tokenizer.json`, `tokenizer_config.json`, and the `.safetensors` files). A model larger than half the Mac's memory is refused. On Logs, paste a log and press **Summarize**. Portora gives the model only the useful lines, then lets the model go. Check the summary against those lines.

**Remove Portora:** Quit it, drag it to the Trash, then delete `~/Library/Application Support/Portora` and `~/Library/Preferences/app.portora.Portora.plist`.

### What Portora will not do

- It never runs a block, a command, or another program.
- It never connects to another Mac or to the internet.
- It never reads the clipboard until capture is turned on or **Paste log** is pressed.
- It never looks through folders. It reads a file only when that file is dropped on the window, and a model only from the folder chosen in Settings.
- It skips copies that other apps mark as private, and text it recognises as a private key or an access token. A password copied as plain text from an app that does not mark it cannot be recognised, so turn capture off for those.

### Troubleshooting

| What you see | What to do |
| --- | --- |
| macOS will not open Portora | System Settings, Privacy & Security, **Open Anyway** next to Portora |
| Capture is on and nothing arrives | Allow Portora to read the clipboard when macOS asks. Copies marked private, and text over 256 KB, are skipped on purpose |
| Portora stays in the Dock after its window closes | Capture is on, so it keeps running. Turn capture off or quit with ⌘Q |
| "That folder is not a complete MLX model" | Choose the folder that holds the model's files, not the folder above it |
| "Some saved data could not be read" | The damaged file was kept beside the others under a new name, and that part starts again |

### Known limits

- Token skipping applies to new copies. A token already in the history stays until it expires or is deleted.
- In the smallest window, the last line of a long summary can be cut at the edge of its card. Scroll the card to read it.
- Portora is built for macOS 15 and later. So far it has been run on macOS 27 only.

## Contributing

Contributions, bug reports, and pull requests are welcome. Read [CONTRIBUTING.md](CONTRIBUTING.md) before opening a pull request, especially the module boundaries, test requirements, and public-sanitization checklist. For fast codebase orientation, see [GROK_CONTEXT.md](GROK_CONTEXT.md).

## Roadmap & Acknowledgments

- **Release history:** See [CHANGELOG.md](CHANGELOG.md) for 1.0.0 through 1.1.0. Version 1.1.0 made System the default theme and added the Dark and Light looks, while HUDdy and HUDdy Slate stayed available in Settings.
- **Acknowledgments:** The optional log summary uses MLX and related Swift packages, listed with their licenses in [NOTICE.md](NOTICE.md) and [LICENSES/](LICENSES/). No model and no font is bundled. The markers for private copies follow the convention described at nspasteboard.org.

## License

MIT License — see [LICENSE](LICENSE), [NOTICE.md](NOTICE.md), and [LICENSES/](LICENSES/) for full terms and attribution.
