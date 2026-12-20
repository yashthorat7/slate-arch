# Workstation Architecture

`slate-arch/` is the **git-tracked single source of truth** for this Arch Linux + Hyprland + Quickshell workstation. `~/workstation/` mirrors the live configs on disk with **no `.git` or `.gitignore`**.

## Directory Layout

- `sync/` — Two-way declarative sync pipeline (Python 3.11+ stdlib, zero pip deps):
  - `pull_from_system.py` — Live PC & `~/workstation/` → `slate-arch/` (+ keybind export, lockfile, secret scan)
  - `push_to_system.py` — `slate-arch/` → `~/workstation/` & live PC (backs up overwrites to `~/.workstation-backups/`)
  - `sync.sh` — Shortcut wrapper for `pull_from_system.py`
  - `registry.toml` — Declarative sync map, Stow packages, `/etc/` files, GSettings keys, asset archives, security exclusions
  - `sanitize.py` — Secret scanner blocking private keys, tokens, cookies, and pairing configs
- `installer/` — Zero-prerequisite Arch Linux bootstrapper & staged installer:
  - `boot.sh` — Zero-git curl bootstrapper
  - `install.sh` — Orchestrator running stages `00..06` with a `gum` TUI and pure-bash Q&A fallback (`05-deploy-configs.sh` delegates directly to `sync/push_to_system.py`)
- `theme/` — Modular design token compiler for **Catppuccin Mocha**:
  - `palette.toml` & `presets/catppuccin-mocha.toml` — Single source of truth for colors, typography, radii, gaps, and motion
  - `build.py` + `generators/*.py` — 8 stdlib-only generators compiling 30 target files
- `modules/` — GNU Stow dotfile packages symlinked into `~`:
  - Core desktop: `hypr`, `quickshell`, `fuzzel`, `mako`, `swayimg`, `mpv`, `calc`
  - Shell & CLI: `zsh` (incl. `.zprofile`, `.hushlogin`, `starship`, `fastfetch`), `ghostty`, `yazi`, `btop`, `htop`, `glow`, `nvim`, `git`, `mise`, `scripts`
  - Toolkits & GUI: `gtk`, `qt`, `fontconfig`, `x11`, `electron`, `vscode`, `mousepad`, `thunar`, `xdg`, `systemd-user`, `wayland-wheeltani`
- `assets/` — Offline-vendored wallpaper (`wallpapers/2026-12-19.png` + `current` symlink + `active.txt`), fonts (`Geist`, `JetBrainsMonoNerdFont`), and icon/cursor archives (`Bibata-Original-Ice`, `Colloid-Nord`, `Colloid-Nord-Dark`).
- `apps/` — Non-stowed standalone application state (`vscode/extensions*.txt`, `gsettings/interface.conf`, `pavucontrol/pavucontrol.ini`).
- `manifests/` — Drift-free unpinned package manifests (`core.txt`, `desktop.txt`, `dev.txt`, `fonts.txt`, `aur.txt`) + exact live version snapshot (`versions.lock.txt`).
- `system/` — Root-owned OS & bootloader files (`/etc/fonts/local.conf`, `/etc/keyd/default.conf`, `/etc/profile.d/freetype2.sh`, `/etc/environment`, `/etc/modprobe.d/nvidia-power.conf`, `/etc/udev/rules.d/60-wayland-wheeltani.rules`, `/etc/systemd/` drop-ins, `/etc/pam.d/` keyring snippet, `/boot/refind_linux.conf`, full `refind-minimal-black/` theme, and `apply-boot-refind.sh`).
- `scripts/` — `verify-workstation.sh` automated 4-gate health & consistency verifier.
- `docs/` — `GET-STARTED.md`, `KEYBINDS.md`, `APPS-AND-CUSTOMIZATIONS.md`, `ARCHITECTURE.md`, `THEME-TOKENS.md`, `EXTERNAL-TOOLS.md`, `ANTIGRAVITY.md`.

## Intentional Live Boundaries

- **No git in `~/workstation/`:** All version control lives exclusively in `slate-arch/`.
- **Secrets excluded:** `~/.config/owlmic/owlmic.json` (private pairing key), `~/.config/gh/hosts.yml`, `~/.ssh/`, browser profiles, and VS Code storage caches are never stored in either location.
- **Thunar `xfconf` XML:** `xfconfd` atomically replaces symlinks when writing window state, so `modules/thunar/.config/xfce4/xfconf/xfce-perchannel-xml/{thunar,xfce4-terminal}.xml` are tracked as synced copies rather than forced symlinks.
- **Fontconfig layering:** `system/etc/fonts/local.conf` sets system-wide `Geist`/`Noto Serif`/`JetBrainsMono Nerd Font` (`hintmedium`, `lcdlight`), while user `modules/fontconfig/.config/fontconfig/fonts.conf` sets per-user `hintslight`/`lcddefault` and 96 DPI.
- **Notifications:** `mako` stays installed & theme-synced as a fallback, while Quickshell natively owns `org.freedesktop.Notifications` via `NotifPopup.qml` and `NotifToasts.qml`.
- **Boot flow:** `rEFInd (minimal-black)` → silent kernel (`fbcon=vc:2-6`) → `getty@tty1` (`Type=simple` autologin) → `~/.zprofile` → `start-hyprland` → `hyprlock --immediate-render --no-fade-in` + `quickshell.service`.
