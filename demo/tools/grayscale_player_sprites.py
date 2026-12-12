#!/usr/bin/env python3
"""Convert the demo's player sprites to grayscale while preserving alpha.

Run with: uv run --with pillow python demo/tools/grayscale_player_sprites.py
"""

from __future__ import annotations

import sys
from pathlib import Path

try:
    from PIL import Image, ImageOps
except ImportError:
    sys.exit(
        "Pillow is required. Run: uv run --with pillow python demo/tools/grayscale_player_sprites.py"
    )


DEMO_DIR = Path(__file__).resolve().parents[1]
SOURCE_DIR = DEMO_DIR / "assets" / "sprites" / "player"


def main() -> int:
    source = SOURCE_DIR.resolve()
    sprites = sorted(source.glob("*.png"))
    if not sprites:
        sys.exit(f"No player PNG sprites found in {source}.")
    for path in sprites:
        with Image.open(path) as original:
            rgba = original.convert("RGBA")
            gray = ImageOps.grayscale(rgba)
            converted = Image.merge("RGBA", (gray, gray, gray, rgba.getchannel("A")))
        converted.save(path)
    print(f"Converted {len(sprites)} sprites in {source}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
