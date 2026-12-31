# Card format

A Janus card is a **pair of PNG images** plus hidden metadata that links them.

## Files

- `<slug>-front.png` — the prompt side (what you guess from)
- `<slug>-back.png` — the answer side

## Metadata

Each PNG contains a text chunk (`tEXt` or `iTXt`) with keyword
**`flummi-card`** whose value is a JSON object:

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

| Field | Required | Notes |
|---|---|---|
| `id` | yes | Unique card id. Both sides share it. Re-importing the same `id` is a no-op. Convention: `<lang>-<slug>-<date>`. |
| `side` | yes | `"front"` or `"back"`. |
| `word` | no | The prompt text （明天， or a German word like *die Strecke*). Shown in the deck/detail. |
| `pinyin` | no | Reading/pronunciation of the word. For German cards this can be omitted. |
| `meaning` | no | English meaning. |
| `example` | no | An example sentence (handy for German cards). |
| `components` | no | Lego-style breakdown: each part with `char`, `pinyin`, `meaning`. |

Unknown fields are ignored, so generators can add more later without breaking
older app versions.

## Pairing rules (as implemented in `CardImporter`)

1. Parse the `flummi-card` chunk from each selected PNG.
2. Group files by `id`; a card needs exactly one `front` and one `back`.
3. **Filename fallback:** if a file has no readable metadata but its name ends
   in `-front.png` / `-back.png`, it is paired by the shared slug prefix and
   given the id `file:<slug>`. (This survives metadata-stripping pipelines,
   at the cost of the descriptive fields.)
4. Files that end up unpaired are reported to the user and not imported.
5. Cards whose `id` already exists in the deck are skipped as duplicates.

## Generating cards

Any tool that can write a PNG text chunk can produce Janus cards. With
Python + Pillow:

```python
import json
from PIL import Image
from PIL.PngImagePlugin import PngInfo

meta = {"id": "zh-ming-tian-2026-12-31", "side": "front", "word": "明天",
        "pinyin": "míngtiān", "meaning": "tomorrow",
        "components": [{"char": "明", "pinyin": "míng", "meaning": "bright"},
                       {"char": "天", "pinyin": "tiān", "meaning": "day"}]}
info = PngInfo()
info.add_text("flummi-card", json.dumps(meta, ensure_ascii=False))
Image.open("front.png").save("ming-tian-front.png", pnginfo=info)
```

Note: Pillow writes `tEXt` for Latin-1 text and `iTXt` (UTF-8) otherwise;
the importer reads both. Compressed `zTXt` chunks are not supported.
