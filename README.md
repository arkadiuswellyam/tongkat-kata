# Tongkat Kata

A reading game for kids. Five pictures appear on the left and five
words on the right — children connect each picture to its matching word
by drawing a magic trail with the witch's wand.

Built with **Godot Engine 4.7** (GDScript), following the patterns of
the `math-duel` project (autoload settings/audio, screens built from code).

## How to Play

- **Pictures on the left, words on the right** (5 pairs per round). The
  word order is always shuffled.
- **Drag the trail**: press a picture, drag the rainbow magic trail from
  the witch's wand, and release it on the matching word.
- **Or tap-tap**: tap a picture first, then tap its matching word. A
  dotted line from the wand shows which picture is selected.
- Correct: the rainbow trail locks in, the cards glow, stars burst, and
  the word is spoken aloud by the pre-recorded voice-over.
- Wrong: the trail fades out gently, the little witch scratches her
  head, and after two misses on the same picture the correct word card
  pulses as a hint.
- The level rises every 4 rounds, and words do not repeat within a
  session until the level's deck runs out.
- Connect all 5 pairs to finish the round. No mistakes = 3 stars,
  1–2 mistakes = 2 stars, more = 1 star. Stars are saved between sessions.
- Press **Menu**/**Pause** (or `Esc`/`P`) to pause at any time.

## Levels & Progression

277 pictured words are arranged into 3 levels following a phonics
progression — basic sounds first, then final consonants, then merged
digraph sounds (`ng`/`ny`) and longer words. The menu chooses the
**starting level**; the level then rises automatically every 4 rounds
(up to Level 3). Words are dealt from a shuffled deck without
replacement, so a word never repeats within a session until its
level's deck runs out (the last round's words are always held out of
a reshuffle). Each word's level is computed from the word itself
(see `WordCatalog.level_for`): containing `ng`/`ny` → Level 3;
otherwise a final consonant → Level 2; vowel-final words with 4+
syllables → Level 3; the rest → Level 1.

| Level | Focus | Words |
| --- | --- | --- |
| 1 — Bunyi dasar | Open syllables only, word ends in a vowel: `baju`, `bola`, `kopi`, `susu`, `topi` | 108 |
| 2 — Huruf akhir | Trains a final consonant (konsonan mati): `anak`, `apel`, `ikan`, `daun`, `kertas` | 112 |
| 3 — Gabungan bunyi | Digraphs `ng`/`ny` plus longer words for stamina: `kucing`, `gunung`, `pisang`, `nyamuk`, `kereta api` | 57 |

Every word card also shows its syllable breakdown (`A-PEL`, `KU-CING`)
to help children sound the word out.

## Features

- 277 pictured vocabulary words across 3 phonics levels, sliced from
  three 10×10 sprite sheets (word icons in `assets/words/*.png`),
  plus 6 witch poses (`assets/char/*.png`).
- Animated witch poses: `idle`, `point` (wand aimed at the picture),
  `reach` (guiding the trail), `cast` (two-handed spell), `celebrate`
  (jump), `confused` (head scratch on a miss).
- Background music and sound effects synthesized in code; word
  pronunciation by pre-recorded MP3 voice-over (`assets/voice/*.mp3`,
  generated with Edge TTS by `tools/generate_voice.py`), with OS TTS
  in Indonesian as fallback when a file is missing.
- Settings saved automatically: reading level, music, sound, stars.
- Skin shop (**Ganti Baju**): 13 full-character skins (the default
  witch plus 12 costume sheets), each with all 6 poses sliced into
  `assets/skins/`; locked skins are bought with stars earned in
  rounds (a short Ya/Batal popup confirms the cost and the stars that
  will remain) and stay unlocked forever.
- Fullscreen presentation on any screen (landscape, 1280×720 design size).

## Running in the Editor

1. Install [Godot 4.7](https://godotengine.org/download/).
2. Open `project.godot`, press **Run (F5)**.

Play with mouse or touch. No extra dependencies.

## Assets & Re-slicing the Sprite Sheets

Originals live in `assets/source/` (`icons_sheet.png` 10×5,
`character_sheet.png`). The slices are produced by
`tools/slice_sheets.gd`:

```bash
Godot --headless --path . --script res://tools/slice_sheets.gd -- \
  --icons res://assets/source/icons_sheet.png \
  --chars res://assets/source/character_sheet.png \
  --out res://assets
```

The three current 10×10 vocabulary sheets (`new_sheet1.png`–`new_sheet3.png`
in the same folder) are sliced cell-by-cell by
`tools/slice_new_sheets.gd` for labelling. The curated labels live in
`data/new_words.txt` (277 words; the remaining cells are duplicates
across sheets or unsuitable for early readers) and are cut into named
pictures by `tools/slice_words.gd`:

```bash
Godot --headless --path . --script res://tools/slice_words.gd -- \
  --csv res://data/new_words.txt \
  --outdir res://assets/words \
  --sheet-prefix new_sheet \
  --contact-prefix newwords
```

Skin sheets (`assets/source/skins/<skin_id>.png`, one row of the
6 poses) are sliced by `tools/slice_skins.gd` into
`assets/skins/<skin_id>/<pose>.png`; names, star prices, and
per-skin pose calibration (wand tip / feet / center overrides)
live in `data/skin_catalog.gd` (check composites with
`tools/preview_skins.gd`).

Output: `assets/words/<word>.png`, `assets/char/<pose>.png`, plus
contact-sheet previews in `assets/preview/` (including one contact
sheet per source sheet). The full vocabulary lives in
`data/word_catalog.gd` + `data/new_words.txt` (add a word = add a
row, run `tools/generate_catalog.py` to embed it into the catalog
— raw text files are not packed into exports — then re-slice). The older sheets (`sheet1.png`–`sheet5.png`) are
kept in `assets/source/` for reference only.

## Automated Smoke Test

```bash
# Logic only (headless): selects pictures, makes a wrong try, performs
# a real drag via synthetic input events, then finishes the round.
Godot --headless --path . -- --autotest

# Plus menu / selected / drag / round-complete screenshots (shot_*.png)
Godot --path . -- --autotest --screenshot
```

## Build

Presets live in `export_presets.cfg` (Android arm64 + iOS), following
the `math-duel` project:

```bash
Godot --headless --path . --export-debug "Android" TongkatKata.apk
Godot --headless --path . --export-debug "iOS" TongkatKata-iOS
```

Android requires the Android SDK and a debug keystore. iOS produces an
Xcode project; the `.ipa` needs signing in Xcode, like `math-duel`.

## Project Structure

| Path | Contents |
| --- | --- |
| `main_game.tscn` / `main_game.gd` | Root scene & composition (menu ↔ game ↔ pause navigation, autotest) |
| `autoloads/` | `GameSettings` (saved choices), `AudioManager` (SFX/music/TTS) |
| `data/word_catalog.gd`, `data/new_words.txt` | 277 words in 3 phonics levels, with syllables |
| `scenes/game_screen.gd` | Core gameplay: cards, drag/tap, magic trails, rounds |
| `scenes/menu_screen.gd` | Main menu & how-to-play |
| `scenes/pause_screen.gd` | Pause overlay |
| `systems/character_actor.gd` | The witch: poses, wand, particles |
| `systems/trail_drawer.gd` | Magic-trail drawing layer |
| `ui/ui_theme.gd`, `ui/star_display.gd` | Widget factory & star display |
| `assets/words/`, `assets/char/` | Sliced word icons & character poses |
| `assets/background_tk.jpg` | Garden-library background |
| `tools/slice_sheets.gd`, `tools/slice_all_sheets.gd`, `tools/slice_words.gd` | Sprite-sheet slicers |

## License

Not decided yet. Copyright remains with the repository owner.
