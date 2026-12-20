#!/usr/bin/env bash
set -euo pipefail

PRESET_DIR="$HOME/workstation/theme/presets"
PALETTE="$HOME/workstation/theme/palette.toml"
BUILD_PY="$HOME/workstation/theme/build.py"

get_palette_name() {
  python3 -c 'import sys, tomllib; print(tomllib.load(open(sys.argv[1], "rb"))["meta"]["name"])' "$1" 2>/dev/null || echo "unknown"
}

usage() {
  cat << 'HELP'
Usage: theme-apply.sh [OPTIONS | <preset>]
  (no args)   Recompile current ~/workstation/theme/palette.toml & hot-reload
  <preset>    Switch to ~/workstation/theme/presets/<preset>.toml & hot-reload
  --pick      Choose preset interactively via Fuzzel
  --list      List available presets
  -h, --help  Show this help
HELP
}

case "${1:-}" in
  -h|--help)
    usage
    exit 0
    ;;
  --list)
    ACTIVE="$(get_palette_name "$PALETTE")"
    shopt -s nullglob
    for p in "$PRESET_DIR"/*.toml; do
      base="$(basename "$p" .toml)"
      pname="$(get_palette_name "$p")"
      if [[ "$pname" == "$ACTIVE" ]]; then
        echo "* $base ($pname)"
      else
        echo "  $base ($pname)"
      fi
    done
    exit 0
    ;;
  --pick)
    shopt -s nullglob
    PRESETS=()
    for p in "$PRESET_DIR"/*.toml; do
      PRESETS+=("$(basename "$p" .toml)")
    done
    [[ "${#PRESETS[@]}" -gt 0 ]] || { echo "[ERR] No presets found in $PRESET_DIR" >&2; exit 1; }
    CHOICE="$(printf '%s\n' "${PRESETS[@]}" | fuzzel --dmenu --minimal-lines --no-icons --lines=8 --width=28 --prompt="" --placeholder="Theme..." || true)"
    [[ -n "$CHOICE" ]] || exit 0
    cp -f "$PRESET_DIR/${CHOICE}.toml" "$PALETTE"
    ;;
  "")
    ;;
  *)
    NAME="${1%.toml}"
    if [[ ! -f "$PRESET_DIR/${NAME}.toml" ]]; then
      echo "[ERR] Preset '$NAME' not found in $PRESET_DIR" >&2
      exit 1
    fi
    cp -f "$PRESET_DIR/${NAME}.toml" "$PALETTE"
    ;;
esac

# Recompile all synchronized targets from palette.toml
python3 "$BUILD_PY"

# Restow all themed & managed Stow modules cleanly into $HOME
# (excludes thunar xfconf XML since xfconfd atomically replaces symlinks on write)
cd "$HOME/workstation/modules"
stow --restow -t "$HOME" \
  hypr quickshell fuzzel mako ghostty zsh yazi mpv swayimg gtk qt vscode scripts \
  btop calc electron fontconfig glow htop mousepad x11 git mise wayland-wheeltani systemd-user xdg

# Keep GSettings in sync with palette.toml (mode, font, icons, cursor)
if command -v gsettings >/dev/null 2>&1; then
  eval "$(python3 - "$PALETTE" << 'PY'
import shlex, sys, tomllib
p = tomllib.load(open(sys.argv[1], "rb"))
mode = "prefer-light" if p["meta"].get("mode") == "light" else "prefer-dark"
t, g = p["typography"], p["geometry"]
font = f"{t['ui_font']} {t['ui_weight']} {t['ui_size']}"
print(f"GS_MODE={shlex.quote(mode)}")
print(f"GS_FONT={shlex.quote(font)}")
print(f"GS_ICON={shlex.quote(g['icon_theme'])}")
print(f"GS_CUR={shlex.quote(g['cursor_theme'])}")
print(f"GS_SIZE={int(g['cursor_size'])}")
PY
)"
  gsettings set org.gnome.desktop.interface color-scheme "$GS_MODE" 2>/dev/null || true
  gsettings set org.gnome.desktop.interface font-name "$GS_FONT" 2>/dev/null || true
  gsettings set org.gnome.desktop.interface icon-theme "$GS_ICON" 2>/dev/null || true
  gsettings set org.gnome.desktop.interface cursor-theme "$GS_CUR" 2>/dev/null || true
  gsettings set org.gnome.desktop.interface cursor-size "$GS_SIZE" 2>/dev/null || true
fi

# Hot-reload live desktop components (zero logout required)
if [[ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]]; then
  hyprctl reload >/dev/null 2>&1 || true
fi
if [[ -n "${WAYLAND_DISPLAY:-}" ]]; then
  systemctl --user restart quickshell.service 2>/dev/null || true
  # mako disabled — Quickshell owns org.freedesktop.Notifications
fi
pkill -USR2 -x ghostty 2>/dev/null || true

ACTIVE_NAME="$(get_palette_name "$PALETTE")"
if [[ -n "${WAYLAND_DISPLAY:-}" ]] && command -v notify-send >/dev/null 2>&1; then
  notify-send "Theme Applied" "Active palette: $ACTIVE_NAME" 2>/dev/null || true
fi
echo "[OK] Theme applied: $ACTIVE_NAME"
