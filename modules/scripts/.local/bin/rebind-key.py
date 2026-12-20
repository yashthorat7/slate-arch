#!/usr/bin/env python3
"""Safely update a literal hl.bind(...) shortcut in ~/workstation/modules/hypr/.config/hypr/binds.lua."""
import argparse
import json
import re
import subprocess
from pathlib import Path

BINDS_FILE = Path.home() / "workstation" / "modules" / "hypr" / ".config" / "hypr" / "binds.lua"
DOCS_FILE = Path.home() / "workstation" / "docs" / "KEYBINDS.md"


def format_lua_combo(modmask: int, key: str) -> str:
    parts = []
    if modmask & 64:
        parts.append('mod')
    if modmask & 1:
        parts.append('"SHIFT"')
    if modmask & 4:
        parts.append('"CTRL"')
    if modmask & 8:
        parts.append('"ALT"')
    if not parts:
        return f'"{key}"'
    head = " .. \" + \" .. ".join(parts)
    # Build clean idiomatic expression matching binds.lua style
    mods = []
    if modmask & 64:
        if modmask & 1:
            mods.append("SHIFT")
        if modmask & 4:
            mods.append("CTRL")
        if modmask & 8:
            mods.append("ALT")
        mods.append(key)
        return f'mod .. " + {" + ".join(mods)}"'
    else:
        mods_non_super = []
        if modmask & 1:
            mods_non_super.append("SHIFT")
        if modmask & 4:
            mods_non_super.append("CTRL")
        if modmask & 8:
            mods_non_super.append("ALT")
        mods_non_super.append(key)
        return f'"{" + ".join(mods_non_super)}"'


def sync_docs():
    try:
        out = subprocess.check_output(["hyprctl", "-j", "binds"], text=True)
        binds = json.loads(out)
        lines = []
        for b in binds:
            if b.get("mouse"):
                continue
            sm = f"[{b['submap']}] " if b.get("submap") else ""
            mm = b.get("modmask", 0)
            parts = []
            if mm & 64:
                parts.append("SUPER")
            if mm & 1:
                parts.append("SHIFT")
            if mm & 4:
                parts.append("CTRL")
            if mm & 8:
                parts.append("ALT")
            parts.append(b.get("key", ""))
            label = b.get("description") or f"{b.get('dispatcher', '')} {b.get('arg', '')}"
            lines.append(f"- {sm}{' + '.join(parts)}  →  {label}")
        DOCS_FILE.parent.mkdir(parents=True, exist_ok=True)
        DOCS_FILE.write_text("# Live Auto-Synced Keybinds\n\n" + "\n".join(lines) + "\n", encoding="utf-8")
    except Exception:
        pass


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--desc", required=True)
    parser.add_argument("--old-mod", type=int, required=True)
    parser.add_argument("--old-key", required=True)
    parser.add_argument("--new-mod", type=int, required=True)
    parser.add_argument("--new-key", required=True)
    parser.add_argument("--sync-only", action="store_true")
    args = parser.parse_args()

    if args.sync_only:
        sync_docs()
        print(json.dumps({"ok": True, "message": "Synced"}))
        return

    if not args.new_key:
        print(json.dumps({"ok": False, "message": "Invalid key"}))
        return

    if not BINDS_FILE.exists():
        print(json.dumps({"ok": False, "message": "binds.lua not found"}))
        return

    original = BINDS_FILE.read_text(encoding="utf-8")
    lines = original.splitlines(keepends=True)

    desc_esc = re.escape(args.desc)
    old_combo = format_lua_combo(args.old_mod, args.old_key)
    new_combo = format_lua_combo(args.new_mod, args.new_key)

    # Match exact literal hl.bind(<combo>, ..., { desc = "<desc>" })
    pattern = re.compile(
        r'^(\s*hl\.bind\(\s*)(' + re.escape(old_combo) + r')(\s*,.*desc\s*=\s*"' + desc_esc + r'".*\)\s*)$'
    )

    matched_idx = None
    for i, line in enumerate(lines):
        if pattern.match(line.rstrip("\r\n")):
            matched_idx = i
            break

    if matched_idx is None:
        # Fallback: check by unique desc literal (handles slight spacing/quoting diffs)
        desc_pat = re.compile(
            r'^(\s*hl\.bind\(\s*)(mod\s*\.\.\s*"[^"]+"|"[^"]+")(\s*,.*desc\s*=\s*"' + desc_esc + r'".*\)\s*)$'
        )
        candidates = [i for i, l in enumerate(lines) if desc_pat.match(l.rstrip("\r\n"))]
        if len(candidates) == 1:
            matched_idx = candidates[0]
            target_pat = desc_pat
        else:
            print(json.dumps({
                "ok": False,
                "message": "Dynamic bind (edit binds.lua)"
            }))
            return
    else:
        target_pat = pattern

    old_line = lines[matched_idx]
    newline = "\r\n" if old_line.endswith("\r\n") else ("\n" if old_line.endswith("\n") else "")
    stripped = old_line.rstrip("\r\n")
    m = target_pat.match(stripped)
    if not m:
        print(json.dumps({"ok": False, "message": "Could not match bind line"}))
        return

    # Preserve column alignment padding neatly
    old_arg = m.group(2)
    pad = max(0, len(old_arg) - len(new_combo))
    new_line = f"{m.group(1)}{new_combo}{m.group(3)}{newline}"
    # If there's whitespace before the comma that compensated, keep it simple and clean
    if pad > 0:
        comma_idx = new_line.find(",", len(m.group(1)) + len(new_combo))
        if comma_idx != -1:
            new_line = new_line[:comma_idx + 1] + (" " * pad) + new_line[comma_idx + 1:]

    lines[matched_idx] = new_line
    BINDS_FILE.write_text("".join(lines), encoding="utf-8")

    # Reload and verify zero config errors (auto-rollback on error)
    subprocess.run(["hyprctl", "reload"], capture_output=True, text=True)
    err_res = subprocess.run(["hyprctl", "configerrors"], capture_output=True, text=True)
    err_txt = (err_res.stdout or "").strip()
    if err_txt:
        BINDS_FILE.write_text(original, encoding="utf-8")
        subprocess.run(["hyprctl", "reload"], capture_output=True, text=True)
        print(json.dumps({"ok": False, "message": "Reload error — reverted"}))
        return

    sync_docs()
    print(json.dumps({"ok": True, "message": "Updated"}))


if __name__ == "__main__":
    main()
