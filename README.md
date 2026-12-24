# Portora

A handoff tray for Macs with Apple Silicon. Keep what you copy, put the good parts on shelves, and build a paste block you can read before you use it.

Needs macOS 15 or later on an M-series Mac. Everything stays on that Mac.

![Tray](docs/screenshots/huddy-01-tray.png)

## Install

1. Open `Portora.dmg`.
2. Drag Portora to Applications.
3. Open it. The app is signed but not notarized by Apple, so the first time macOS may refuse. Open System Settings, then Privacy & Security, and choose Open Anyway next to Portora.

No administrator tools or background services are installed. To check the download, compare `shasum -a 256 Portora.dmg` with `Portora.dmg.sha256`.

To look around safely, choose **Try it with sample data** on the first screen. Settings has a button that removes it again.

## The tabs

| Tab | What it does |
| --- | --- |
| **Tray** | A searchable history of the text you copy. Pin, copy back or delete. Capture is off until you turn it on. |
| **Shelves** | Pinned and written items, each with a title, a body and an optional note. Rename, add and delete shelves. |
| **Compose** | Put shelf items and typed lines in order, add a `[y/n]` question, read the exact text, and copy it. |
| **Logs** | Paste a terminal log and see its errors, warnings, results and files. A summary is optional. |
| **History** | Undo and redo changes to shelves and pins, with before and after. |
| **Settings** | HUDdy or HUDdy Slate, capture, how long clips stay, and the local model. |

![Compose](docs/screenshots/slate-03-compose.png)

## What Portora will not do

- It never runs a block, a command or another program.
- It never connects to another Mac or to the internet.
- It never reads the clipboard until you turn capture on or press **Paste log**.
- It never looks through your folders. It reads a file only when you drop it on the window, and a model only from the folder you choose.
- It skips copies that other apps mark as private, and text it recognises as a private key or an access token, such as those from GitHub, Slack, Hugging Face and OpenAI. A password copied as plain text from an app that does not mark it cannot be recognised, so turn capture off for those.

macOS may ask whether Portora can read the clipboard. Capture needs that permission.

## Paste blocks

**IN ( … )** puts the block in brackets, so answering no ends the block and leaves your terminal open. It turns on by itself when you add a question. The notes under the preview come from reading the text. They help you look, and cannot promise that a block is safe.

## The optional summary

Choose a folder that holds an MLX language model already on your Mac, in Settings. Portora never downloads one. It gives the model only the useful lines, then lets the model go. Small models make mistakes, so check the summary against the lines. Without a model everything else works.

## Keys

| Keys | What |
| --- | --- |
| ⌘1 to ⌘6 | The tabs |
| ⇧⌘F | Search the clips |
| ⌘N, ⇧⌘N | New item, new shelf |
| ⇧⌘C | Copy the block |
| ⌥⌘Z, ⌥⇧⌘Z | Undo and redo a shelf change |

## Files Portora writes

`~/Library/Application Support/Portora` holds four files: settings, tray, shelves with their history, and the block. Only your user can read them, and they are not encrypted. Text you delete from a shelf stays in the history until you clear it. A pasted log is never saved.

macOS keeps the window's position and a few keyboard settings for Portora in `~/Library/Preferences/app.portora.Portora.plist`. No clip, shelf or block text goes there.

To remove Portora, quit it, drag it to the Trash, then delete the `~/Library/Application Support/Portora` folder and the `~/Library/Preferences/app.portora.Portora.plist` file.

## Build it yourself

With Xcode and Swift 6.2 or later:

```
swift test
scripts/build_dmg.sh
```

Set `PORTORA_RENDERS` to a folder to keep pictures of every tab, and `PORTORA_MODEL` to an MLX model folder to test the summary for real.

## License

MIT. See [LICENSE](LICENSE), [NOTICE.md](NOTICE.md) and [LICENSES](LICENSES).
