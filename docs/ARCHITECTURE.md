# Workstation Architecture

`~/workstation/` is the **100% single source of truth** for this Arch Linux + Hyprland + Quickshell workstation.

## Directory Layout

- `assets/` — Offline-vendored wallpapers, fonts (`Geist`, `JetBrainsMonoNerdFont`), and icon/cursor themes (`Bibata-Original-Ice`, `Colloid-Nord`, `Colloid-Nord-Dark`, `default/index.theme`).
- `apps/` — Non-stowed standalone application state (`vscode/extensions*.txt`, `gsettings/interface.conf`, `pavucontrol/pavucontrol.ini`).
- `manifests/` — Drift-free unpinned package manifests (`core.txt`, `desktop.txt`, `dev.txt`, `fonts.txt`, `aur.txt`) + exact live version snapshot (`versions.lock.txt`).
- `theme/` — Modular design token compiler (`palette.toml`, `presets/`, `build.py`, `generators/*.py`).
- `modules/` — GNU Stow dotfile packages symlinked into `~`:
  - Core desktop: `hypr`, `quickshell`, `fuzzel`, `mako`, `swayimg`, `mpv`, `calc`
  - Shell & CLI: `zsh` (incl. `.zprofile`, `.hushlogin`, `starship`, `fastfetch`), `ghostty`, `yazi`, `btop`, `htop`, `glow`, `nvim`, `git`, `mise`, `scripts`
  - Toolkits & GUI: `gtk`, `qt`, `fontconfig`, `x11`, `electron`, `vscode`, `mousepad`, `thunar`, `xdg`, `systemd-user`, `wayland-wheeltani`
- `system/` — Root-owned OS & bootloader files (`/etc/fonts/local.conf`, `/etc/keyd/default.conf`, `/etc/profile.d/freetype2.sh`, `/etc/environment`, `/etc/modprobe.d/nvidia-power.conf`, `/etc/udev/rules.d/60-wayland-wheeltani.rules`, `/etc/systemd/` drop-ins, `/etc/pam.d/` keyring snippet, `/boot/refind_linux.conf`, full `refind-minimal-black/` theme, and `apply-boot-refind.sh`).
- `scripts/` — `verify-workstation.sh` automated 4-gate health & consistency verifier.
- `docs/` — `ARCHITECTURE.md`, `THEME-TOKENS.md`, `EXTERNAL-TOOLS.md`, `ANTIGRAVITY.md`, `KEYBINDS.md`.

## Notes on Intentional Live Boundaries

- **Secrets excluded:** `~/.config/owlmic/owlmic.json` (private pairing key), `~/.config/gh/hosts.yml`, `~/.ssh/`, browser profiles, and VS Code storage caches are never stored here.
- **Thunar `xfconf` XML:** `xfconfd` atomically replaces symlinks when writing window state, so `modules/thunar/.config/xfce4/xfconf/xfce-perchannel-xml/{thunar,xfce4-terminal}.xml` are tracked as snapshots rather than forced symlinks.
- **Fontconfig layering:** `system/etc/fonts/local.conf` sets system-wide `Geist`/`Noto Serif`/`JetBrainsMono Nerd Font` (`hintmedium`, `lcdlight`), while user `modules/fontconfig/.config/fontconfig/fonts.conf` sets per-user `hintslight`/`lcddefault` and 96 DPI.
- **Notifications:** `mako` stays installed & theme-synced as a fallback, while Quickshell natively owns `org.freedesktop.Notifications` via `NotifPopup.qml` and `NotifToasts.qml`.
- **Boot Flow:** `rEFInd (minimal-black)` → silent kernel (`fbcon=vc:2-6`) → `getty@tty1` (`Type=simple` autologin) → `~/.zprofile` → `start-hyprland` → `hyprlock --immediate-render --no-fade-in` + `quickshell.service`.
