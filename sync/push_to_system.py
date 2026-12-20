#!/usr/bin/env python3
"""
push_to_system.py — Repository -> ~/workstation & Live PC Deployer

Deploys edits made in slate-arch/ safely onto this machine:
  1. Backs up every overwritten file to ~/.workstation-backups/push-<timestamp>/
  2. Syncs modules/, theme/, scripts/, apps/, manifests/, docs/, system/ -> ~/workstation/
  3. Optionally installs vendored fonts, icons/cursors & wallpapers (--assets)
  4. Recompiles all 30 theme targets via ~/workstation/theme/build.py
  5. Restows all safe GNU Stow modules + explicit non-xfconf thunar symlinks
  6. Deploys non-symlinked app state (xfconf XML, pavucontrol.ini, VS Code extras, GSettings)
  7. Optionally installs missing packages (--packages), VS Code extensions (--extensions),
     and root /etc + rEFInd configs (--system)
  8. Hot-reloads systemd --user, Hyprland, Quickshell & Ghostty, then runs verify-workstation.sh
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
    assert_not_protected,
    backup_dir,
    backup_file,
    files_equal,
    load_registry,
    print_summary,
    sync_file,
    sync_tree,
    workstation_dir,
)


def ensure_assets_deployed(ws: Path, reg: dict, bak_root: Path, stats: dict[str, int], *, dry_run: bool, force: bool, install_fonts: bool) -> None:
    ws_wall = ws / "assets/wallpapers"
    if (REPO_ROOT / "assets/wallpapers").is_dir() and (force or not ws_wall.exists()):
        sync_tree(REPO_ROOT / "assets/wallpapers", ws_wall, reg, dry_run=dry_run, bak_root=bak_root, stats=stats, display_prefix="~/workstation/assets/wallpapers")
        marker = REPO_ROOT / "assets/wallpapers/active.txt"
        if marker.is_file():
            target_name = marker.read_text(encoding="utf-8").strip()
            cur_link = ws_wall / "current"
            if target_name and (not cur_link.is_symlink() or os.readlink(cur_link) != target_name):
                print(f"  [{'DRY ' if dry_run else ''}LINK] ~/workstation/assets/wallpapers/current -> {target_name}")
                if not dry_run:
                    ws_wall.mkdir(parents=True, exist_ok=True)
                    if cur_link.exists() or cur_link.is_symlink():
                        cur_link.unlink()
                    os.symlink(target_name, cur_link)

    # Fonts -> ~/workstation/assets/fonts (and optionally ~/.local/share/fonts)
    repo_fonts = REPO_ROOT / "assets/fonts"
    ws_fonts = ws / "assets/fonts"
    if repo_fonts.is_dir() and (force or not ws_fonts.exists()):
        sync_tree(repo_fonts, ws_fonts, reg, dry_run=dry_run, bak_root=bak_root, stats=stats, display_prefix="~/workstation/assets/fonts")
    if install_fonts and repo_fonts.is_dir():
        user_fonts = HOME / ".local/share/fonts"
        changed = False
        for fd in reg["assets"]["font_dirs"]:
            if (repo_fonts / fd).is_dir():
                if sync_tree(repo_fonts / fd, user_fonts / fd, reg, dry_run=dry_run, stats=stats, display_prefix=f"~/.local/share/fonts/{fd}"):
                    changed = True
        if changed and not dry_run and shutil.which("fc-cache"):
            subprocess.run(["fc-cache", "-f"], check=False)

    # Icons & cursors (.tar.zst -> ~/workstation/assets/icons & ~/.local/share/icons)
    repo_icons = REPO_ROOT / "assets/icons"
    ws_icons = ws / "assets/icons"
    live_icons = HOME / ".local/share/icons"
    def_idx = repo_icons / "default/index.theme"
    if def_idx.is_file() and (force or not (live_icons / "default/index.theme").exists()):
        sync_file(def_idx, ws_icons / "default/index.theme", dry_run=dry_run, bak_root=bak_root, stats=stats, label="~/workstation/assets/icons/default/index.theme")
        sync_file(def_idx, live_icons / "default/index.theme", dry_run=dry_run, bak_root=bak_root, stats=stats, label="~/.local/share/icons/default/index.theme")
    for name in reg["assets"]["icon_archives"]:
        arc = repo_icons / f"{name}.tar.zst"
        if not arc.is_file():
            continue
        if force or not (ws_icons / name).is_dir():
            print(f"  [{'DRY ' if dry_run else ''}UNPACK] {arc.name} -> ~/workstation/assets/icons/{name}")
            if not dry_run:
                ws_icons.mkdir(parents=True, exist_ok=True)
                subprocess.run(["tar", "-C", str(ws_icons), "--zstd", "-xf", str(arc)], check=True)
        if force or not (live_icons / name).is_dir():
            print(f"  [{'DRY ' if dry_run else ''}UNPACK] {arc.name} -> ~/.local/share/icons/{name}")
            if not dry_run:
                live_icons.mkdir(parents=True, exist_ok=True)
                subprocess.run(["tar", "-C", str(live_icons), "--zstd", "-xf", str(arc)], check=True)


def _is_inside(path: Path, parent: Path) -> bool:
    try:
        path.resolve().relative_to(parent.resolve())
        return True
    except ValueError:
        return False


def _has_workstation_symlink_ancestor(live: Path, ws_modules: Path) -> bool:
    """Return True if live or any ancestor up to $HOME is already a symlink into ~/workstation/modules."""
    cur = live
    home_res = HOME.resolve()
    while True:
        if cur.is_symlink() and _is_inside(cur, ws_modules):
            return True
        if cur == HOME or cur.resolve() == home_res or cur.parent == cur:
            return False
        cur = cur.parent


def stow_modules(ws: Path, reg: dict, bak_root: Path, *, dry_run: bool) -> None:
    if not shutil.which("stow"):
        print("  [SKIP] GNU Stow not installed.")
        return

    pkgs = [p for p in reg["stow"]["packages"] if (ws / "modules" / p).is_dir()]
    mod_dir = ws / "modules"

    # Pre-check conflicts: ONLY back up genuinely unowned regular files
    # (never follow a Stow-managed directory symlink into ~/workstation/modules!).
    for pkg in pkgs:
        pkg_root = mod_dir / pkg
        for root, _, files in os.walk(pkg_root):
            for fname in files:
                src = Path(root) / fname
                rel = src.relative_to(pkg_root)
                live = HOME / rel
                if _has_workstation_symlink_ancestor(live, mod_dir):
                    continue
                if live.is_symlink():
                    if os.path.isabs(os.readlink(live)) and str(ws) in os.readlink(live):
                        print(f"  [{'DRY ' if dry_run else ''}RELINK] Normalizing absolute symlink ~/{rel}")
                        if not dry_run:
                            live.unlink()
                    continue
                if live.is_file() and not _is_inside(live, mod_dir):
                    print(f"  [{'DRY ' if dry_run else ''}BACKUP] Conflicting regular file -> ~/{rel}")
                    if not dry_run:
                        backup_file(live, bak_root, dry_run=False)
                        live.unlink()

    if dry_run:
        print(f"  [DRY STOW] stow --restow -t ~ {' '.join(pkgs)}")
    else:
        subprocess.run(["stow", "--restow", "-t", str(HOME), *pkgs], cwd=mod_dir, check=True)
        print(f"  [OK] Stowed {len(pkgs)} packages into ~")

    # Explicit non-xfconf thunar symlinks
    for ws_rel, home_rel in reg["stow"]["explicit_symlinks"]:
        src = ws / ws_rel
        dst = HOME / home_rel
        if not src.exists():
            continue
        if dst.is_symlink() and Path(os.readlink(dst)) == src:
            continue
        print(f"  [{'DRY ' if dry_run else ''}LINK] ~/{home_rel} -> {src}")
        if not dry_run:
            if dst.exists() and not dst.is_symlink():
                backup_file(dst, bak_root, dry_run=False)
            dst.parent.mkdir(parents=True, exist_ok=True)
            if dst.exists() or dst.is_symlink():
                dst.unlink()
            os.symlink(src, dst)


def apply_gsettings(reg: dict, *, dry_run: bool) -> None:
    conf = REPO_ROOT / "apps/gsettings/interface.conf"
    if not conf.is_file() or not shutil.which("gsettings"):
        return
    schema = reg["gsettings"]["schema"]
    for raw in conf.read_text(encoding="utf-8").splitlines():
        line = raw.strip()
        if not line or line.startswith("#") or "=" not in line:
            continue
        key, val = line.split("=", 1)
        cur = subprocess.run(["gsettings", "get", schema, key], capture_output=True, text=True).stdout.strip()
        if cur == val.strip():
            continue
        print(f"  [{'DRY ' if dry_run else ''}SET] gsettings {key} = {val}")
        if not dry_run:
            subprocess.run(["gsettings", "set", schema, key, val.strip().strip("'")], check=False)


def deploy_vscode_extras(stats: dict[str, int], bak_root: Path, *, dry_run: bool, install_exts: bool) -> None:
    user_dir = HOME / ".config/Code/User"
    repo_vs = REPO_ROOT / "apps/vscode"
    kb = repo_vs / "keybindings.json"
    if kb.is_file():
        sync_file(kb, user_dir / "keybindings.json", dry_run=dry_run, bak_root=bak_root, stats=stats, label="~/.config/Code/User/keybindings.json")
    snippets = repo_vs / "snippets"
    if snippets.is_dir():
        reg = load_registry()
        sync_tree(snippets, user_dir / "snippets", reg, dry_run=dry_run, bak_root=bak_root, stats=stats, display_prefix="~/.config/Code/User/snippets")

    if install_exts and shutil.which("code"):
        ext_file = repo_vs / "extensions.txt"
        if ext_file.is_file():
            installed = {
                ln.strip().lower()
                for ln in subprocess.run(["code", "--list-extensions"], capture_output=True, text=True).stdout.splitlines()
                if ln.strip() and not ln.startswith("Warning:")
            }
            for ext in ext_file.read_text(encoding="utf-8").splitlines():
                ext = ext.strip()
                if not ext or ext.startswith("#") or ext.lower() in installed:
                    continue
                print(f"  [{'DRY ' if dry_run else ''}EXT] code --install-extension {ext}")
                if not dry_run:
                    subprocess.run(["code", "--install-extension", ext], check=False)


def install_packages(reg: dict, *, dry_run: bool) -> None:
    if not shutil.which("pacman"):
        print("  [SKIP] pacman not found.")
        return
    off_pkgs: list[str] = []
    for name in reg["manifests"]["official"]:
        p = REPO_ROOT / "manifests" / name
        if p.is_file():
            off_pkgs += [ln.strip() for ln in p.read_text(encoding="utf-8").splitlines() if ln.strip() and not ln.strip().startswith("#")]
    aur_pkgs: list[str] = []
    for name in reg["manifests"]["aur"]:
        p = REPO_ROOT / "manifests" / name
        if p.is_file():
            aur_pkgs += [ln.strip() for ln in p.read_text(encoding="utf-8").splitlines() if ln.strip() and not ln.strip().startswith("#")]

    if off_pkgs:
        cmd = ["sudo", "pacman", "-S", "--needed", "--noconfirm", *sorted(set(off_pkgs))]
        print(f"  [{'DRY ' if dry_run else ''}PACMAN] {len(set(off_pkgs))} official packages")
        if not dry_run:
            subprocess.run(cmd, check=True)
    if aur_pkgs and shutil.which("yay"):
        cmd = ["yay", "-S", "--needed", "--noconfirm", *sorted(set(aur_pkgs))]
        print(f"  [{'DRY ' if dry_run else ''}YAY] {len(set(aur_pkgs))} AUR packages")
        if not dry_run:
            subprocess.run(cmd, check=True)


def handle_system_files(reg: dict, *, dry_run: bool, apply_system: bool) -> None:
    drifted: list[tuple[Path, Path]] = []
    for repo_rel, live_abs in reg["system_files"]["files"]:
        src = REPO_ROOT / repo_rel
        dst = Path(live_abs)
        if not src.is_file():
            continue
        if dst.is_file() and os.access(dst, os.R_OK) and files_equal(src, dst):
            continue
        drifted.append((src, dst))

    if not drifted:
        print("  [OK] All /etc system configs match repository.")
        return

    if not apply_system:
        print(f"  [INFO] {len(drifted)} /etc file(s) differ (pass --system to deploy via sudo):")
        for src, dst in drifted:
            print(f"         sudo install -Dm644 {src} {dst}")
        return

    for src, dst in drifted:
        print(f"  [{'DRY ' if dry_run else ''}SUDO] {src.relative_to(REPO_ROOT)} -> {dst}")
        if not dry_run:
            if dst.exists() and not dst.with_suffix(dst.suffix + ".bak").exists():
                subprocess.run(["sudo", "cp", "-a", str(dst), str(dst) + ".bak"], check=False)
            subprocess.run(["sudo", "install", "-Dm644", str(src), str(dst)], check=True)
    if not dry_run:
        subprocess.run(["sudo", "fc-cache", "-f"], check=False)
        subprocess.run(["sudo", "udevadm", "control", "--reload-rules"], check=False)
        subprocess.run(["sudo", "systemctl", "daemon-reload"], check=False)
        if shutil.which("keyd"):
            subprocess.run(["sudo", "systemctl", "reload-or-restart", "keyd.service"], check=False)


def hot_reload(*, dry_run: bool) -> None:
    if dry_run:
        print("  [DRY RELOAD] systemctl --user daemon-reload, hyprctl reload, restart quickshell, USR2 ghostty")
        return
    subprocess.run(["systemctl", "--user", "daemon-reload"], check=False)
    if os.environ.get("HYPRLAND_INSTANCE_SIGNATURE") and shutil.which("hyprctl"):
        subprocess.run(["hyprctl", "reload"], check=False)
    if os.environ.get("WAYLAND_DISPLAY"):
        subprocess.run(["systemctl", "--user", "restart", "quickshell.service"], check=False)
    subprocess.run(["pkill", "-USR2", "-x", "ghostty"], check=False)


def main() -> int:
    parser = argparse.ArgumentParser(description="Push repository configs into ~/workstation & live PC.")
    parser.add_argument("--dry-run", action="store_true", help="Preview every change without touching disk.")
    parser.add_argument("--assets", action="store_true", help="Force-sync wallpapers, fonts & unpack icon/cursor archives.")
    parser.add_argument("--install-fonts", action="store_true", help="Copy vendored fonts into ~/.local/share/fonts and run fc-cache.")
    parser.add_argument("--extensions", action="store_true", help="Install missing VS Code extensions from apps/vscode/extensions.txt.")
    parser.add_argument("--packages", action="store_true", help="Install missing unpinned packages from manifests/.")
    parser.add_argument("--system", action="store_true", help="Deploy /etc configs via sudo (with .bak backups).")
    parser.add_argument("--no-reload", action="store_true", help="Skip live desktop hot-reload.")
    parser.add_argument("--no-verify", action="store_true", help="Skip running verify-workstation.sh.")
    args = parser.parse_args()

    if os.geteuid() == 0:
        print("[FAIL] Do not run push_to_system.py as root (sudo is invoked only for --system/--packages).")
        return 1

    reg = load_registry()
    ws = workstation_dir(reg)
    assert_not_protected(ws, reg)
    bak_root = backup_dir(reg, "push")
    stats: dict[str, int] = {}

    print(f"=== push_to_system.py {'(DRY RUN)' if args.dry_run else ''} ===")
    print(f"Source : {REPO_ROOT}")
    print(f"Target : {ws} + {HOME}")
    print(f"Backup : {bak_root}\n")

    # 1. Optional packages
    if args.packages:
        print("[1/7] Installing missing unpinned packages from manifests/...")
        install_packages(reg, dry_run=args.dry_run)
    else:
        print("[1/7] Skipping package installation (pass --packages to install).")

    # 2. Sync repo -> ~/workstation/
    print("[2/7] Syncing modules, theme, scripts, manifests, apps, docs & system -> ~/workstation/...")
    for folder in ("modules", "theme", "scripts", "manifests", "apps", "docs", "system"):
        sync_tree(REPO_ROOT / folder, ws / folder, reg, dry_run=args.dry_run, bak_root=bak_root, stats=stats, display_prefix=f"~/workstation/{folder}")

    # 3. Assets (wallpapers, fonts, icons/cursors)
    print("[3/7] Checking vendored assets...")
    ensure_assets_deployed(ws, reg, bak_root, stats, dry_run=args.dry_run, force=args.assets, install_fonts=args.install_fonts)

    # 4. Recompile theme targets
    print("[4/7] Compiling theme/palette.toml -> all targets...")
    build_py = ws / "theme/build.py"
    if args.dry_run:
        print(f"  [DRY RUN] python3 {build_py}")
    elif build_py.is_file():
        subprocess.run([sys.executable, str(build_py)], check=True)

    # 5. GNU Stow + copied app state + GSettings + VS Code extras
    print("[5/7] Stowing modules & applying app state...")
    stow_modules(ws, reg, bak_root, dry_run=args.dry_run)
    for repo_rel, home_rel in reg["copied_user_files"]["files"]:
        src = REPO_ROOT / repo_rel
        if src.is_file():
            sync_file(src, HOME / home_rel, dry_run=args.dry_run, bak_root=bak_root, stats=stats, label=f"~/{home_rel}")
    apply_gsettings(reg, dry_run=args.dry_run)
    deploy_vscode_extras(stats, bak_root, dry_run=args.dry_run, install_exts=args.extensions)

    # 6. Optional /etc system deployment
    print("[6/7] Checking /etc system configs...")
    handle_system_files(reg, dry_run=args.dry_run, apply_system=args.system)

    # 7. Reload & verify
    print("[7/7] Hot-reloading & verifying...")
    if not args.no_reload:
        hot_reload(dry_run=args.dry_run)

    print_summary("PUSH SUMMARY", stats)

    if not args.dry_run and not args.no_verify and (ws / "scripts/verify-workstation.sh").is_file():
        print("")
        return subprocess.run(["bash", str(ws / "scripts/verify-workstation.sh")]).returncode
    return 0


if __name__ == "__main__":
    sys.exit(main())
