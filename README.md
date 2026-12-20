<div align="center">

# linux-ricing-config

**Reproducible, token-driven, two-way synced Arch Linux + Hyprland + Quickshell workstation.**

[![OS](https://img.shields.io/badge/Arch%20Linux-1793D1?style=flat-square&logo=archlinux&logoColor=white)](https://archlinux.org/)
[![WM](https://img.shields.io/badge/Hyprland%200.57-89B4FA?style=flat-square)](https://hyprland.org/)
[![Bar](https://img.shields.io/badge/Quickshell-94E2D5?style=flat-square)](https://quickshell.outfoxxed.me/)
[![Theme](https://img.shields.io/badge/Catppuccin%20Mocha-CBA6F7?style=flat-square)](theme/palette.toml)
[![Sync](https://img.shields.io/badge/Python%203.11%2B-A6E3A1?style=flat-square)](#two-way-sync)
[![Stow](https://img.shields.io/badge/GNU%20Stow-F9E2AF?style=flat-square)](https://www.gnu.org/software/stow/)
[![License](https://img.shields.io/badge/License-MIT-A6ADC8?style=flat-square)](LICENSE)
[![CI](https://img.shields.io/github/actions/workflow/status/yashthorat7/linux-ricing-config/ci.yml?branch=main&style=flat-square&label=CI)](.github/workflows/ci.yml)

<br/>

![Workstation Banner — Clean desktop wallpaper with Quickshell top bar](docs/screenshots/banner.png)

</div>

> **Status:** Prepared locally for publication at `https://github.com/yashthorat7/linux-ricing-config` (not public yet). Once pushed, every link and command below works out of the box.

---

## Feature Showcase

![Workstation Showcase — Wallpaper & top bar, tty-clock & cmatrix, top bar drawers (calendar, timer, audio, Wi-Fi, notifications, power, CPU), btop, Yazi TUI, app launcher, live keybinds and VS Code](docs/screenshots/showcase.gif)

- **One token file → 30 targets** — Edit [`theme/palette.toml`](theme/palette.toml) and recompile Hyprland, Quickshell, Calc, Ghostty, Fuzzel, Mako, Yazi, Swayimg, MPV, GTK3/4, Qt6, Mousepad, Thunar, Glow, btop, Fastfetch, Starship, and VS Code in one shot.
- **Custom 15-file Quickshell bar** — Concave fillets, clock/timer/stopwatch/alarm, live CPU/GPU/RAM/disk, PipeWire per-app mixer, Wi-Fi, native notifications & toasts, fuzzy launcher, clipboard picker, inline keybind editor, and power menu.
- **Two-way stdlib Python sync** — Pull live PC changes into the repo or push repo edits back to any machine with automatic backups, secret scanning, live keybind exports, and zero pip dependencies.
- **Zero-prerequisite installer** — Auto-bootstraps missing tools (`git`, `python`, `stow`, `zstd`, `jq`, `tar`), includes a 3-step `gum` menu with a pure-bash Q&A fallback, and verifies every stage immediately.
- **Offline-vendored assets** — Wallpapers, `Geist` OTF, `JetBrainsMono Nerd Font`, `Bibata-Original-Ice` cursors, and `Colloid-Nord-Dark` icons are bundled right inside `assets/` (icons packed losslessly as `.tar.zst`).

---

## Quick Install (Fresh Arch Linux)

> Run as your **normal non-root `sudo` user** after completing the base Arch install and rebooting (not as `root` in the live ISO).

### Option A — One-Line Zero-Git Bootstrap

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/yashthorat7/linux-ricing-config/main/boot.sh)
```

*(Install `curl` first only if missing on a bare base install: `sudo pacman -Sy --needed curl`. For a fork, prefix with `REPO_URL="https://github.com/<YOU>/linux-ricing-config.git"`.)*

### Option B — Manual Clone

```bash
git clone https://github.com/yashthorat7/linux-ricing-config.git ~/linux-ricing-config
cd ~/linux-ricing-config

./install.sh --dry-run   # preview every action & check first
./install.sh             # interactive 3-step setup (no manual pacman needed)
```

| Flag | Purpose |
| --- | --- |
| `--dry-run` | Preview every action and `[DRY VERIFY]` check without modifying disk |
| `--non-interactive` | Skip prompts and use defaults |
| `--preset <name>` | Pre-select `catppuccin-mocha`, `deep-blue`, or `slate-mono` |
| `--no-system` | Skip root-owned `/etc/` deployment |
| `--with-refind` | Install the `minimal-black` theme to `/boot/EFI/refind/themes/` |

**Post-install:** Reboot into Hyprland on TTY1 (`hyprlock` ready). Optionally add [`system/etc/pam.d/login-gnome-keyring.snippet`](system/etc/pam.d/login-gnome-keyring.snippet) to `/etc/pam.d/login` for keyring auto-unlock, run `mise install`, and see [`docs/EXTERNAL-TOOLS.md`](docs/EXTERNAL-TOOLS.md) for `wayland-wheeltani` and `owlmic`.

---

## Two-Way Sync

Both scripts share one declarative registry ([`sync/registry.toml`](sync/registry.toml)), require only Python 3.11+ stdlib, and back up overwritten files to `~/.workstation-backups/`.

```mermaid
flowchart LR
    PC["Live PC & ~/workstation/"] -->|"pull_from_system.py"| REPO["linux-ricing-config/"]
    REPO -->|"push_to_system.py"| PC
    REPO -->|"--commit --push"| GH["GitHub"]
```

```bash
# Live PC -> Repo (updater / scraper)
python3 pull_from_system.py --dry-run                   # preview
python3 pull_from_system.py                             # pull + keybinds + lockfile + secret scan
python3 pull_from_system.py --update-manifests --assets # also sync new pkgs & icon archives
python3 pull_from_system.py --commit "feat: ..." --push # scan, commit & push

# Repo -> Live PC (deployer / applier)
python3 push_to_system.py --dry-run                     # preview safely
python3 push_to_system.py                               # sync -> compile -> restow -> reload -> verify
python3 push_to_system.py --assets --install-fonts --extensions
python3 push_to_system.py --packages --system           # also install pkgs & deploy /etc via sudo
```

*(Shortcut: `./sync.sh` forwards directly to `pull_from_system.py`.)*

---

## Theme Engine

```bash
~/.local/bin/theme-apply.sh --pick        # switch preset live (no logout)
~/.local/bin/wallpaper-set.sh --pick      # swap wallpaper & auto-sync accent border
python3 ~/workstation/theme/build.py --only quickshell --only gtk
```

| Preset | Base | Accent | Style |
| --- | --- | --- | --- |
| [`catppuccin-mocha`](theme/presets/catppuccin-mocha.toml) *(default)* | `#1E1E2E` | `#89B4FA` | Soft dark mocha |
| [`deep-blue`](theme/presets/deep-blue.toml) | `#0B1220` | `#6CA8F1` | Midnight navy |
| [`slate-mono`](theme/presets/slate-mono.toml) | `#111318` | `#8AB4F8` | Neutral slate graphite |

Copy any preset in `theme/presets/`, change `[colors]`, and run `~/.local/bin/theme-apply.sh <name>`. See [`docs/THEME-TOKENS.md`](docs/THEME-TOKENS.md).

---

## Stack & Key Shortcuts

| Layer | Highlights |
| --- | --- |
| **Compositor** | Hyprland `0.57` (Lua), `hyprlock`, `hypridle`, `hyprpolkitagent`, solo-window centering & auto-split |
| **Bar & UI** | Quickshell (15 QMLs, 35 SVGs), custom Qt6 QML Calculator, Fuzzel, Mako (fallback) |
| **Shell & Dev** | Ghostty, Zsh, Starship, Fastfetch, VS Code (`settings.json` + extensions), Antigravity (Wayland), Neovim, `git-delta`, `mise`, `uv`, `pnpm`, `rustup` |
| **Files & Media** | Yazi, Thunar (translucent rubberband, Lucide SVGs, clutter masks), Glow, Mousepad, MPV (`uosc` + `thumbfast`), Swayimg, `btop`, `htop` |
| **System & Boot** | rEFInd (`minimal-black`), `keyd` (Caps = `Esc`/`Ctrl`), `nvidia-open`, `journald` 100M cap, silent `tty1` autologin |

| Shortcut | Action |
| --- | --- |
| `Super + Return` / `Super + Space` | Ghostty / App Launcher |
| `Super + /` / `Super + V` | Live Keybinds (rebindable) / Clipboard History |
| `Super + B` / `E` / `Shift + E` | Chrome / Yazi / Thunar |
| `Super + Q` / `A` / `T` | Close / Maximize (with gaps) / Float |
| `Super + H/J/K/L` | Focus *(+`Shift` move, +`Alt` swap, +`Ctrl` resize)* |
| `Super + 1–5` / `Super + S` | Workspaces / Scratchpad |
| `Print` / `Super + P` / `Shift + Print` | Freeze region screenshot / Annotate (Satty) |
| `Super + BackSpace` / `X` / `Escape` | Toggle top bar / Lock (`hyprlock`) / Power menu |

Full auto-synced reference (112 binds): [`docs/KEYBINDS.md`](docs/KEYBINDS.md).

---

## Repository Structure

```text
linux-ricing-config/
├── boot.sh                  # Zero-git Arch bootstrapper
├── install.sh               # Orchestrator -> installer/00..06 (per-stage verified)
├── sync.sh                  # Shortcut -> pull_from_system.py
├── pull_from_system.py      # Live PC & ~/workstation -> Repo
├── push_to_system.py        # Repo -> ~/workstation & Live PC
├── sync/                    # registry.toml, backup/copy helpers, sanitizer, keybinds, packages
├── installer/               # Modular install stages (gum TUI + bash Q&A fallback)
├── theme/                   # palette.toml, presets/, build.py + 8 generators/
├── modules/                 # 28 GNU Stow dotfile packages
├── apps/                    # VS Code extension lists/locks, GSettings, pavucontrol
├── system/                  # /etc configs, /boot/refind_linux.conf & rEFInd theme
├── assets/                  # Wallpapers, fonts & lossless .tar.zst icon/cursor archives
├── manifests/               # Unpinned manifests (99 pkgs, 0 drift) + versions.lock.txt
├── scripts/                 # verify-workstation.sh (4-gate suite)
├── .github/workflows/       # CI: syntax, theme preset builds, secret & link checks
├── .gitattributes           # LF normalization, binary & linguist-generated rules
├── LICENSE                  # MIT License
└── docs/                    # Guides, screenshots & auto-synced KEYBINDS.md
```

---

## Safety & Verification

- **Zero data loss:** Every overwritten file is backed up under `~/.workstation-backups/<timestamp>/`.
- **Protected storage:** Refuses to touch `/mnt/archive`, `/mnt/cold`, `/mnt/media`, `/mnt/apps`, browser profiles, or `~/.ssh/`.
- **Secret guard:** `sync/sanitize.py` blocks PATs, API keys, private keys, `owlmic.json`, `hosts.yml`, cookies, and `app_storage.json`.
- **Run health check anytime:** `bash ~/workstation/scripts/verify-workstation.sh`

## Docs

[`GET-STARTED.md`](docs/GET-STARTED.md) · [`KEYBINDS.md`](docs/KEYBINDS.md) · [`APPS-AND-CUSTOMIZATIONS.md`](docs/APPS-AND-CUSTOMIZATIONS.md) · [`ARCHITECTURE.md`](docs/ARCHITECTURE.md) · [`THEME-TOKENS.md`](docs/THEME-TOKENS.md) · [`EXTERNAL-TOOLS.md`](docs/EXTERNAL-TOOLS.md) · [`ANTIGRAVITY.md`](docs/ANTIGRAVITY.md) · [`versions.lock.txt`](manifests/versions.lock.txt) · [`assets/README.md`](assets/README.md)
