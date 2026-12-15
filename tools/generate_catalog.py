#!/usr/bin/env python3
"""Embed the word list into data/word_catalog.gd as a GDScript array.

Source of truth is data/new_words.txt (CSV columns:
sheet,row,col,word,syllables). The runtime catalog intentionally
does NOT read that file at startup: Godot exports drop raw text
files (a .csv is imported as translations and stripped, a .txt
has no importer and is skipped), which left exported Android
builds with an empty word pool. Embedding the words in code
works identically in the editor and in every export.

Usage:
    python3 tools/generate_catalog.py

Rewrites the block between the BEGIN/END GENERATED WORDS markers
in data/word_catalog.gd. Idempotent.
"""
import csv
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "data" / "new_words.txt"
DST = ROOT / "data" / "word_catalog.gd"
BEGIN = "# BEGIN GENERATED WORDS (tools/generate_catalog.py)"
END = "# END GENERATED WORDS"

def main() -> int:
    rows = []
    with SRC.open(newline="", encoding="utf-8") as f:
        for row in csv.DictReader(f):
            rows.append((row["word"].strip(), row["syllables"].strip()))
    if not rows:
        print("no words found in", SRC, file=sys.stderr)
        return 1

    lines = []
    for i in range(0, len(rows), 3):
        chunk = rows[i : i + 3]
        parts = ", ".join(
            "[%s, %s]" % (json.dumps(w, ensure_ascii=True), json.dumps(s, ensure_ascii=True))
            for w, s in chunk
        )
        lines.append("\t" + parts + ",")
    block = "const _RAW_WORDS: Array = [\n" + "\n".join(lines) + "\n]"

    text = DST.read_text(encoding="utf-8")
    start = text.index(BEGIN) + len(BEGIN)
    end = text.index(END)
    new_text = text[:start] + "\n" + block + "\n" + text[end:]
    DST.write_text(new_text, encoding="utf-8")
    print("embedded %d words into %s" % (len(rows), DST))
    return 0

if __name__ == "__main__":
    raise SystemExit(main())
