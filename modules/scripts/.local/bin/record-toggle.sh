#!/usr/bin/env bash
set -euo pipefail
OUT_DIR="/mnt/media/Captures"
mkdir -p "$OUT_DIR"
# Ensure writable even if Windows sets the Read-Only attribute on Captures
[[ -w "$OUT_DIR" ]] || chmod u+w "$OUT_DIR" 2>/dev/null || true
if pgrep -x gpu-screen-reco >/dev/null; then
  pkill -SIGINT -x gpu-screen-reco
  notify-send "Recording" "Saved to $OUT_DIR"
else
  FILE="$OUT_DIR/r-$(date +%Y%m%d-%H%M%S).mp4"
  gpu-screen-recorder -w screen -f 60 -a default_output -o "$FILE" >/dev/null 2>&1 &
  notify-send "Recording" "Started (NVENC 60fps)"
fi
