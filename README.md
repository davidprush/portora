# Portora

A handoff tray for Macs with Apple Silicon. Keep what you copy, put the good parts on shelves, and build a paste block you can read before you use it.

Current version: 1.1.0 (4).

![Portora, Tray tab, with the sample data](docs/screenshots/dark-01-tray.png)

- **Stays on this Mac.** No account, no telemetry and no network connection.
- **Never runs anything.** Portora builds the text of a paste block and copies it. You paste it and run it yourself.
- **Off until you say so.** Clipboard capture starts off, and private copies, private keys and access tokens it recognises are skipped.
- **Works without a model.** An on-device MLX summary of a log is optional.

The screenshots use the built-in sample data only.

---

## Contents

- [Features](#features)
- [Requirements](#requirements)
- [Install](#install)
- [First steps](#first-steps)
- [The tabs](#the-tabs)
- [Screenshots](#screenshots)
- [What Portora will not do](#what-portora-will-not-do)
- [Paste blocks](#paste-blocks)
- [The optional summary](#the-optional-summary)
- [Keys](#keys)
- [Files Portora writes](#files-portora-writes)
- [Remove Portora](#remove-portora)
- [Troubleshooting](#troubleshooting)
- [Known limits](#known-limits)
- [Build it yourself](#build-it-yourself)
- [Testing](#testing)
- [Repository layout](#repository-layout)
- [License](#license)

---

## Features

- **Clipboard history** with search and seven filters: all, blocks, checksums, paths, log lines, links and text. Text you copy again moves to the top instead of appearing twice.
- **Retention you choose**: 1 day, 7 days, 30 days, or until you delete them. Up to 500 clips are kept. Pinned clips stay.
- **Shelves** for the text you reuse, each item with a title, a body and an optional note. There are six to start with: Nuzeva, OpsDeck, HiveDeck, Nestora, Keynora and General. Rename, add or delete them as you like.
- **Paste blocks** built from shelf items and typed lines, with an exact preview and notes on lines worth a second look.
- **Log reading** by fixed rules: errors, warnings, results and files, with repeats counted and line numbers kept.
- **Undo and redo** for shelves and pins, with the text before and after each change.
- **Follows macOS** light or dark by default. Dark, Light, HUDdy and HUDdy Slate can be chosen in Settings.

## Requirements

- A Mac with Apple Silicon and macOS 15 or later.
- Nothing else. Everything Portora needs is in the app, and no administrator tools or background services are installed.
- Optional: a folder with an MLX language model, for the log summary. See [The optional summary](#the-optional-summary).

## Install

1. Download `Portora-1.1.0.dmg` and `SHA256SUMS` from the [v1.1.0 release](../../releases/tag/v1.1.0).
2. Check the download. In the folder that holds both files:

   ```sh
   shasum -a 256 -c SHA256SUMS
   ```

3. Open the DMG and drag Portora to Applications.
4. Open it. The app has an ad-hoc signature and is not notarized by Apple, so the first time macOS may refuse. Open System Settings, then Privacy & Security, and choose Open Anyway next to Portora.

## First steps

1. To look around safely, choose **Try it with sample data** on the first screen. **Remove sample data** in Settings takes it away again.
2. Choose **Turn capture on** when you want Portora to keep what you copy. macOS may ask whether Portora can read the clipboard, and capture needs that permission.
3. Pin a clip to a shelf, or write a new item with ⌘N.
4. On Compose, add items from the shelves, read the preview, and choose **Copy block**.

![First screen, before anything is captured](docs/screenshots/huddy-00-first-open.png)

## The tabs

| Tab | What it does |
| --- | --- |
| **Tray** | A searchable history of the text you copy. Pin, copy back or delete. Capture is off until you turn it on. |
| **Shelves** | Pinned and written items, each with a title, a body and an optional note. Rename, add and delete shelves. |
| **Compose** | Put shelf items and typed lines in order, add a `[y/n]` question, read the exact text, and copy it. |
| **Logs** | Paste a terminal log and see its errors, warnings, results and files. A summary is optional. |
| **History** | Undo and redo changes to shelves and pins, with before and after. |
| **Settings** | The theme (System, which follows macOS, or Dark, Light, HUDdy or HUDdy Slate), capture, how long clips stay, and the local model. |

## Screenshots

System is the default theme and follows macOS.

| Dark | Light |
| --- | --- |
| ![Tray, Dark](docs/screenshots/dark-01-tray.png) Tray | ![Tray, Light](docs/screenshots/light-01-tray.png) |
| ![Settings, Dark](docs/screenshots/dark-06-settings.png) Settings | |

Each tab in the HUDdy theme (taken with 1.0.2, before the theme switch left the title bar), then the same tab in HUDdy Slate.

| HUDdy | HUDdy Slate |
| --- | --- |
| ![Tray, HUDdy](docs/screenshots/huddy-01-tray.png) Tray | ![Tray, HUDdy Slate](docs/screenshots/slate-01-tray.png) |
| ![Shelves, HUDdy](docs/screenshots/huddy-02-shelves.png) Shelves | ![Shelves, HUDdy Slate](docs/screenshots/slate-02-shelves.png) |
| ![Compose, HUDdy](docs/screenshots/huddy-03-compose.png) Compose | ![Compose, HUDdy Slate](docs/screenshots/slate-03-compose.png) |
| ![Logs, HUDdy](docs/screenshots/huddy-04-logs.png) Logs | ![Logs, HUDdy Slate](docs/screenshots/slate-04-logs.png) |
| ![History, HUDdy](docs/screenshots/huddy-05-history.png) History | ![History, HUDdy Slate](docs/screenshots/slate-05-history.png) |
| ![Settings, HUDdy](docs/screenshots/huddy-06-settings.png) Settings | ![Settings, HUDdy Slate](docs/screenshots/slate-06-settings.png) |

## What Portora will not do

- It never runs a block, a command or another program.
- It never connects to another Mac or to the internet.
- It never reads the clipboard until you turn capture on or press **Paste log**.
- It never looks through your folders. It reads a file only when you drop it on the window, and a model only from the folder you choose.
- It skips copies that other apps mark as private, and text it recognises as a private key or an access token, such as those from GitHub, Slack, Hugging Face and OpenAI. A password copied as plain text from an app that does not mark it cannot be recognised, so turn capture off for those.

## Paste blocks

- **PLAIN** copies the lines as they are.
- **IN ( … )** puts the block in brackets, so answering no ends the block and leaves your terminal open. It turns on by itself when you add a question.
- There is no line end after the last line, so pasting does not press Return for you.

The notes under the preview come from reading the text. They point out lines that erase files, scripts that are downloaded and run straight away, `sudo`, curly quotes, characters you cannot see, placeholders still to fill in, and anything that looks like a private key or token. They help you look, and cannot promise that a block is safe.

## The optional summary

1. Have a folder that holds an MLX language model already on your Mac: `config.json`, `tokenizer.json`, `tokenizer_config.json` and the `.safetensors` files. Portora never downloads one.
2. In Settings, press **Choose model folder…**. A model larger than half the Mac's memory is refused.
3. On Logs, paste a log and press **Summarize**.

Portora gives the model only the useful lines, then lets the model go. Small models make mistakes, so check the summary against the lines. The app says so above every summary, and warns when the text leaves out the log's errors or holds a number that was not in the lines the model read. Without a model everything else works.

## Keys

| Keys | What |
| --- | --- |
| ⌘1 to ⌘6 | The tabs |
| ⌘, | Settings |
| ⇧⌘F | Search the clips |
| ⌘N, ⇧⌘N | New item, new shelf |
| ⇧⌘C | Copy the block |
| ⌥⌘Z, ⌥⇧⌘Z | Undo and redo a shelf change |

## Files Portora writes

| Place | What |
| --- | --- |
| `~/Library/Application Support/Portora/settings.json` | The choices on the Settings tab |
| `~/Library/Application Support/Portora/tray.json` | The clipboard history |
| `~/Library/Application Support/Portora/shelves.json` | Shelves and their undo history |
| `~/Library/Application Support/Portora/block.json` | The block on the Compose tab |
| `~/Library/Preferences/app.portora.Portora.plist` | The window's position and a few keyboard settings, kept by macOS. No clip, shelf or block text goes there |

Only your user can read the four files, and they are not encrypted. Text you delete from a shelf stays in the history until you clear it. A pasted log is never saved.

## Remove Portora

Quit it, drag it to the Trash, then delete the `~/Library/Application Support/Portora` folder and the `~/Library/Preferences/app.portora.Portora.plist` file.

## Troubleshooting

| What you see | What to do |
| --- | --- |
| macOS will not open Portora | System Settings, Privacy & Security, **Open Anyway** next to Portora |
| Capture is on and nothing arrives | Allow Portora to read the clipboard when macOS asks, or in System Settings under Privacy & Security. Copies marked private, and text over 256 KB, are skipped on purpose |
| Portora stays in the Dock after its window closes | Capture is on, so it keeps running. Turn capture off or quit with ⌘Q |
| "That folder is not a complete MLX model" | The message names the missing file. Choose the folder that holds the model's files, not the one above it |
| "Some saved data could not be read" | The damaged file was kept beside the others under a new name, and that part starts again |

## Known limits

- Token skipping applies to new copies. A token that is already in the history stays until it expires or you delete it.
- In the smallest window, the last line of a long summary can be cut at the edge of its card. Scroll the card to read it.
- Portora is built for macOS 15 and later. So far it has been run on macOS 27 only.

## Build it yourself

On an Apple Silicon Mac, with Xcode and Swift 6.2 or later:

```sh
swift test
scripts/build_dmg.sh
```

The first build downloads the Swift packages listed in `Package.resolved`. The script writes `dist/Portora.dmg` and `dist/Portora.dmg.sha256`.

## Testing

`swift test` runs 66 tests. They cover capture rules, retention, shelves, undo, paste blocks, log reading, saved files and the layout of every tab. One test reads the source and fails if it finds code that would run a program, open a connection or look for SSH keys.

| Setting | What it adds |
| --- | --- |
| `PORTORA_MODEL` | An MLX model folder. Without it, the two tests that write a real summary are skipped |
| `PORTORA_RENDERS` | A folder in which to keep pictures of every tab |

`scripts/launch_check.sh path/to/Portora.app` opens a built app with scratch data and a clipboard of its own. It checks that one window appears, with no network connection and no other program started.

## Repository layout

    .
    ├── README.md                 This file
    ├── CHANGELOG.md              Changes by version
    ├── LICENSE                   MIT License
    ├── NOTICE.md                 The open source parts inside the app
    ├── LICENSES/                 Full license texts for those parts
    ├── Package.swift             Swift package: modules, products and tests
    ├── Package.resolved          Exact versions of the packages used
    ├── Resources/                Info.plist and the app icon
    ├── Sources/
    │   ├── PortoraCore/          Rules and saved data: tray, shelves, compose, logs, history, settings
    │   ├── PortoraSummary/       The optional on-device summary, the only module that uses MLX
    │   ├── PortoraUI/            Window, tabs, themes
    │   └── PortoraApp/           App entry point
    ├── Tests/PortoraTests/       Feature, saved-data, window and promise tests
    ├── scripts/                  Build the DMG, make the icon, check a launch
    └── docs/screenshots/         Screenshots used in this README

## License

MIT for Portora's own code. See [LICENSE](LICENSE). The open source parts inside the app keep their own licenses. They are listed in [NOTICE.md](NOTICE.md), with full texts in [LICENSES](LICENSES).
