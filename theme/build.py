#!/usr/bin/env python3
"""Modular Theme Compiler — reads theme/palette.toml and emits every synced target."""
from __future__ import annotations

import argparse
from pathlib import Path

from generators import ALL_GENERATORS
from generators._helpers import PALETTE_FILE, ROOT, Writer, load_palette


def main() -> None:
    parser = argparse.ArgumentParser(description="Compile workstation design tokens.")
    parser.add_argument(
        "--palette",
        type=Path,
        default=PALETTE_FILE,
        help="Path to palette TOML file (defaults to theme/palette.toml).",
    )
    parser.add_argument(
        "--only",
        choices=[name for name, _ in ALL_GENERATORS],
        action="append",
        help="Compile only selected generator module(s).",
    )
    args = parser.parse_args()

    palette = load_palette(args.palette)
    selected = set(args.only) if args.only else None
    out = Writer(ROOT)

    print(
        f"Compiling {args.palette.name} "
        f"(active={palette['meta'].get('name', 'custom')})..."
    )
    for name, fn in ALL_GENERATORS:
        if selected is None or name in selected:
            fn(palette, out)

    print(f"Done! {out.count} theme target files compiled cleanly.")


if __name__ == "__main__":
    main()
