#!/usr/bin/env bash
set -euo pipefail

WALL_DIR="$HOME/workstation/assets/wallpapers"
CURRENT_LINK="$WALL_DIR/current"
PALETTE="$HOME/workstation/theme/palette.toml"
THEME_APPLY="$HOME/.local/bin/theme-apply.sh"

mkdir -p "$WALL_DIR"

usage() {
  cat << 'HELP'
Usage: wallpaper-set.sh [OPTIONS | <image-path>]
  <image-path>  Copy to assets/wallpapers/YYYY-MM-DD.<ext>, set desktop + lock wallpaper, sync borders
  --pick        Pick a saved wallpaper via Fuzzel and sync border colors
  --list        List saved wallpapers and highlight the active one
  -h, --help    Show this help
HELP
}

TARGET=""
case "${1:-}" in
  -h|--help|"")
    usage
    exit 0
    ;;
  --list)
    CUR="$(readlink -f "$CURRENT_LINK" 2>/dev/null || true)"
    shopt -s nullglob
    for img in "$WALL_DIR"/*.{png,jpg,jpeg,webp,PNG,JPG,JPEG,WEBP}; do
      if [[ "$(readlink -f "$img")" == "$CUR" ]]; then
        echo "* $(basename "$img")"
      else
        echo "  $(basename "$img")"
      fi
    done
    exit 0
    ;;
  --pick)
    shopt -s nullglob
    FILES=()
    for img in "$WALL_DIR"/*.{png,jpg,jpeg,webp,PNG,JPG,JPEG,WEBP}; do
      FILES+=("$(basename "$img")")
    done
    [[ "${#FILES[@]}" -gt 0 ]] || { echo "[ERR] No wallpapers found in $WALL_DIR" >&2; exit 1; }
    CHOICE="$(printf '%s\n' "${FILES[@]}" | fuzzel --dmenu --minimal-lines --no-icons --lines=8 --width=38 --prompt="" --placeholder="Wallpaper..." || true)"
    [[ -n "$CHOICE" ]] || exit 0
    TARGET="$WALL_DIR/$CHOICE"
    ;;
  *)
    INPUT="$1"
    [[ -f "$INPUT" ]] || { echo "[ERR] Wallpaper file not found: $INPUT" >&2; exit 1; }
    IN_REAL="$(readlink -f "$INPUT")"
    WALL_REAL="$(readlink -f "$WALL_DIR")"
    if [[ "$IN_REAL" == "$WALL_REAL/"* ]]; then
      TARGET="$IN_REAL"
    else
      BASE="$(basename "$INPUT")"
      if [[ "$BASE" == *.* ]]; then
        EXT="${BASE##*.}"
        EXT="${EXT,,}"
      else
        EXT="png"
      fi
      STAMP="$(date +%Y-%m-%d)"
      TARGET="$WALL_DIR/${STAMP}.${EXT}"
      N=2
      while [[ -e "$TARGET" ]]; do
        TARGET="$WALL_DIR/${STAMP}-${N}.${EXT}"
        N=$((N + 1))
      done
      cp -f "$INPUT" "$TARGET"
      chmod 644 "$TARGET"
      echo "[OK]   Copied wallpaper to $TARGET"
    fi
    ;;
esac

# Update active wallpaper symlink (used by both swaybg and hyprlock)
ln -sfn "$(basename "$TARGET")" "$CURRENT_LINK"

# Extract harmonized active border, secondary accent, and inactive subtle border from the wallpaper
python3 - "$TARGET" "$PALETTE" << 'PY'
import colorsys, math, re, subprocess, sys
from pathlib import Path

img_path, pal_path = Path(sys.argv[1]), Path(sys.argv[2])

raw = subprocess.check_output(
    [
        "ffmpeg", "-v", "error", "-i", str(img_path),
        "-vf", "scale=96:54:flags=area",
        "-f", "rawvideo", "-pix_fmt", "rgb24", "-",
    ]
)

accent_bins = [[0.0, 0.0, 0.0, 0.0] for _ in range(36)]
bg_bins     = [[0.0, 0.0, 0.0, 0.0] for _ in range(36)]

for i in range(0, len(raw) - 2, 3):
    r, g, b = raw[i] / 255.0, raw[i + 1] / 255.0, raw[i + 2] / 255.0
    h, s, v = colorsys.rgb_to_hsv(r, g, b)
    idx = int(h * 36) % 36
    ang = h * 2.0 * math.pi
    ca, sa = math.cos(ang), math.sin(ang)

    if s >= 0.12 and 0.08 <= v <= 0.88:
        w = 0.25 + s
        bb = bg_bins[idx]
        bb[0] += w; bb[1] += ca * w; bb[2] += sa * w; bb[3] += s * w

    if s >= 0.22 and v >= 0.20:
        w = (s ** 1.6) * (0.35 + 0.65 * v)
        ab = accent_bins[idx]
        ab[0] += w; ab[1] += ca * w; ab[2] += sa * w; ab[3] += s * w

def bin_hs(b):
    return (math.atan2(b[2], b[1]) / (2.0 * math.pi)) % 1.0, (b[3] / b[0])

def hls_hex(h, l, s):
    r, g, b = colorsys.hls_to_rgb(h % 1.0, l, max(0.0, min(1.0, s)))
    return "#{:02X}{:02X}{:02X}".format(round(r * 255), round(g * 255), round(b * 255))

def hue_dist(h1, h2):
    d = abs(h1 - h2)
    return min(d, 1.0 - d)

ranked_acc = sorted(range(36), key=lambda k: accent_bins[k][0], reverse=True)
if accent_bins[ranked_acc[0]][0] > 0:
    h1, s1 = bin_hs(accent_bins[ranked_acc[0]])
    accent_hex = hls_hex(h1, 0.68, max(0.56, min(0.82, s1 * 1.08)))
else:
    h1, s1 = 0.59, 0.20
    accent_hex = hls_hex(h1, 0.70, 0.18)

h2, s2 = (h1 + 0.08) % 1.0, s1
for k in ranked_acc[1:]:
    if accent_bins[k][0] <= 0:
        break
    hk, sk = bin_hs(accent_bins[k])
    if hue_dist(h1, hk) >= (40.0 / 360.0):
        h2, s2 = hk, sk
        break
accent2_hex = hls_hex(h2, 0.74, max(0.58, min(0.85, s2 * 1.08)))

ranked_bg = sorted(range(36), key=lambda k: bg_bins[k][0], reverse=True)
if bg_bins[ranked_bg[0]][0] > 0:
    hb, sb = bin_hs(bg_bins[ranked_bg[0]])
    border_hex = hls_hex(hb, 0.25, max(0.24, min(0.42, sb * 0.68)))
else:
    border_hex = hls_hex(h1, 0.25, 0.08)

text = pal_path.read_text(encoding="utf-8")
for key, val in (("accent", accent_hex), ("accent_cyan", accent2_hex), ("border_subtle", border_hex)):
    text, n = re.subn(rf'^({re.escape(key)}\s*=\s*)"[^"]*"', rf'\1"{val}"', text, count=1, flags=re.M)
    assert n == 1, f"Key '{key}' not found in {pal_path}"

pal_path.write_text(text, encoding="utf-8")
print(f"[OK]   Synced border colors from {img_path.name}: active={accent_hex} | secondary={accent2_hex} | inactive={border_hex}")
PY

# Recompile all 14 targets & hot-reload Hyprland, Quickshell, Mako, Ghostty
"$THEME_APPLY"

# Swap live desktop wallpaper immediately
if [[ -n "${WAYLAND_DISPLAY:-}" ]]; then
  pkill -x swaybg 2>/dev/null || true
  sleep 0.2
  setsid -f swaybg -i "$CURRENT_LINK" -m fill >/dev/null 2>&1 </dev/null
  sleep 0.4
fi

echo "[OK]   Wallpaper active (desktop + lock screen): $(basename "$TARGET")"
