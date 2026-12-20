"""Package manifest drift checker & pinned version lockfile generator."""
from __future__ import annotations

import datetime as dt
import shutil
import subprocess
from pathlib import Path
from typing import Any


def _cmd_out(cmd: list[str]) -> str:
    if not shutil.which(cmd[0]):
        return "not installed"
    res = subprocess.run(cmd, capture_output=True, text=True)
    lines = [ln for ln in (res.stdout or res.stderr).splitlines() if ln.strip() and not ln.startswith("Warning:")]
    return lines[0].strip() if lines else "unknown"


def _read_lines(path: Path) -> set[str]:
    if not path.exists():
        return set()
    return {
        ln.strip()
        for ln in path.read_text(encoding="utf-8").splitlines()
        if ln.strip() and not ln.strip().startswith("#")
    }


def check_manifest_drift(repo_root: Path, reg: dict[str, Any]) -> tuple[list[str], list[str], list[str]]:
    """Return (extra_official_live, extra_aur_live, missing_in_live)."""
    if not shutil.which("pacman"):
        return [], [], []
    live_off = set(_lines_of(["pacman", "-Qqen"]))
    live_aur = set(_lines_of(["pacman", "-Qqem"]))
    live_all = live_off | live_aur

    man_off: set[str] = set()
    for name in reg["manifests"]["official"]:
        man_off |= _read_lines(repo_root / "manifests" / name)
    man_aur: set[str] = set()
    for name in reg["manifests"]["aur"]:
        man_aur |= _read_lines(repo_root / "manifests" / name)
    man_all = man_off | man_aur

    return sorted(live_off - man_off), sorted(live_aur - man_aur), sorted(man_all - live_all)


def _lines_of(cmd: list[str]) -> list[str]:
    res = subprocess.run(cmd, capture_output=True, text=True)
    return [ln.strip() for ln in res.stdout.splitlines() if ln.strip()]


def _read_header(path: Path) -> list[str]:
    if not path.exists():
        return []
    header: list[str] = []
    for ln in path.read_text(encoding="utf-8").splitlines():
        if ln.strip().startswith("#"):
            header.append(ln)
        elif not ln.strip():
            break
        else:
            break
    return header


def append_new_packages(
    repo_root: Path,
    extra_off: list[str],
    extra_aur: list[str],
    *,
    dry_run: bool = False,
) -> None:
    if extra_off:
        p = repo_root / "manifests" / "dev.txt"
        print(f"  [{'DRY ' if dry_run else ''}UPDATE] manifests/dev.txt (+{len(extra_off)}: {', '.join(extra_off)})")
        if not dry_run:
            header = _read_header(p)
            merged = sorted(_read_lines(p) | set(extra_off))
            lines = (header + [""] if header else []) + merged
            p.write_text("\n".join(lines) + "\n", encoding="utf-8")
    if extra_aur:
        p = repo_root / "manifests" / "aur.txt"
        print(f"  [{'DRY ' if dry_run else ''}UPDATE] manifests/aur.txt (+{len(extra_aur)}: {', '.join(extra_aur)})")
        if not dry_run:
            header = _read_header(p)
            merged = sorted(_read_lines(p) | set(extra_aur))
            lines = (header + [""] if header else []) + merged
            p.write_text("\n".join(lines) + "\n", encoding="utf-8")


def write_versions_lock(out_path: Path, *, dry_run: bool = False) -> None:
    if not shutil.which("pacman"):
        print("  [SKIP] pacman not found; skipping versions.lock.txt")
        return
    stamp = dt.datetime.now().strftime("%Y-%m-%d %H:%M:%S %Z").strip()
    total_pkgs = len(_lines_of(["pacman", "-Q"]))
    qen = _lines_of(["pacman", "-Qen"])
    qem = _lines_of(["pacman", "-Qem"])
    orphans = len(_lines_of(["pacman", "-Qdtq"]))
    vscode_exts = [
        ln for ln in _lines_of(["code", "--list-extensions", "--show-versions"])
        if not ln.startswith("Warning:")
    ] if shutil.which("code") else []

    lines = [
        "# Workstation Exact Version Snapshot (Reference Lockfile)",
        f"# Generated: {stamp}",
        "# Note: manifests/*.txt stay unpinned for always-latest installs.",
        "",
        "## System & Kernel",
        f"kernel: {_cmd_out(['uname', '-r'])}",
        f"total_packages: {total_pkgs}",
        f"explicit_official: {len(qen)}",
        f"explicit_aur: {len(qem)}",
        f"orphans: {orphans}",
        "",
        "## Explicit Official Repo Packages (pacman -Qen)",
        *qen,
        "",
        "## Foreign / AUR Packages (pacman -Qem)",
        *qem,
        "",
        "## External Tools & Runtimes",
        f"owlmic: {_cmd_out([str(Path.home() / '.local/bin/owlmic'), '--version'])}",
        f"wayland-wheeltani: {_cmd_out([str(Path.home() / '.cargo/bin/wayland-wheeltani'), '--version'])}",
        f"rustc: {_cmd_out(['rustc', '--version'])}",
        f"cargo: {_cmd_out(['cargo', '--version'])}",
        f"python3: {_cmd_out(['python3', '--version'])}",
        f"node: {_cmd_out(['node', '--version'])}",
        f"pnpm: {_cmd_out(['pnpm', '--version'])}",
        f"java: {_cmd_out(['java', '-version'])}",
        f"nvim: {_cmd_out(['nvim', '--version'])}",
        f"hyprland: {_cmd_out(['hyprctl', 'version'])}",
        f"quickshell: {_cmd_out(['quickshell', '--version'])}",
        f"ghostty: {_cmd_out(['ghostty', '--version'])}",
        f"fuzzel: {_cmd_out(['fuzzel', '--version'])}",
        f"stow: {_cmd_out(['stow', '--version'])}",
        f"ffmpeg: {_cmd_out(['ffmpeg', '-version'])}",
        f"satty: {_cmd_out(['satty', '--version'])}",
        f"wl-copy: {_cmd_out(['wl-copy', '--version'])}",
        "",
        "## VS Code Extensions",
        *sorted(vscode_exts),
        "",
        "## Icon & Cursor Themes",
        "cursor: Bibata-Original-Ice v2.0.6",
        "icons: Colloid-Nord-Dark",
        "",
    ]
    content = "\n".join(lines)
    # Compare ignoring timestamp line so dry-runs stay clean
    if out_path.exists():
        old_no_ts = [ln for ln in out_path.read_text(encoding="utf-8").splitlines() if not ln.startswith("# Generated:")]
        new_no_ts = [ln for ln in content.splitlines() if not ln.startswith("# Generated:")]
        if old_no_ts == new_no_ts:
            return
    print(f"  [{'DRY ' if dry_run else ''}UPDATE] manifests/versions.lock.txt")
    if not dry_run:
        out_path.write_text(content, encoding="utf-8")
