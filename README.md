# Tongkat Kata

A reading game for kids. Three pictures appear on the left and three
words on the right — children connect each picture to its matching word
by drawing a magic trail with the witch's wand.

Built with **Godot Engine 4.7** (GDScript), following the patterns of
the `math-duel` project (autoload settings/audio, screens built from code).

## How to Play

- **Pictures on the left, words on the right** (3 pairs per round). The
  word order is always shuffled.
- **Drag the trail**: press a picture, drag the rainbow magic trail from
  the witch's wand, and release it on the matching word.
- **Or tap-tap**: tap a picture first, then tap its matching word. A
  dotted line from the wand shows which picture is selected.
- Correct: the rainbow trail locks in, the cards glow, stars burst, and
  the word is spoken aloud (if an Indonesian voice is available on the
  device).
- Wrong: the trail fades out gently, the little witch scratches her
  head, and after two misses on the same picture the correct word card
  pulses as a hint.
- The level rises every 2 rounds, and words do not repeat within a
  session until the level's deck runs out.
- Connect all 3 pairs to finish the round. No mistakes = 3 stars,
  1–2 mistakes = 2 stars, more = 1 star. Stars are saved between sessions.
- Press **Menu**/**Pause** (or `Esc`/`P`) to pause at any time.

## Levels & Progression

367 pictured words are arranged into 4 levels, from short everyday
words to long, specific vocabulary. The menu chooses the **starting
level**; the level then rises automatically every 2 rounds (up to
Level 4). Words are dealt from a shuffled deck without replacement,
so a word never repeats within a session until its level's deck runs
out (the last round's words are always held out of a reshuffle).

| Level | Contents | Words |
| --- | --- | --- |
| 1 — Dasar (Basic) | Short everyday words: `apel`, `bola`, `buku`, `susu`, `topi` | 163 |
| 2 — Menengah (Intermediate) | 3-syllable common words: `balon`, `gajah`, `kelinci`, `mobil` | 119 |
| 3 — Mahir (Advanced) | Longer / less common words: `stroberi`, `belalang`, `serigala`, `televisi`, `baterai` | 65 |
| 4 — Lanjutan (Expert) | Longest & most specific: `mikroskop`, `teleskop`, `termometer`, `papan selancar` | 20 |

Every word card also shows its syllable breakdown (`A-PEL`, `KU-CING`)
to help children sound the word out.

## Features

- 367 pictured vocabulary words across 4 levels, sliced from six
  sprite sheets (word icons in `assets/words/*.png`), plus 6 witch
  poses (`assets/char/*.png`).
- Animated witch poses: `idle`, `point` (wand aimed at the picture),
  `reach` (guiding the trail), `cast` (two-handed spell), `celebrate`
  (jump), `confused` (head scratch on a miss).
- Background music and sound effects synthesized in code (no audio
  files); word pronunciation via TTS when an `id_ID` voice exists.
- Settings saved automatically: reading level, music, sound, stars.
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

The five 10×10 vocabulary sheets (`sheet1.png`–`sheet5.png` in the
same folder) are sliced cell-by-cell by `tools/slice_all_sheets.gd`
for labelling. The curated labels and levels live in
`data/sheet_words.csv` (320 words; the remaining cells are duplicates
across sheets or unsuitable for early readers) and are cut into named
pictures by `tools/slice_words.gd`:

```bash
Godot --headless --path . --script res://tools/slice_words.gd
```

Output: `assets/words/<word>.png`, `assets/char/<pose>.png`, plus
contact-sheet previews in `assets/preview/` (including one contact
sheet per level). The full vocabulary lives in `data/word_catalog.gd`
+ `data/sheet_words.csv` (add a word = add a row + re-slice).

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
| `data/word_catalog.gd`, `data/sheet_words.csv` | 367 words in 4 levels, with syllables |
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
