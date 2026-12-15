#!/usr/bin/env python3
"""Generate per-word voice-over MP3s with Microsoft Edge TTS.

Reads the vocabulary from data/new_words.txt, then writes one MP3 per
word to assets/voice/<slug>.mp3 where slug = word.lower().replace(' ', '_')
— the same slug WordCatalog uses for its picture files.

Usage (Python >= 3.10):
    python3 -m venv .venv-voice
    .venv-voice/bin/pip install --index-url https://pypi.org/simple edge-tts
    .venv-voice/bin/python tools/generate_voice.py [--force] [--limit N]

Existing non-empty files are skipped unless --force is given.
"""
import argparse
import asyncio
import csv
import re
import sys
from pathlib import Path

import edge_tts

ROOT = Path(__file__).resolve().parent.parent
VOICE = "id-ID-GadisNeural"
RATE = "-10%"  # a touch slower, clearer for early readers
CONCURRENCY = 6


def load_words() -> list[tuple[str, str]]:
    """Return [(slug, word)] from data/new_words.txt, in file order."""
    seen: dict[str, str] = {}

    csv_path = ROOT / "data" / "new_words.txt"
    with csv_path.open(newline="", encoding="utf-8") as f:
        for row in csv.DictReader(f):
            word = row["word"].strip()
            seen.setdefault(word.lower().replace(" ", "_"), word)

    return list(seen.items())


async def generate_one(sem: asyncio.Semaphore, slug: str, word: str, out_dir: Path, force: bool) -> str:
    path = out_dir / f"{slug}.mp3"
    if not force and path.exists() and path.stat().st_size > 1024:
        return "skip"
    async with sem:
        for attempt in range(3):
            try:
                communicate = edge_tts.Communicate(word, VOICE, rate=RATE)
                await communicate.save(str(path))
                if path.exists() and path.stat().st_size > 512:
                    return "ok"
            except Exception as exc:  # noqa: BLE001 - retry then report
                print(f"  retry {attempt + 1} for {slug}: {exc}", file=sys.stderr)
                await asyncio.sleep(1.5 * (attempt + 1))
        return "fail"


async def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--force", action="store_true", help="regenerate existing files")
    parser.add_argument("--limit", type=int, default=0, help="only generate the first N words")
    args = parser.parse_args()

    words = load_words()
    if args.limit:
        words = words[: args.limit]
    out_dir = ROOT / "assets" / "voice"
    out_dir.mkdir(parents=True, exist_ok=True)
    print(f"{len(words)} words -> {out_dir} (voice={VOICE}, rate={RATE})")

    sem = asyncio.Semaphore(CONCURRENCY)
    tasks = [generate_one(sem, slug, word, out_dir, args.force) for slug, word in words]
    results = await asyncio.gather(*tasks)

    ok = results.count("ok")
    skipped = results.count("skip")
    failed = [words[i][0] for i, r in enumerate(results) if r == "fail"]
    print(f"done: {ok} generated, {skipped} skipped, {len(failed)} failed")
    if failed:
        print("FAILED:", ", ".join(failed))
        return 1
    total_bytes = sum(p.stat().st_size for p in out_dir.glob("*.mp3"))
    print(f"assets/voice total: {total_bytes / 1_000_000:.1f} MB")
    return 0


if __name__ == "__main__":
    raise SystemExit(asyncio.run(main()))
