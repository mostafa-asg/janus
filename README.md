# Janus 🏛️

A tiny iOS flashcard game built from **image pairs**. Janus, the two-faced god,
looks both ways — every card has a front and a back.

The idea: someone (or something) sends you a pair of images every day.
The **front** shows only a prompt — Chinese characters, a German word, a
picture, anything. You guess the answer out loud, tap to flip, and grade
yourself honestly: **Got it** or **Not yet**. Cards you miss come back soon;
cards you know drift further away (Leitner spaced repetition).

Janus is language-agnostic. It was born for Chinese word cards
（明天 on the front, *míngtiān — tomorrow* on the back), but German cards
from [tooti](https://github.com/mostafa-asg/tooti) — word on the front,
meaning + example sentence on the back — work exactly the same way.

## How cards work

Each card is two PNG files:

| File | Shows |
|---|---|
| `<slug>-front.png` | The prompt only. No hints — the guessing struggle is the learning. |
| `<slug>-back.png` | The answer: reading/pronunciation, meaning, breakdown, example. |

Both files carry hidden metadata: a PNG text chunk named `flummi-card`
containing JSON that pairs the two images and describes the card, so the app
can import them with **zero typing**:

```json
{
  "id": "zh-ming-tian-2026-12-31",
  "side": "front",
  "word": "明天",
  "pinyin": "míngtiān",
  "meaning": "tomorrow",
  "components": [
    { "char": "明", "pinyin": "míng", "meaning": "bright" },
    { "char": "天", "pinyin": "tiān", "meaning": "day" }
  ]
}
```

The back image carries the same JSON with `"side": "back"`. The app pairs
files by `id` + `side`. If the metadata is ever stripped (some photo
pipelines re-encode images), the app falls back to pairing by filename:
`ming-tian-front.png` + `ming-tian-back.png`.

See [docs/card-format.md](docs/card-format.md) for the full format spec and a
sample pair in [docs/sample-card/](docs/sample-card/).

## Importing cards

1. Save the image pair to the **Files** app (e.g. a "Chinese Cards" folder) —
   Files keeps the files byte-for-byte, metadata included. Avoid Photos as
   the master copy: iOS may re-encode and drop the metadata chunk.
2. In Janus, tap **Import** on the Today tab and select both images
   (you can select many pairs at once).
3. Duplicates are ignored by card `id`; unpaired files are reported, not
   imported.

## The game

- **Today** — how many cards are due, and a big Start button.
- **Game** — front card full-screen, tap to flip (3D), grade **Got it** /
  **Not yet**, session summary at the end.
- **Deck** — grid of all your cards; tap one for its back and stats.

Scheduling is classic Leitner: boxes 1–5, intervals 1 / 2 / 4 / 7 / 14 days.
**Got it** moves a card up a box; **Not yet** sends it back to box 1.

Everything is on-device: no accounts, no server, no tracking. Cards and
images live in the app container (`Application Support/Janus/`).

## Building

Requirements: Xcode 15+ (iOS 17 SDK), [XcodeGen](https://github.com/yonaskolb/XcodeGen)
(`brew install xcodegen`).

```sh
git clone https://github.com/mostafa-asg/janus.git
cd janus
xcodegen generate   # creates Janus.xcodeproj from project.yml
open Janus.xcodeproj
```

Then in Xcode: select the **Janus** target → *Signing & Capabilities* → pick
your personal team, choose your iPhone as the run destination, and press ▶.
The generated `.xcodeproj` is git-ignored; `project.yml` is the source of truth.

No third-party dependencies — SwiftUI + Foundation only.

## Project layout

```
Janus/
  JanusApp.swift          App entry point
  Models/
    Card.swift            Card, Component, CardMetadata (the JSON in the PNG)
    Leitner.swift         Box scheduling (1/2/4/7/14 days)
  Store/
    CardStore.swift       JSON persistence + image storage in the app container
  Import/
    CardImporter.swift    PNG metadata parsing, front/back pairing, dedupe
  Views/
    ContentView.swift     Tab shell (Today / Deck)
    TodayView.swift       Due count, start, import
    GameView.swift        Flip + grade session
    DeckView.swift        Card grid + detail/stats
    CardImageView.swift   Loads a card image from disk
docs/
  card-format.md          The flummi-card metadata spec
  sample-card/            A real front/back pair to try importing
```

## Roadmap

- [x] MVP: import pairs, flip game, Leitner scheduling, deck
- [ ] Share extension — import straight from a chat app's share sheet
- [ ] Daily reminder notification ("5 cards due")
- [ ] Apple Watch: hourly complication showing today's front card
- [ ] Type-the-answer mode; speak-and-check with speech recognition
- [ ] German deck from tooti (same engine, different cards)
