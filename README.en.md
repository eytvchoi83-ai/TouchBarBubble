# Touch Bar Bubble (TouchBarBubble)

[한국어](README.md) · **English**

> **TouchBarBubble** — Sticky notes that float on your MacBook's Touch Bar.
> The bubble changes color as the deadline approaches.

A note app that floats your to-dos as cloud bubbles on the Touch Bar.
As a deadline nears the bubble shifts color, so you feel it coming right above the keyboard —
no need to look away.

- Your most urgent note floats across the full 420pt Touch Bar width
- Color shifts with time remaining:
  **mint** (1hr+ to spare) → **yellow** (within 1hr) → **orange pulse** (within 10min) → **gray + red border** (overdue, shows `+elapsed`)
- Undated notes drift calmly in lavender
- The closer the deadline, the faster the bubble bobs and the stronger it glows
- Notes persist as JSON (`~/Library/Application Support/TouchBarBubble/memos.json`)

## Install (download)

1. Download the latest `TouchBarBubble-x.x.x.zip` from [d2rmm.com](https://d2rmm.com) and unzip it
2. Move `TouchBarBubble.app` to your Applications folder
3. **First launch**: right-click the app → Open → confirm "Open"
   (needed once, since this free app isn't Apple-notarized)

## Build & run

```sh
./build.sh          # creates TouchBarBubble.app
open TouchBarBubble.app
```

The bubble appears on the Touch Bar right away.
Toggle it with the 💬 button in the Touch Bar's control strip.

## Usage

| Where | Action |
|-------|--------|
| Tap the Touch Bar bubble | Open the new-note input |
| Touch Bar ✓ button | Complete the currently shown note |
| Touch Bar ˅ button | Hide from the Touch Bar |
| Click a note in the menu bar 🫧 list | Complete that note |

The input is a glass (blur) style — title only makes an undated note; enabling the
date/time checkbox makes it a note with a deadline. Enter to add, Esc to cancel.

## Menu bar (🫧 icon)

- Active note list (up to 5, click = complete)
- New note (N), add straight from clipboard (⇧⌘V)
- Clear completed / clear all
- Show/hide on Touch Bar (B), language, open log, quit (Q)

## How it works

Same structure as TouchBarDino:

- Uses the private API (DFRFoundation, as in Pock) to present a system modal on the
  Touch Bar even when the app isn't focused
- Every frame (30fps) is baked to a 2x bitmap and shown as a borderless NSButton image
- The bubble item is 420pt wide — anything wider is silently dropped from layout by
  NSTouchBar (a lesson learned across the series)

## Limitations

- Relies on private API, so it can break on macOS updates (same risk as Pock)
- Only meaningful on a MacBook Pro with a Touch Bar (2016–2020)

## License

MIT — [LICENSE](LICENSE)
