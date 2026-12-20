"""Live Hyprland keybinds exporter -> docs/KEYBINDS.md."""
from __future__ import annotations

import json
import shutil
import subprocess
from collections import defaultdict
from pathlib import Path


def _format_mods(modmask: int) -> list[str]:
    parts: list[str] = []
    if modmask & 64:
        parts.append("SUPER")
    if modmask & 1:
        parts.append("SHIFT")
    if modmask & 4:
        parts.append("CTRL")
    if modmask & 8:
        parts.append("ALT")
    return parts


def render_keybinds_md(binds: list[dict]) -> str:
    groups: dict[str, list[dict]] = defaultdict(list)
    for b in binds:
        sm = (b.get("submap") or "").strip() or "Global"
        groups[sm].append(b)

    lines = [
        "# Keybindings & Shortcuts",
        "",
        "> Auto-synced from live `hyprctl -j binds` by `pull_from_system.py`.",
        "> Caps Lock is remapped via `keyd`: **Tap = `Esc`** · **Hold = `Ctrl`**.",
        "",
    ]

    order = ["Global"] + sorted(k for k in groups if k != "Global")
    for sm in order:
        items = groups[sm]
        lines.append(f"## {sm} ({len(items)} bindings)")
        lines.append("")
        lines.append("| Shortcut | Action | Dispatcher | Flags |")
        lines.append("| --- | --- | --- | --- |")
        for b in items:
            combo_parts = _format_mods(int(b.get("modmask", 0))) + [str(b.get("key", ""))]
            combo = " + ".join(p for p in combo_parts if p)
            desc = (b.get("description") or "").strip() or "—"
            dsp = str(b.get("dispatcher", ""))
            flags = []
            if b.get("repeat"):
                flags.append("repeat")
            if b.get("mouse"):
                flags.append("mouse")
            if b.get("locked"):
                flags.append("locked")
            flag_str = ", ".join(flags) if flags else "—"
            lines.append(f"| `{combo}` | {desc} | `{dsp}` | {flag_str} |")
        lines.append("")

    lines.extend(
        [
            "## Ghostty Terminal Shortcuts",
            "",
            "| Shortcut | Action |",
            "| --- | --- |",
            "| `Ctrl + C` | Smart copy (when selected) or SIGINT |",
            "| `Ctrl + V` / `Right-Click` | Paste from clipboard |",
            "| `Ctrl + Shift + T` / `W` | New tab / close surface |",
            "| `Ctrl + Shift + D` / `E` | Split right / split down |",
            "| `Alt + H/J/K/L` | Focus split left/down/up/right |",
            "| `Alt + Shift + H/J/K/L` | Resize split |",
            "| `Ctrl + Shift + Z` / `=` | Zoom / equalize splits |",
            "| `Ctrl + Shift + P` | Command palette |",
            "",
            "## Swayimg Image Viewer",
            "",
            "| Key | Action |",
            "| --- | --- |",
            "| `H` / `L` | Previous / next image |",
            "| `Q` / `Esc` | Quit |",
            "",
        ]
    )
    return "\n".join(lines)


def export_keybinds(out_path: Path, *, dry_run: bool = False) -> bool:
    if not shutil.which("hyprctl"):
        print("  [SKIP] hyprctl not installed; keeping existing docs/KEYBINDS.md")
        return False
    res = subprocess.run(["hyprctl", "-j", "binds"], capture_output=True, text=True)
    if res.returncode != 0 or not res.stdout.strip():
        print("  [SKIP] Hyprland not active; keeping existing docs/KEYBINDS.md")
        return False
    binds = json.loads(res.stdout)
    md = render_keybinds_md(binds)
    if out_path.exists() and out_path.read_text(encoding="utf-8") == md:
        return False
    print(f"  [{'DRY ' if dry_run else ''}UPDATE] docs/KEYBINDS.md ({len(binds)} live binds)")
    if not dry_run:
        out_path.parent.mkdir(parents=True, exist_ok=True)
        out_path.write_text(md, encoding="utf-8")
    return True
