#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Subset Noto Serif SC to the glyphs this app actually renders.

The full CJK variable font is ~25 MB, nearly all of it characters the Tao Te
Ching never uses. Cutting it down to the ~930 glyphs in `assets/content.json`
plus the app's own Chinese chrome leaves roughly 690 KB, with the `wght`
variation axis intact so weights still work at runtime.

Run this whenever the text in `assets/content.json` changes, or when a new
Chinese string is added to the UI (add it to UI_CHARS below first):

    pip install fonttools brotli
    curl -L -o /tmp/NotoSerifSC-VF.ttf \\
      https://github.com/notofonts/noto-cjk/raw/main/Serif/Variable/TTF/Subset/NotoSerifSC-VF.ttf
    python3 tools/subset_font.py /tmp/NotoSerifSC-VF.ttf
"""

import json
import os
import string
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CONTENT = os.path.join(ROOT, "assets", "content.json")
OUTPUT = os.path.join(ROOT, "assets", "fonts", "NotoSerifSC-Subset.ttf")

# Chinese the app renders as chrome rather than as content: the book's title,
# section names, chapter headings, and the numerals 一 … 八十一.
UI_CHARS = (
    "道德经章第零一二三四五六七八九十百"
    "·—…「」『』《》（）〈〉、，。；：！？“”‘’"
)


def wanted_chars() -> str:
    with open(CONTENT, encoding="utf-8") as handle:
        chapters = json.load(handle)["chapters"]

    chars = set()
    for chapter in chapters:
        chars.update(chapter["chinese_content"])
    chars.update(UI_CHARS)
    # Latin too, so a stray Western glyph in a Chinese run has something to
    # fall back to rather than rendering as tofu.
    chars.update(string.ascii_letters + string.digits + string.punctuation + " ")
    return "".join(sorted(chars))


def main() -> int:
    if len(sys.argv) != 2:
        print(__doc__)
        return 2

    source = sys.argv[1]
    chars = wanted_chars()
    print(f"subsetting {len(chars)} characters from {source}")

    subprocess.run(
        [
            sys.executable, "-m", "fontTools.subset", source,
            f"--text={chars}",
            f"--output-file={OUTPUT}",
            "--layout-features=*",
            "--glyph-names", "--symbol-cmap", "--legacy-cmap",
            "--notdef-glyph", "--notdef-outline", "--recommended-glyphs",
            "--name-IDs=*", "--name-legacy", "--no-hinting",
        ],
        check=True,
    )

    size = os.path.getsize(OUTPUT)
    print(f"wrote {OUTPUT} ({size / 1024:.0f} KB)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
