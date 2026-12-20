# Get Started

Deploy this Catppuccin Mocha Arch Linux + Hyprland + Quickshell workstation from scratch, or keep your live PC and `slate-arch/` in sync with two-way stdlib Python scripts.

## 1. Fresh Arch Linux Install

> Run as your **normal non-root `sudo` user** after completing the base Arch install and rebooting (not as `root` in the live ISO).

1. Connect to the internet and run the zero-git bootstrapper:

   ```bash
   bash <(curl -fsSL https://raw.githubusercontent.com/yashthorat7/slate-arch/main/installer/boot.sh)
   ```

   *(Install `curl` first only if missing: `sudo pacman -Sy --needed curl`. For a fork, prefix with `REPO_URL="https://github.com/<YOU>/slate-arch.git"`.)*

2. Or clone manually and run the installer:

   ```bash
   git clone https://github.com/yashthorat7/slate-arch.git ~/slate-arch
   cd ~/slate-arch
   bash installer/install.sh --dry-run   # preview every action first
   bash installer/install.sh             # interactive 3-step setup
   ```

3. Complete the **3-step `gum` menu** (falls back to pure bash automatically):
   - **Step 1:** Choose stacks (`Core OS & Hyprland Desktop`, `Developer Toolchain`, `Fonts`, `AUR & GUI Apps`).
   - **Step 2:** Confirm the **Catppuccin Mocha** theme and TTY1 auto-login into Hyprland.
   - **Step 3 (optional):** Customize monitor mode, solo-window horizontal gap, `/etc/` deployment, and rEFInd `minimal-black` boot theme.

4. Reboot. You will land directly on Hyprland with `hyprlock` ready, the Quickshell top bar running, and `2026-12-19.png` set as the wallpaper.

5. *(Optional)* Install non-pacman tools listed in [EXTERNAL-TOOLS.md](EXTERNAL-TOOLS.md) (`wayland-wheeltani`, `owlmic`, `mise install`).

## 2. Daily Two-Way Sync

`slate-arch/` holds the git repository; `~/workstation/` mirrors the live configs on disk with **no `.git` or `.gitignore`**.

### Live PC → Repo (pull)

```bash
cd slate-arch
python3 sync/pull_from_system.py --dry-run              # preview what changed
python3 sync/pull_from_system.py                        # pull + keybinds + lockfile + secret scan
python3 sync/pull_from_system.py --update-manifests     # also add new pacman/AUR pkgs
python3 sync/pull_from_system.py --assets               # also repack icon/cursor .tar.zst
python3 sync/pull_from_system.py --commit "feat: ..." --push
```

*(Shortcut: `bash sync/sync.sh` forwards directly to `sync/pull_from_system.py`.)*

### Repo → Live PC (push)

```bash
cd slate-arch
python3 sync/push_to_system.py --dry-run                # preview every file action
python3 sync/push_to_system.py                          # sync, compile theme, restow, reload, verify
python3 sync/push_to_system.py --assets --install-fonts --extensions
python3 sync/push_to_system.py --packages --system      # also install missing pkgs & /etc files
```

Every overwritten file is backed up under `~/.workstation-backups/<timestamp>/`.

## 3. Essential Everyday Commands

- **`Super + Return`** — Ghostty terminal
- **`Super + Space`** — Quickshell app launcher
- **`Super + /`** — Live interactive keybinds cheatsheet (supports inline rebinding)
- **`Super + BackSpace`** — Toggle top bar visibility
- **`Super + V`** — Clipboard history picker
- **`Print` / `Super + P`** — Instant-freeze, cursor-free region screenshot
- **`~/.local/bin/theme-apply.sh`** — Recompile `theme/palette.toml` and hot-reload all targets
- **`bash ~/workstation/scripts/verify-workstation.sh`** — Run all 4 health gates
