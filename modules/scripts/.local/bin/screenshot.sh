#!/usr/bin/env bash
set -euo pipefail
source "$HOME/.config/workstation/colors.env"

OUT_DIR="/mnt/media/Captures/Screenshots"
mkdir -p "$OUT_DIR"
# Ensure writable even if Windows re-applies the Read-Only attribute for desktop.ini
[[ -w "$OUT_DIR" ]] || chmod u+w "$OUT_DIR" 2>/dev/null || true
FILE="$OUT_DIR/s-$(date +%Y%m%d-%H%M%S).png"
MODE="${1:-region}"

# Prevent overlapping invocations from racing on cursor:invisible / wayfreeze.
# Always close FD 9 (9>&-) before spawning child daemons like wl-copy so they
# cannot inherit and hold the lock forever.
LOCK_FILE="/tmp/workstation-screenshot.lock"
exec 9>"$LOCK_FILE"
flock -n 9 || exit 0

release_lock() {
  flock -u 9 2>/dev/null || true
  exec 9>&- 2>/dev/null || true
}

CLEANUP_FILES=()
CURSOR_HIDDEN=0

hide_cursor_sync() {
  local pos cx cy geom i

  # 1. Disable cursor globally (suppresses software cursor under no_hardware_cursors=true)
  CURSOR_HIDDEN=1
  hyprctl eval 'hl.config({ cursor = { invisible = true } })' >/dev/null 2>&1 || true

  # 2. Confirm Hyprland has applied cursor:invisible = true
  for i in 1 2 3 4 5 6 7 8 9 10 11 12; do
    if hyprctl getoption cursor:invisible 2>/dev/null | grep -q 'bool: true'; then
      break
    fi
    sleep 0.005
  done

  # 3. Pick a safe 1x1 probe pixel at the cursor position to flush compositor frames
  geom="0,0 1x1"
  pos="$(hyprctl cursorpos 2>/dev/null || true)"
  if [[ "$pos" =~ ^([0-9]+),[[:space:]]*([0-9]+)$ ]]; then
    cx="${BASH_REMATCH[1]}"
    cy="${BASH_REMATCH[2]}"
    geom="${cx},${cy} 1x1"
  fi

  # 4. Wait across real 60Hz frame intervals (~16.7ms each) so double/triple-buffered
  #    scanout no longer contains a stale software cursor frame before grim/wayfreeze capture
  for i in 1 2 3; do
    grim -g "$geom" -t ppm /dev/null 2>/dev/null \
      || grim -g "0,0 1x1" -t ppm /dev/null 2>/dev/null \
      || true
    sleep 0.025
  done
}

show_cursor() {
  if [[ "$CURSOR_HIDDEN" -eq 1 ]]; then
    hyprctl eval 'hl.config({ cursor = { invisible = false } })' >/dev/null 2>&1 || true
    CURSOR_HIDDEN=0
  fi
}

cleanup_all() {
  show_cursor
  release_lock
  if [[ "${#CLEANUP_FILES[@]}" -gt 0 ]]; then
    rm -f "${CLEANUP_FILES[@]}"
  fi
}
trap cleanup_all EXIT INT TERM

freeze_and_select() {
  local dest="$1"
  local clean_shot geom_file geom x y w h
  clean_shot="$(mktemp --suffix=.png)"
  geom_file="$(mktemp)"
  CLEANUP_FILES+=("$clean_shot" "$geom_file")

  # 1. Hide cursor and flush 3 real compositor frames so neither grim's clean capture
  #    nor wayfreeze's frozen overlay can ever bake in a stale software cursor.
  hide_cursor_sync
  grim "$clean_shot"

  # 2. Freeze the already-cursor-free screen; only restore the live cursor inside
  #    --after-freeze-cmd right before slurp opens its crosshair selection overlay.
  #    Killing $PPID closes wayfreeze immediately once slurp returns or is cancelled.
  wayfreeze --hide-cursor \
    --after-freeze-timeout 40 \
    --after-freeze-cmd "sh -c 'wf=\$PPID; trap \"kill \$wf 2>/dev/null || true\" EXIT; hyprctl eval \"hl.config({ cursor = { invisible = false } })\" >/dev/null 2>&1 || true; slurp -b \"\$1\" -c \"\$2\" -w 1 > \"\$3\"' _ '$SLURP_BG' '$SLURP_BORDER' '$geom_file'" \
    9>&- >/dev/null 2>&1 || true

  show_cursor
  geom="$(tr -d '\n' < "$geom_file")"
  [[ -n "$geom" ]] || return 1

  # Parse slurp geometry "X,Y WxH" and crop directly from the clean cursor-free capture
  if [[ "$geom" =~ ^([0-9]+),([0-9]+)[[:space:]]+([0-9]+)x([0-9]+)$ ]]; then
    x="${BASH_REMATCH[1]}"
    y="${BASH_REMATCH[2]}"
    w="${BASH_REMATCH[3]}"
    h="${BASH_REMATCH[4]}"
    ffmpeg -y -loglevel error -i "$clean_shot" -vf "crop=${w}:${h}:${x}:${y}" "$dest"
  else
    return 1
  fi
}

case "$MODE" in
  region)
    freeze_and_select "$FILE" || exit 0
    [[ -s "$FILE" ]] || exit 0
    release_lock
    wl-copy 9>&- < "$FILE"
    notify-send "Screenshot" "Region copied & saved" 9>&-
    ;;
  annotate)
    TMP="$(mktemp --suffix=.png)"
    CLEANUP_FILES+=("$TMP")
    freeze_and_select "$TMP" || exit 0
    [[ -s "$TMP" ]] || exit 0
    release_lock
    satty --filename "$TMP" --output-filename "$FILE" --copy-command wl-copy --early-exit 9>&-
    ;;
  full)
    hide_cursor_sync
    grim - | tee "$FILE" | wl-copy 9>&-
    show_cursor
    release_lock
    notify-send "Screenshot" "Fullscreen copied & saved" 9>&-
    ;;
  window)
    GEOM=$(hyprctl -j activewindow | jq -r 'select(.size != null) | "\(.at[0]),\(.at[1]) \(.size[0])x\(.size[1])"')
    [[ -n "$GEOM" ]] || exit 0
    hide_cursor_sync
    grim -g "$GEOM" - | tee "$FILE" | wl-copy 9>&-
    show_cursor
    release_lock
    notify-send "Screenshot" "Active window copied & saved" 9>&-
    ;;
  *)
    echo "Usage: $0 {region|annotate|full|window}" >&2
    exit 1
    ;;
esac
