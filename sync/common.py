"""Shared utilities for two-way workstation <-> repository synchronization."""
from __future__ import annotations

import datetime as dt
import fnmatch
import os
import shutil
import subprocess
import tomllib
from pathlib import Path
from typing import Any

REPO_ROOT = Path(__file__).resolve().parent.parent
HOME = Path.home()
REGISTRY_PATH = REPO_ROOT / "sync" / "registry.toml"


def load_registry() -> dict[str, Any]:
    with open(REGISTRY_PATH, "rb") as f:
        return tomllib.load(f)


def workstation_dir(reg: dict[str, Any]) -> Path:
    return Path(os.path.expanduser(reg["paths"]["workstation_dir"]))


def backup_dir(reg: dict[str, Any], prefix: str) -> Path:
    stamp = dt.datetime.now().strftime("%Y%m%d-%H%M%S")
    root = Path(os.path.expanduser(reg["paths"]["backup_root"]))
    return root / f"{prefix}-{stamp}"


def assert_not_protected(path: Path, reg: dict[str, Any]) -> None:
    resolved = str(path.resolve())
    for root in reg["security"]["protected_roots"]:
        if resolved == root or resolved.startswith(root + "/"):
            raise RuntimeError(f"Refusing to modify protected storage path: {resolved}")


def should_ignore(name: str, ignore_globs: list[str], blocked: list[str]) -> bool:
    if name in blocked:
        return True
    return any(fnmatch.fnmatch(name, pat) for pat in ignore_globs)


def files_equal(a: Path, b: Path) -> bool:
    if not a.is_file() or not b.is_file():
        return False
    if a.stat().st_size != b.stat().st_size:
        return False
    with open(a, "rb") as fa, open(b, "rb") as fb:
        while True:
            ca = fa.read(65536)
            cb = fb.read(65536)
            if ca != cb:
                return False
            if not ca:
                return True


def backup_file(target: Path, bak_root: Path, dry_run: bool) -> None:
    if not (target.exists() or target.is_symlink()):
        return
    try:
        rel = target.relative_to(HOME)
    except ValueError:
        rel = Path(str(target).lstrip("/"))
    dest = bak_root / rel
    if dry_run:
        return
    dest.parent.mkdir(parents=True, exist_ok=True)
    if target.is_symlink():
        if dest.exists() or dest.is_symlink():
            dest.unlink()
        os.symlink(os.readlink(target), dest)
    elif target.is_file():
        shutil.copy2(target, dest)


def sync_file(
    src: Path,
    dst: Path,
    *,
    dry_run: bool = False,
    bak_root: Path | None = None,
    stats: dict[str, int] | None = None,
    label: str = "",
) -> bool:
    """Copy src -> dst only if content differs. Returns True if changed."""
    if not src.exists():
        return False
    if dst.is_symlink() and not dry_run:
        # Never follow/overwrite an existing symlink target by surprise
        dst.unlink()
    if dst.exists() and files_equal(src, dst):
        if stats is not None:
            stats["unchanged"] = stats.get("unchanged", 0) + 1
        return False
    tag = label or str(dst)
    action = "UPDATE" if dst.exists() else "CREATE"
    print(f"  [{'DRY ' if dry_run else ''}{action}] {tag}")
    if stats is not None:
        stats["updated" if dst.exists() else "created"] = (
            stats.get("updated" if dst.exists() else "created", 0) + 1
        )
    if dry_run:
        return True
    if bak_root is not None and dst.exists():
        backup_file(dst, bak_root, dry_run=False)
    dst.parent.mkdir(parents=True, exist_ok=True)
    shutil.copy2(src, dst)
    return True


def sync_tree(
    src_dir: Path,
    dst_dir: Path,
    reg: dict[str, Any],
    *,
    dry_run: bool = False,
    bak_root: Path | None = None,
    stats: dict[str, int] | None = None,
    display_prefix: str = "",
) -> int:
    """Recursively sync files from src_dir -> dst_dir (never deletes dst extras)."""
    if not src_dir.is_dir():
        return 0
    ignore_globs = reg["security"]["ignore_globs"]
    blocked = reg["security"]["blocked_names"]
    changed = 0
    for root, dirs, files in os.walk(src_dir):
        root_p = Path(root)
        dirs[:] = sorted(d for d in dirs if not should_ignore(d, ignore_globs, blocked))
        for fname in sorted(files):
            if should_ignore(fname, ignore_globs, blocked):
                continue
            sp = root_p / fname
            if sp.is_symlink():
                # Skip dangling/external symlinks inside config trees
                continue
            rel = sp.relative_to(src_dir)
            dp = dst_dir / rel
            lbl = f"{display_prefix}/{rel}" if display_prefix else str(rel)
            if sync_file(sp, dp, dry_run=dry_run, bak_root=bak_root, stats=stats, label=lbl):
                changed += 1
    return changed


def run_cmd(
    cmd: list[str],
    *,
    check: bool = False,
    capture: bool = True,
    cwd: Path | None = None,
) -> subprocess.CompletedProcess[str]:
    return subprocess.run(
        cmd,
        check=check,
        capture_output=capture,
        text=True,
        cwd=str(cwd) if cwd else None,
    )


def print_summary(title: str, stats: dict[str, int]) -> None:
    created = stats.get("created", 0)
    updated = stats.get("updated", 0)
    unchanged = stats.get("unchanged", 0)
    skipped = stats.get("skipped", 0)
    print(f"\n[{title}] created={created}  updated={updated}  unchanged={unchanged}  skipped={skipped}")
