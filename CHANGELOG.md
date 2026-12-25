# Changelog

## 1.1.0

- System is the default theme and follows macOS: the new Dark look when macOS is dark, the new Light look when macOS is light. System never uses HUDdy or HUDdy Slate.
- Dark, Light, HUDdy and HUDdy Slate stay available in Settings. The theme switch in the title bar is gone.
- A saved HUDdy or HUDdy Slate theme moves to System once on update. A later HUDdy or HUDdy Slate choice stays.
- A settings file that cannot be read is left unchanged, and changes to settings are not saved over it.

## 1.0.2

- Logs: the list of useful lines always ends on a whole row, and shows more rows. No line is cut through at the bottom.
- Logs: a written summary keeps its buttons and model name in the card's title bar, with one line for anything the summary left out or added.

## 1.0.1

- Tray and Logs: the notes beside the card titles shorten to fit and are no longer cut off.
- Logs: the reminder that a summary can be wrong now comes first and always shows, and a written summary gets a taller card.
- Capture also skips Hugging Face tokens and keys that start with `sk-`, `sk_live_` or `sk_test_`.
- Old clips are removed on time while capture is off, not only at the next launch.
- README: removal steps name the preferences file.

## 1.0.0

First version.

- Tray: clipboard history with search, kinds, pin, copy back and delete. Capture is off until you turn it on.
- Shelves: six starting shelves that you can rename, add to and delete.
- Compose: build a paste block from shelf items and typed lines, read exactly what will be copied, and get notes about risky lines. Portora never runs a block.
- Logs: the useful lines of a pasted log, and an optional summary by an MLX model already on the Mac.
- History: undo and redo for shelves and pins, with before and after.
- Settings: the HUDdy and HUDdy Slate themes, capture, retention and the local model.
