#!/usr/bin/env python3
"""Convert Arena Fighter's player sprites to grayscale while preserving alpha.

Run with: uv run --with pillow python demo/tools/grayscale_player_sprites.py
"""

from __future__ import annotations

import argparse
import sys
from pathlib import Path

try:
    from PIL import Image, ImageOps
except ImportError:
    sys.exit(
        "Pillow is required. Run: uv run --with pillow python demo/tools/grayscale_player_sprites.py"
    )


GAME_DIR = Path(__file__).resolve().parents[1]
SOURCE_DIR = GAME_DIR / "assets" / "sprites" / "player"


def main() -> int:
    parser = argparse.ArgumentParser(
        description="Generate grayscale game assets with their original alpha."
    )
    parser.add_argument(
        "--weapons",
        action="store_true",
        help="Create separate grayscale weapon icons without modifying the originals.",
    )
    args = parser.parse_args()
    source = (GAME_DIR / "assets" / "weapons" if args.weapons else SOURCE_DIR).resolve()
    output = source / "grayscale" if args.weapons else source
    output.mkdir(parents=True, exist_ok=True)
    sprites = sorted(source.glob("*.png"))
    if not sprites:
        sys.exit(f"No player PNG sprites found in {source}.")
    for path in sprites:
        with Image.open(path) as original:
            rgba = original.convert("RGBA")
            gray = ImageOps.grayscale(rgba)
            converted = Image.merge("RGBA", (gray, gray, gray, rgba.getchannel("A")))
        converted.save(output / path.name)
    print(f"Converted {len(sprites)} sprites from {source} into {output}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
