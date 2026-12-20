#!/usr/bin/env python3
"""
pull_from_system.py — Live PC & ~/workstation -> Repository Updater

Captures live system & workstation state into slate-arch/:
  - All Stow modules (configs, Quickshell, Hyprland, VS Code settings.json, etc.)
  - Theme engine (palette.toml, presets/, build.py, generators/)
  - Scripts, docs, and readable /etc + rEFInd system configs
  - Non-stowed app state (VS Code extensions/keybindings/snippets, GSettings, pavucontrol, xfconf)
  - Optional assets refresh (wallpapers, fonts, losslessly packed icon archives)
  - Live keybinds -> docs/KEYBINDS.md & exact versions -> manifests/versions.lock.txt
  - Secret scanner gate before optional git commit/push
"""
from __future__ import annotations

import argparse
import os
import shutil
import subprocess
import sys
from pathlib import Path

_REPO_ROOT = str(Path(__file__).resolve().parent.parent)
if _REPO_ROOT not in sys.path:
    sys.path.insert(0, _REPO_ROOT)

from sync.common import (
    HOME,
    REPO_ROOT,
    load_registry,
    print_summary,
    sync_file,
    sync_tree,
    workstation_dir,
)
from sync.keybinds import export_keybinds
from sync.packages import append_new_packages, check_manifest_drift, write_versions_lock
from sync.sanitize import scan_repo


def pull_vscode_extras(stats: dict[str, int], *, dry_run: bool) -> None:
    user_dir = HOME / ".config/Code/User"
    repo_vs = REPO_ROOT / "apps/vscode"

    # Pull non-symlinked settings.json edits safely back into canonical module path
    live_settings = user_dir / "settings.json"
    repo_settings = REPO_ROOT / "modules/vscode/.config/Code/User/settings.json"
    if live_settings.is_file() and not live_settings.is_symlink():
        sync_file(live_settings, repo_settings, dry_run=dry_run, stats=stats, label="modules/vscode/.../settings.json (unlinked live copy)")

    # Optional keybindings.json & snippets/
    kb = user_dir / "keybindings.json"
    if kb.is_file():
        sync_file(kb, repo_vs / "keybindings.json", dry_run=dry_run, stats=stats, label="apps/vscode/keybindings.json")
    snippets = user_dir / "snippets"
    if snippets.is_dir() and any(snippets.iterdir()):
        reg = load_registry()
        sync_tree(snippets, repo_vs / "snippets", reg, dry_run=dry_run, stats=stats, display_prefix="apps/vscode/snippets")

    if shutil.which("code"):
        for args, out_name in (
            (["code", "--list-extensions"], "extensions.txt"),
            (["code", "--list-extensions", "--show-versions"], "extensions.lock.txt"),
        ):
            res = subprocess.run(args, capture_output=True, text=True)
            lines = sorted(ln.strip() for ln in res.stdout.splitlines() if ln.strip() and not ln.startswith("Warning:"))
            content = "\n".join(lines) + ("\n" if lines else "")
            dest = repo_vs / out_name
            if dest.exists() and dest.read_text(encoding="utf-8") == content:
                stats["unchanged"] = stats.get("unchanged", 0) + 1
                continue
            print(f"  [{'DRY ' if dry_run else ''}UPDATE] apps/vscode/{out_name}")
            stats["updated" if dest.exists() else "created"] = stats.get("updated" if dest.exists() else "created", 0) + 1
            if not dry_run:
                dest.parent.mkdir(parents=True, exist_ok=True)
                dest.write_text(content, encoding="utf-8")


def pull_gsettings(reg: dict, stats: dict[str, int], *, dry_run: bool) -> None:
    if not shutil.which("gsettings"):
        stats["skipped"] = stats.get("skipped", 0) + 1
        print("  [SKIP] gsettings not installed")
        return
    schema = reg["gsettings"]["schema"]
    lines = []
    for key in reg["gsettings"]["keys"]:
        res = subprocess.run(["gsettings", "get", schema, key], capture_output=True, text=True)
        if res.returncode == 0:
            lines.append(f"{key}={res.stdout.strip()}")
    content = "\n".join(lines) + "\n"
    dest = REPO_ROOT / "apps/gsettings/interface.conf"
    if dest.exists() and dest.read_text(encoding="utf-8") == content:
        stats["unchanged"] = stats.get("unchanged", 0) + 1
        return
    print(f"  [{'DRY ' if dry_run else ''}UPDATE] apps/gsettings/interface.conf")
    stats["updated" if dest.exists() else "created"] = stats.get("updated" if dest.exists() else "created", 0) + 1
    if not dry_run:
        dest.parent.mkdir(parents=True, exist_ok=True)
        dest.write_text(content, encoding="utf-8")


def pull_assets(ws: Path, reg: dict, stats: dict[str, int], *, dry_run: bool, force_icons: bool) -> None:
    # Wallpapers + active marker
    ws_wall = ws / "assets/wallpapers"
    if ws_wall.is_dir():
        sync_tree(ws_wall, REPO_ROOT / "assets/wallpapers", reg, dry_run=dry_run, stats=stats, display_prefix="assets/wallpapers")
        cur_link = ws_wall / "current"
        if cur_link.is_symlink():
            active = os.readlink(cur_link) + "\n"
            marker = REPO_ROOT / "assets/wallpapers/active.txt"
            if not marker.exists() or marker.read_text(encoding="utf-8") != active:
                print(f"  [{'DRY ' if dry_run else ''}UPDATE] assets/wallpapers/active.txt ({active.strip()})")
                stats["updated" if marker.exists() else "created"] = stats.get("updated" if marker.exists() else "created", 0) + 1
                if not dry_run:
                    marker.write_text(active, encoding="utf-8")

    # Fonts
    ws_fonts = ws / "assets/fonts"
    if ws_fonts.is_dir():
        sync_tree(ws_fonts, REPO_ROOT / "assets/fonts", reg, dry_run=dry_run, stats=stats, display_prefix="assets/fonts")

    # Icon & cursor archives (only repack when --assets passed or archive missing)
    ws_icons = ws / "assets/icons"
    if ws_icons.is_dir():
        def_idx = ws_icons / "default/index.theme"
        if def_idx.is_file():
            sync_file(def_idx, REPO_ROOT / "assets/icons/default/index.theme", dry_run=dry_run, stats=stats, label="assets/icons/default/index.theme")
        for name in reg["assets"]["icon_archives"]:
            src_dir = ws_icons / name
            arc = REPO_ROOT / "assets/icons" / f"{name}.tar.zst"
            if src_dir.is_dir() and (force_icons or not arc.exists()):
                print(f"  [{'DRY ' if dry_run else ''}PACK] assets/icons/{name}.tar.zst")
                if not dry_run:
                    arc.parent.mkdir(parents=True, exist_ok=True)
                    subprocess.run(["tar", "-C", str(ws_icons), "--zstd", "-cf", str(arc), name], check=True)
                stats["updated" if arc.exists() else "created"] = stats.get("updated" if arc.exists() else "created", 0) + 1


def git_commit_and_push(msg: str, do_push: bool) -> None:
    if not (REPO_ROOT / ".git").exists():
        print("\n[SKIP] Repository has no .git directory yet; run `git init` first.")
        return
    subprocess.run(["git", "add", "-A"], cwd=REPO_ROOT, check=True)
    status = subprocess.run(["git", "status", "--short"], cwd=REPO_ROOT, capture_output=True, text=True).stdout.strip()
    if not status:
        print("\n[OK] Working tree clean; nothing to commit.")
        return
    print("\n=== Staged Changes ===")
    print(status)
    subprocess.run(["git", "commit", "-m", msg], cwd=REPO_ROOT, check=True)
    if do_push:
        subprocess.run(["git", "push"], cwd=REPO_ROOT, check=True)
        print("[OK] Pushed to remote.")


def main() -> int:
    parser = argparse.ArgumentParser(description="Pull live PC & ~/workstation state into this repository.")
    parser.add_argument("--dry-run", action="store_true", help="Preview changes without writing files.")
    parser.add_argument("--assets", action="store_true", help="Also repack icon/cursor .tar.zst archives.")
    parser.add_argument("--update-manifests", action="store_true", help="Append newly installed live packages to manifests/.")
    parser.add_argument("--skip-system", action="store_true", help="Skip reading /etc and /boot files.")
    parser.add_argument("--skip-keybinds", action="store_true", help="Skip exporting live hyprctl keybinds.")
    parser.add_argument("--skip-lock", action="store_true", help="Skip refreshing manifests/versions.lock.txt.")
    parser.add_argument("--git-diff", action="store_true", help="Show git status & diff summary after pulling.")
    parser.add_argument("--commit", nargs="?", const="sync: update workstation state from live system", help="Commit changes after passing secret scan.")
    parser.add_argument("--push", action="store_true", help="Push after committing (implies --commit if omitted).")
    args = parser.parse_args()

    reg = load_registry()
    ws = workstation_dir(reg)
    stats: dict[str, int] = {}

    print(f"=== pull_from_system.py {'(DRY RUN)' if args.dry_run else ''} ===")
    print(f"Source : {ws} + live OS")
    print(f"Target : {REPO_ROOT}\n")

    # 1. Core trees from ~/workstation/
    if ws.is_dir():
        print("[1/7] Syncing modules, theme, scripts, docs & system from ~/workstation/...")
        for folder in ("modules", "theme", "scripts"):
            sync_tree(ws / folder, REPO_ROOT / folder, reg, dry_run=args.dry_run, stats=stats, display_prefix=folder)
        if (ws / "docs").is_dir():
            for doc in sorted((ws / "docs").iterdir()):
                if doc.is_file() and doc.name != "KEYBINDS.md":
                    sync_file(doc, REPO_ROOT / "docs" / doc.name, dry_run=args.dry_run, stats=stats, label=f"docs/{doc.name}")
        if (ws / "system/refind-minimal-black").is_dir():
            sync_tree(ws / "system/refind-minimal-black", REPO_ROOT / "system/refind-minimal-black", reg, dry_run=args.dry_run, stats=stats, display_prefix="system/refind-minimal-black")
        if (ws / "system/apply-boot-refind.sh").is_file():
            sync_file(ws / "system/apply-boot-refind.sh", REPO_ROOT / "system/apply-boot-refind.sh", dry_run=args.dry_run, stats=stats, label="system/apply-boot-refind.sh")
    else:
        print(f"[WARN] {ws} does not exist; skipping ~/workstation/ copy.")

    # 2. Live copied user files (xfconf XML, pavucontrol.ini)
    print("[2/7] Pulling live non-stowed user configs...")
    for repo_rel, home_rel in reg["copied_user_files"]["files"]:
        live = HOME / home_rel
        if live.is_file():
            sync_file(live, REPO_ROOT / repo_rel, dry_run=args.dry_run, stats=stats, label=repo_rel)
        else:
            stats["skipped"] = stats.get("skipped", 0) + 1

    # 3. VS Code & GSettings
    print("[3/7] Pulling VS Code extensions/extras & GSettings...")
    pull_vscode_extras(stats, dry_run=args.dry_run)
    pull_gsettings(reg, stats, dry_run=args.dry_run)

    # 4. Live /etc system configs (only readable without sudo)
    if not args.skip_system:
        print("[4/7] Pulling readable /etc system configs...")
        for repo_rel, live_abs in reg["system_files"]["files"]:
            lp = Path(live_abs)
            if lp.is_file() and os.access(lp, os.R_OK):
                sync_file(lp, REPO_ROOT / repo_rel, dry_run=args.dry_run, stats=stats, label=repo_rel)
            else:
                stats["skipped"] = stats.get("skipped", 0) + 1
                print(f"  [SKIP] Unreadable or missing: {live_abs}")
    else:
        print("[4/7] Skipping /etc system configs (--skip-system).")

    # 5. Assets (wallpapers, fonts, optional icon archive repack)
    print("[5/7] Checking wallpapers, fonts & icon archives...")
    pull_assets(ws, reg, stats, dry_run=args.dry_run, force_icons=args.assets)

    # 6. Keybinds & package manifests/lock
    print("[6/7] Checking live keybinds, package drift & version lock...")
    if not args.skip_keybinds:
        export_keybinds(REPO_ROOT / "docs/KEYBINDS.md", dry_run=args.dry_run)
    extra_off, extra_aur, missing = check_manifest_drift(REPO_ROOT, reg)
    if extra_off or extra_aur:
        print(f"  [DRIFT] Newly installed official: {', '.join(extra_off) or 'none'}")
        print(f"  [DRIFT] Newly installed AUR     : {', '.join(extra_aur) or 'none'}")
        if args.update_manifests:
            append_new_packages(REPO_ROOT, extra_off, extra_aur, dry_run=args.dry_run)
        else:
            print("          (Re-run with --update-manifests to append them.)")
    if missing:
        print(f"  [INFO] In manifests but not explicitly installed: {', '.join(missing)}")
    if not args.skip_lock:
        write_versions_lock(REPO_ROOT / "manifests/versions.lock.txt", dry_run=args.dry_run)

    # 7. Secret sanitization scan
    print("[7/7] Running secret sanitization scan...")
    findings = scan_repo(REPO_ROOT, reg)
    if findings:
        print("\n[BLOCKED] Potential secrets detected:")
        for f in findings:
            print(f"  - {f}")
        print_summary("PULL SUMMARY (BLOCKED)", stats)
        return 2
    print("  [OK] Zero secrets or blocked files found.")

    print_summary("PULL SUMMARY", stats)

    if args.git_diff and (REPO_ROOT / ".git").exists():
        print("\n=== git status --short ===")
        subprocess.run(["git", "status", "--short"], cwd=REPO_ROOT)
        subprocess.run(["git", "diff", "--stat"], cwd=REPO_ROOT)

    if (args.commit is not None or args.push) and not args.dry_run:
        msg = args.commit if args.commit is not None else "sync: update workstation state from live system"
        git_commit_and_push(msg, do_push=args.push)

    return 0


if __name__ == "__main__":
    sys.exit(main())
