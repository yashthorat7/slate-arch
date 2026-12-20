<div align="center">

<img src="docs/screenshots/banner.png" alt="Slate Arch — Arch Linux + Hyprland + Quickshell desktop with Catppuccin Mocha" width="100%" />

<p>
  <strong>A calm, reproducible Arch Linux + Hyprland + Quickshell workstation in Catppuccin Mocha.</strong><br/>
  One token file compiles 30 targets, one script installs everything from scratch, and two-way sync keeps your live PC and git repo aligned without leaking secrets.
</p>

<p>
  <a href="https://archlinux.org/"><img src="https://img.shields.io/badge/Arch%20Linux-1793D1?style=flat-square&logo=archlinux&logoColor=white" alt="Arch Linux" /></a>
  <a href="https://hyprland.org/"><img src="https://img.shields.io/badge/Hyprland%200.57-89B4FA?style=flat-square&labelColor=1E1E2E" alt="Hyprland 0.57" /></a>
  <a href="https://quickshell.outfoxxed.me/"><img src="https://img.shields.io/badge/Quickshell-94E2D5?style=flat-square&labelColor=1E1E2E" alt="Quickshell" /></a>
  <a href="theme/palette.toml"><img src="https://img.shields.io/badge/Catppuccin%20Mocha-CBA6F7?style=flat-square&labelColor=1E1E2E" alt="Catppuccin Mocha" /></a>
  <a href="#how-it-fits-together"><img src="https://img.shields.io/badge/Python%203.11%2B-A6E3A1?style=flat-square&labelColor=1E1E2E" alt="Python 3.11+" /></a>
  <a href="https://github.com/yashthorat7/slate-arch/actions/workflows/ci.yml"><img src="https://img.shields.io/github/actions/workflow/status/yashthorat7/slate-arch/ci.yml?branch=main&style=flat-square&label=CI&labelColor=1E1E2E" alt="CI Status" /></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-MIT-A6ADC8?style=flat-square&labelColor=1E1E2E" alt="MIT License" /></a>
</p>

<p>
  <a href="#get-started">Get Started</a> ·
  <a href="#showcase">Showcase</a> ·
  <a href="#how-it-fits-together">Architecture</a> ·
  <a href="#stack--shortcuts">Shortcuts</a> ·
  <a href="#docs">Docs</a>
</p>

</div>

---

## Showcase

<p align="center">
  <img src="docs/screenshots/showcase.gif" alt="Slate Arch desktop showcase — top bar drawers, terminal tools, launcher, keybinds, and VS Code" width="100%" />
</p>

- **One token file, 30 targets** — Tweak [`theme/palette.toml`](theme/palette.toml) and `python3 theme/build.py` updates Hyprland, Quickshell, Calc, Ghostty, Fuzzel, Mako, Yazi, Swayimg, MPV, GTK3/4, Qt6, Mousepad, Thunar, Glow, btop, Fastfetch, Starship, and VS Code together.
- **Custom Quickshell top bar** — 15 QML components with concave fillets, clock/timer/stopwatch/alarm, live CPU/GPU/RAM/disk, PipeWire mixer, Wi-Fi, native notifications & toasts, fuzzy launcher, clipboard picker, inline keybind editor, and power menu.
- **Two-way sync with secret scanning** — Move changes cleanly between `~/workstation/` (no `.git`) and this repo using pure stdlib Python. Every overwrite backs up to `~/.workstation-backups/`, and `sync/sanitize.py` blocks private keys, tokens, cookies, and pairing configs.
- **One-shot Arch installer** — Zero-git bootstrapper with a 3-step `gum` menu (plus a plain bash fallback) that checks every stage right after running.
- **Offline-ready assets** — The `2026-12-19.png` wallpaper, `Geist` OTF, `JetBrainsMono Nerd Font`, `Bibata-Original-Ice` cursors, and `Colloid-Nord-Dark` icons are bundled right inside `assets/`.
- **AI & agent-friendly guardrails** — drop a local `AGENTS.md` to spell out protected storage, backup rules, source-of-truth files, and a quick verification checklist so coding agents stay safe on your machine (gitignored so your machine-specific paths stay private).

---

## How It Fits Together

<p align="center">
  <img src="docs/screenshots/architecture.svg" alt="Slate Arch architecture diagram showing two-way sync, the Catppuccin Mocha theme engine, and the staged Arch installer" width="100%" />
</p>

<details>
<summary><strong>Repository Layout</strong></summary>

```text
slate-arch/
├── sync/           # Two-way sync: pull_from_system.py, push_to_system.py, sync.sh, registry.toml, sanitize.py
├── installer/      # Zero-git boot.sh, install.sh orchestrator, stages 00..06
├── theme/          # Catppuccin Mocha palette.toml, presets/catppuccin-mocha.toml, build.py + 8 generators
├── modules/        # 28 GNU Stow dotfile packages symlinked into ~
├── apps/           # VS Code extensions/locks, GSettings, pavucontrol
├── system/         # /etc configs, /boot/refind_linux.conf & rEFInd minimal-black theme
├── assets/         # Wallpaper (2026-12-19.png), fonts & .tar.zst icon/cursor archives
├── manifests/      # Unpinned package manifests + versions.lock.txt
├── scripts/        # verify-workstation.sh (4-gate health check)
├── docs/           # Focused guides, architecture SVG, showcase GIF & auto-synced KEYBINDS.md
└── README.md       # This page
```

</details>

---

## Get Started

### Fresh Arch Linux Install

> Run as your **normal non-root `sudo` user** after completing the base Arch install and rebooting (not as `root` in the live ISO).

```bash
# Option A: zero-git one-liner
bash <(curl -fsSL https://raw.githubusercontent.com/yashthorat7/slate-arch/main/installer/boot.sh)

# Option B: clone and preview first
git clone https://github.com/yashthorat7/slate-arch.git ~/slate-arch
cd ~/slate-arch
bash installer/install.sh --dry-run
bash installer/install.sh
```

*(Need `curl` on a bare install? `sudo pacman -Sy --needed curl`. For a fork, prefix Option A with `REPO_URL="https://github.com/<YOU>/slate-arch.git"`.)*

### Daily Sync & Theme Commands

```bash
# Live PC -> Repo (preview, pull, or shortcut)
python3 sync/pull_from_system.py --dry-run
python3 sync/pull_from_system.py
bash sync/sync.sh

# Repo -> Live PC (backs up overwrites to ~/.workstation-backups/)
python3 sync/push_to_system.py --dry-run
python3 sync/push_to_system.py
python3 sync/push_to_system.py --packages --system   # also install pkgs & deploy /etc

# Recompile Catppuccin Mocha tokens -> 30 targets & verify
python3 theme/build.py
bash ~/workstation/scripts/verify-workstation.sh
```

---

## Stack & Shortcuts

| Layer | What's Inside |
| --- | --- |
| **Compositor** | Hyprland `0.57` (Lua), `hyprlock`, `hypridle`, `hyprpolkitagent`, solo-window centering & auto-split |
| **Bar & UI** | Quickshell (15 QMLs, 35 SVGs), custom Qt6 QML Calculator, Fuzzel, Mako (fallback) |
| **Shell & Dev** | Ghostty, Zsh, Starship, Fastfetch, VS Code, Antigravity (Wayland), Neovim, `git-delta`, `mise`, `uv`, `pnpm`, `rustup` |
| **Files & Media** | Yazi, Thunar, Glow, Mousepad, MPV (`uosc` + `thumbfast`), Swayimg, `btop`, `htop` |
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

---

## Docs

| Guide | What You'll Find |
| --- | --- |
| [`GET-STARTED.md`](docs/GET-STARTED.md) | Fresh Arch install, daily two-way sync, and everyday commands |
| [`ARCHITECTURE.md`](docs/ARCHITECTURE.md) | Repo layout, `~/workstation/` boundaries, and boot flow |
| [`THEME-TOKENS.md`](docs/THEME-TOKENS.md) | Catppuccin Mocha token hierarchy and the 8 generator modules |
| [`APPS-AND-CUSTOMIZATIONS.md`](docs/APPS-AND-CUSTOMIZATIONS.md) | Full inventory of apps, configs, and custom tweaks |
| [`KEYBINDS.md`](docs/KEYBINDS.md) | Auto-synced reference of all Hyprland, Ghostty, and Swayimg bindings |
| [`EXTERNAL-TOOLS.md`](docs/EXTERNAL-TOOLS.md) | Non-pacman tools (`owlmic`, `wayland-wheeltani`, `mise`, `rustup`) & offline assets |
| [`ANTIGRAVITY.md`](docs/ANTIGRAVITY.md) | Native Wayland desktop override notes for Antigravity on Hyprland |

---

<div align="center">

If this setup gave you a clean starting point or a couple of good ideas, please consider giving it a ⭐ **star on GitHub** — it really helps others find it!

[MIT License](LICENSE) · Built by **[Yash Thorat](https://github.com/yashthorat7)**

</div>
