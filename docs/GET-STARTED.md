# Get Started

This guide explains how to deploy this workstation from scratch on Arch Linux and how to keep the repo and your live PC perfectly in sync using the two-way Python scripts.

## 1. Fresh Arch Linux Install

1. Install base Arch, partition/mount your drives, create a non-root user with `sudo`, and connect to the internet.
2. Run the bootstrapper (zero `git` required):

   ```bash
   REPO_URL="https://github.com/<USER>/linux-ricing-config.git" \
     bash <(curl -fsSL https://raw.githubusercontent.com/<USER>/linux-ricing-config/main/boot.sh)
   ```

3. Complete the **3-step `gum` menu**:
   - **Step 1:** Choose stacks (`Core OS & Hyprland Desktop`, `Developer Toolchain`, `Fonts`, `AUR & GUI Apps`).
   - **Step 2:** Pick theme preset (`catppuccin-mocha`, `deep-blue`, `slate-mono`) and TTY1 auto-login into Hyprland.
   - **Step 3 (optional):** Customize monitor mode, solo-window horizontal gap, `/etc/` deployment, and rEFInd `minimal-black` boot theme.
4. Reboot. You will land directly on Hyprland with `hyprlock` ready, the Quickshell top bar running, and all apps themed identically.
5. *(Optional)* Install non-pacman tools listed in [EXTERNAL-TOOLS.md](EXTERNAL-TOOLS.md) (`wayland-wheeltani`, `owlmic`, `mise install`).

## 2. Daily Two-Way Sync Workflow

### A. You tweaked something on your PC → update the repo

```bash
cd linux-ricing-config
python3 pull_from_system.py --dry-run              # preview what changed
python3 pull_from_system.py                        # pull into repo + secret scan
python3 pull_from_system.py --update-manifests     # also add new pacman/AUR pkgs
python3 pull_from_system.py --assets               # also repack icon/cursor .tar.zst
python3 pull_from_system.py --commit "feat: ..." --push
```

### B. You edited the repo (or pulled on another machine) → update your PC

```bash
cd linux-ricing-config
python3 push_to_system.py --dry-run                # preview every file action
python3 push_to_system.py                          # sync, compile theme, restow, reload, verify
python3 push_to_system.py --assets --install-fonts --extensions
python3 push_to_system.py --packages --system      # also install missing pkgs & /etc files
```

Every overwritten file is backed up under `~/.workstation-backups/push-<YYYYMMDD-HHMMSS>/`.

## 3. Essential Everyday Commands

- **`Super + Return`** — Ghostty terminal
- **`Super + Space`** — Quickshell app launcher
- **`Super + /`** — Live interactive keybinds cheatsheet (supports inline rebinding!)
- **`Super + BackSpace`** — Toggle top bar visibility
- **`Super + V`** — Clipboard history picker
- **`Print` / `Super + P`** — Instant-freeze, cursor-free region screenshot
- **`~/.local/bin/theme-apply.sh --pick`** — Switch theme presets live (no logout)
- **`~/.local/bin/wallpaper-set.sh --pick`** — Switch wallpaper & auto-sync border accents
- **`bash ~/workstation/scripts/verify-workstation.sh`** — Run all 4 health gates
