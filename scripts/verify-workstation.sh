#!/usr/bin/env bash
set -uo pipefail

PASS=0
FAIL=0
ok()   { echo -e "  \e[32m[PASS]\e[0m $1"; PASS=$((PASS + 1)); }
fail() { echo -e "  \e[31m[FAIL]\e[0m $1"; FAIL=$((FAIL + 1)); }

WS="$HOME/workstation"

echo "==================================================================="
echo "  ARCH WORKSTATION — MASTER VERIFICATION SUITE"
echo "  (Single Source of Truth: ~/workstation/)"
echo "==================================================================="

# -------------------------------------------------------------------
# GATE 1: Legacy Bloat, Swap/ZRAM & Orphan Cleanliness
# -------------------------------------------------------------------
echo -e "\n[GATE 1] Legacy Bloat, ZRAM & Orphan Cleanliness"

REMOVED_PKGS=(
  zram-generator waybar swappy awww inter-font papirus-icon-theme
  nwg-look fnm jdk21-openjdk qt5-wayland bibata-cursor-theme-bin
  catppuccin-gtk-theme-mocha yay-bin-debug
)
for pkg in "${REMOVED_PKGS[@]}"; do
  pacman -Qq "$pkg" &>/dev/null && fail "Legacy package still installed: $pkg" || ok "Package purged: $pkg"
done

[[ -z "$(swapon --show)" ]] && ok "Zero active swap / ZRAM" || fail "Swap/ZRAM still active"
grep -q 'zswap\.enabled=0' /proc/cmdline && fail "zswap.enabled=0 still in /proc/cmdline" || ok "Kernel cmdline clean (no zswap.enabled=0)"
grep -q 'zswap\.enabled=0' /boot/refind_linux.conf 2>/dev/null && fail "zswap.enabled=0 still in /boot/refind_linux.conf" || ok "/boot/refind_linux.conf clean"
[[ "$(pacman -Qdtq 2>/dev/null | wc -l)" -eq 0 ]] && ok "Zero orphan packages" || fail "Orphans detected: $(pacman -Qdtq | tr '\n' ' ')"
grep -q '!debug' /etc/makepkg.conf && ok "makepkg.conf has !debug" || fail "makepkg.conf missing !debug"

# -------------------------------------------------------------------
# GATE 2: Single-Source-of-Truth Stow Symlinks, Manifests & System
# -------------------------------------------------------------------
echo -e "\n[GATE 2] Stow Symlinks, Manifest Drift & System Parity"

BROKEN=$(find "$HOME/.config" "$HOME/.local/bin" -xtype l ! -name 'Singleton*' 2>/dev/null || true)
[[ -z "$BROKEN" ]] && ok "Zero broken symlinks in ~/.config and ~/.local/bin" || fail "Broken symlinks:\n$BROKEN"

STOW_TARGETS=(
  "$HOME/.Xresources"
  "$HOME/.zshrc"
  "$HOME/.zprofile"
  "$HOME/.hushlogin"
  "$HOME/.gitconfig"
  "$HOME/.config/hypr/hyprland.lua"
  "$HOME/.config/hypr/theme.lua"
  "$HOME/.config/hypr/hyprtoolkit.conf"
  "$HOME/.config/quickshell/shell.qml"
  "$HOME/.config/quickshell/Theme.qml"
  "$HOME/.config/workstation-calc/CalcTheme.qml"
  "$HOME/.config/fuzzel/fuzzel.ini"
  "$HOME/.config/mako/config"
  "$HOME/.config/ghostty/config"
  "$HOME/.config/starship.toml"
  "$HOME/.config/fastfetch/config.jsonc"
  "$HOME/.config/btop/themes/workstation.theme"
  "$HOME/.config/htop/htoprc"
  "$HOME/.config/glow/glow.yml"
  "$HOME/.config/glow/catppuccin-mocha.json"
  "$HOME/.config/fontconfig/fonts.conf"
  "$HOME/.config/yazi/theme.toml"
  "$HOME/.config/mpv/mpv.conf"
  "$HOME/.config/mpv/script-opts/uosc.conf"
  "$HOME/.config/swayimg/config.lua"
  "$HOME/.config/gtk-3.0/gtk.css"
  "$HOME/.config/gtk-4.0/gtk.css"
  "$HOME/.config/qt6ct/qt6ct.conf"
  "$HOME/.config/qt6ct/qss/minimal.qss"
  "$HOME/.config/Code/User/settings.json"
  "$HOME/.config/workstation/colors.env"
  "$HOME/.config/mise/config.toml"
  "$HOME/.config/wayland-wheeltani/config.toml"
  "$HOME/.config/mimeapps.list"
  "$HOME/.config/gtk-3.0/bookmarks"
  "$HOME/.config/Thunar/uca.xml"
  "$HOME/.config/systemd/user/quickshell.service"
  "$HOME/.config/systemd/user/owlmic.service"
  "$HOME/.config/systemd/user/wayland-wheeltani.service"
  "$HOME/.local/share/applications/antigravity.desktop"
  "$HOME/.local/share/applications/glow-viewer.desktop"
  "$HOME/.local/share/applications/workstation-calculator.desktop"
  "$HOME/.local/share/applications/thunar-bulk-rename.desktop"
  "$HOME/.local/share/applications/thunar-settings.desktop"
  "$HOME/.local/bin/screenshot.sh"
  "$HOME/.local/bin/theme-apply.sh"
  "$HOME/.local/bin/wallpaper-set.sh"
  "$HOME/.local/bin/rebind-key.py"
)
for target in "${STOW_TARGETS[@]}"; do
  real="$(readlink -f "$target" 2>/dev/null || true)"
  if [[ -e "$target" && "$real" == "$WS/modules/"* ]]; then
    ok "Stow target valid: ${target/#$HOME/~}"
  else
    fail "Not Stow-managed or broken: ${target/#$HOME/~}"
  fi
done

# Manifest drift == 0 (ignore comment and blank lines)
MANIFEST_DIFF=$(comm -3 \
  <(grep -hvE '^\s*(#|$)' "$WS/manifests/"{core,desktop,dev,fonts,aur}.txt | sort -u) \
  <(pacman -Qqe | sort -u) || true)
[[ -z "$MANIFEST_DIFF" ]] && ok "Package manifests match live pacman -Qqe (0 drift)" || fail "Manifest drift:\n$MANIFEST_DIFF"

# Key /etc parity checks
for pair in \
  "/etc/fonts/local.conf:$WS/system/etc/fonts/local.conf" \
  "/etc/keyd/default.conf:$WS/system/etc/keyd/default.conf" \
  "/etc/profile.d/freetype2.sh:$WS/system/etc/profile.d/freetype2.sh" \
  "/etc/modprobe.d/nvidia-power.conf:$WS/system/etc/modprobe.d/nvidia-power.conf" \
  "/etc/udev/rules.d/60-wayland-wheeltani.rules:$WS/system/etc/udev/rules.d/60-wayland-wheeltani.rules" \
  "/etc/systemd/journald.conf.d/00-limit.conf:$WS/system/etc/systemd/journald.conf.d/00-limit.conf" \
  "/etc/systemd/system/getty@tty1.service.d/autologin.conf:$WS/system/etc/systemd/system/getty@tty1.service.d/autologin.conf" \
  "/etc/systemd/system/mnt-vault.mount.d/10-shutdown-order.conf:$WS/system/etc/systemd/system/mnt-vault.mount.d/10-shutdown-order.conf"; do
  live="${pair%%:*}"
  repo="${pair#*:}"
  cmp -s "$live" "$repo" && ok "System synced: $live" || fail "System drift: $live != $repo"
done

# Vendored assets presence
for ap in \
  "$WS/assets/fonts/Geist" \
  "$WS/assets/fonts/JetBrainsMonoNerdFont" \
  "$WS/assets/icons/Bibata-Original-Ice" \
  "$WS/assets/icons/Colloid-Nord-Dark" \
  "$WS/assets/icons/default/index.theme" \
  "$WS/system/refind-minimal-black/theme.conf"; do
  [[ -e "$ap" ]] && ok "Asset vendored: ${ap/#$HOME/~}" || fail "Missing asset: ${ap/#$HOME/~}"
done

# -------------------------------------------------------------------
# GATE 3: 100% Theme, Token, Font, Cursor & Rubberband Consistency
# -------------------------------------------------------------------
echo -e "\n[GATE 3] Theme, Token, Font & Cursor Consistency"

eval "$(python3 - "$WS/theme/palette.toml" << 'PY'
import shlex, sys, tomllib
p = tomllib.load(open(sys.argv[1], "rb"))
t, g = p["typography"], p["geometry"]
font_spec = f"{t['ui_font']} {t['ui_weight']} {t['ui_size']}"
print(f"UI_FONT={shlex.quote(t['ui_font'])}")
print(f"UI_FONT_SPEC={shlex.quote(font_spec)}")
print(f"MONO_FONT={shlex.quote(t['mono_font'])}")
print(f"ICON_THEME={shlex.quote(g['icon_theme'])}")
print(f"CURSOR_THEME={shlex.quote(g['cursor_theme'])}")
PY
)"

# Zero hardcoded hex drift in non-generated module files
DRIFT=$(grep -rnIE '#[0-9A-Fa-f]{6}\b' "$WS/modules/" \
  --exclude-dir="uosc" --exclude-dir="fonts" --exclude-dir="icons" \
  --exclude="thumbfast.lua" \
  --exclude="theme.lua" --exclude="Theme.qml" --exclude="CalcTheme.qml" \
  --exclude="hyprlock.conf" --exclude="hyprtoolkit.conf" \
  --exclude="fuzzel.ini" --exclude="config" --exclude="workstation" \
  --exclude="workstation.theme" --exclude="workstation.xml" \
  --exclude="theme.toml" --exclude="config.lua" --exclude="uosc.conf" \
  --exclude="gtk.css" --exclude="minimal.qss" --exclude="settings.json" \
  --exclude="starship.toml" --exclude="colors.env" --exclude="catppuccin-mocha.json" \
  --exclude="close-dim.svg" --exclude="close-hover.svg" \
  --exclude="menu-dim.svg" --exclude="menu-hover.svg" 2>/dev/null || true)
[[ -z "$DRIFT" ]] && ok "Zero hardcoded hex drift in non-generated module files" || fail "Hardcoded hex found:\n$DRIFT"

# Ensure no malformed QML token substitutions
BAD_QML=$(grep -rnE '(Theme|CalcTheme)\.[a-zA-Z0-9_]+\.[0-9]' \
  "$WS/modules/quickshell/.config/quickshell" \
  "$WS/modules/calc/.config/workstation-calc" 2>/dev/null || true)
[[ -z "$BAD_QML" ]] && ok "Zero malformed QML token references" || fail "Bad QML tokens:\n$BAD_QML"

# Translucent rubberband rule present
grep -q 'rubberband' "$HOME/.config/gtk-3.0/gtk.css" && ok "GTK3 translucent rubberband rule present" || fail "GTK3 rubberband rule missing"
grep -q 'rubberband' "$HOME/.config/gtk-4.0/gtk.css" && ok "GTK4 translucent rubberband rule present" || fail "GTK4 rubberband rule missing"

# Typography Lock
SANS_MATCH="$(fc-match -f '%{family}' sans-serif 2>/dev/null || true)"
MONO_MATCH="$(fc-match -f '%{family}' monospace 2>/dev/null || true)"
echo "$SANS_MATCH" | grep -qi "$UI_FONT" && ok "UI Font locked: $SANS_MATCH" || fail "UI Font mismatch: $(fc-match sans-serif)"
echo "$MONO_MATCH" | grep -qi "$MONO_FONT" && ok "Mono Font locked: $MONO_MATCH" || fail "Mono Font mismatch: $(fc-match monospace)"

# Dual-format Cursor Lock
[[ -d "$HOME/.local/share/icons/$CURSOR_THEME/hyprcursors" ]] && ok "$CURSOR_THEME Hyprcursor present" || fail "Missing Hyprcursor dir"
[[ -d "$HOME/.local/share/icons/$CURSOR_THEME/cursors" ]]     && ok "$CURSOR_THEME XCursor present"    || fail "Missing XCursor dir"
grep -q "$CURSOR_THEME" "$HOME/.local/share/icons/default/index.theme" 2>/dev/null && ok "Default cursor index locked to $CURSOR_THEME" || fail "Default cursor index mismatch"

# GSettings Consistency
gsettings get org.gnome.desktop.interface font-name | grep -q "$UI_FONT_SPEC" && ok "GSettings font: $UI_FONT_SPEC" || fail "GSettings font mismatch"
gsettings get org.gnome.desktop.interface icon-theme | grep -q "$ICON_THEME" && ok "GSettings icons: $ICON_THEME" || fail "GSettings icon mismatch"
gsettings get org.gnome.desktop.interface cursor-theme | grep -q "$CURSOR_THEME" && ok "GSettings cursor: $CURSOR_THEME" || fail "GSettings cursor mismatch"
gsettings get org.gnome.desktop.interface gtk-enable-primary-paste | grep -q "false" && ok "Legacy middle-click paste disabled" || fail "Middle-click paste still enabled"

# VS Code minimalism checks
grep -q '"window.titleBarStyle": "native"' "$HOME/.config/Code/User/settings.json" && ok "VS Code titlebar stripped (native)" || fail "VS Code titlebar not native"
grep -q '"editorOverviewRuler.background": "#00000000"' "$HOME/.config/Code/User/settings.json" && ok "VS Code overview-ruler gutter hidden" || fail "VS Code overview-ruler gutter missing"

# -------------------------------------------------------------------
# GATE 4: Compositor, Services, Security & Storage Guardrails
# -------------------------------------------------------------------
echo -e "\n[GATE 4] Runtime Health, Services, Security & Storage Guardrails"

HYPR_ERR=$(hyprctl configerrors 2>/dev/null | grep -viE '^\s*(ok)?\s*$' || true)
[[ -z "$HYPR_ERR" ]] && ok "Hyprland 0.57 Lua config: 0 errors" || fail "Hyprland config errors:\n$HYPR_ERR"

for svc in quickshell.service gnome-keyring-daemon.socket wayland-wheeltani.service owlmic.service; do
  systemctl --user is-active --quiet "$svc" && ok "User service active: $svc" || fail "User service inactive: $svc"
done

systemctl is-enabled --quiet NetworkManager-wait-online.service 2>/dev/null && fail "NetworkManager-wait-online still enabled" || ok "NetworkManager-wait-online disabled"
[[ "$(systemctl --failed --no-legend | wc -l)" -eq 0 ]] && ok "Zero failed system units" || fail "Failed system units detected"
timedatectl show -p NTPSynchronized --value | grep -qx "yes" && ok "NTP UTC clock synchronized" || fail "NTP not synchronized"
[[ -f /etc/systemd/journald.conf.d/00-limit.conf ]] && ok "Journald capped at 100M" || fail "Journald cap missing"
grep -q 'directory = \*' "$HOME/.gitconfig" 2>/dev/null && fail "Broad safe.directory=* still in ~/.gitconfig" || ok "~/.gitconfig hardened (no wildcard safe.directory)"

for mnt in /mnt/vault /mnt/cold /mnt/media /mnt/archive; do
  mountpoint -q "$mnt" && ok "Storage mount intact: $mnt" || fail "Mount missing: $mnt"
done

for d in "$HOME/.gradle" "$HOME/.android"; do
  if [[ -d "$d" ]] && lsattr -d "$d" 2>/dev/null | awk '{print $1}' | grep -q 'C'; then
    ok "Btrfs nodatacow (+C) intact on ${d/#$HOME/~}"
  else
    fail "Missing +C flag or directory: ${d/#$HOME/~}"
  fi
done

echo -e "\n==================================================================="
echo -e "  RESULT: \e[32m$PASS PASSED\e[0m  |  \e[31m$FAIL FAILED\e[0m"
echo "==================================================================="
(( FAIL > 0 )) && exit 1 || exit 0
