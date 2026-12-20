#!/usr/bin/env bash
set -euo pipefail

export EDITOR="${EDITOR:-nvim}"
STYLE="$HOME/.config/glow/catppuccin-mocha.json"

# Internal mode: runs inside Ghostty terminal
if [ "${1:-}" = "--render" ]; then
  shift
  target="$1"
  cols="$(tput cols 2>/dev/null || echo 96)"
  width=$(( cols > 96 ? 92 : cols - 4 ))
  [ "$width" -lt 40 ] && width=40
  export CLICOLOR_FORCE=1
  glow -s "$STYLE" -w "$width" "$target" | less -R -~ -K --prompt="?e "
  exit 0
fi

GHOSTTY_ARGS=(
  --font-family="JetBrainsMono Nerd Font"
  --font-size=10.5
  --window-padding-x=28
  --window-padding-y=18
  --window-padding-balance=true
)

if [ "$#" -eq 0 ]; then
  exec ghostty "${GHOSTTY_ARGS[@]}" --title="Glow" -e glow -t -s "$STYLE"
fi

target="$1"
# Decode file:// URIs if a caller passes one
if [[ "$target" == file://* ]]; then
  target="$(python3 -c 'import sys, urllib.parse; print(urllib.parse.unquote(urllib.parse.urlparse(sys.argv[1]).path))' "$target")"
fi

if [ -f "$target" ]; then
  abs_target="$(realpath -- "$target")"
  dir="$(dirname -- "$abs_target")"
  name="$(basename -- "$abs_target")"
  exec ghostty "${GHOSTTY_ARGS[@]}" --working-directory="$dir" --title="$name" -e "$HOME/.local/bin/glow-view.sh" --render "$abs_target"
elif [ -d "$target" ]; then
  abs_dir="$(realpath -- "$target")"
  name="$(basename -- "$abs_dir")"
  exec ghostty "${GHOSTTY_ARGS[@]}" --working-directory="$abs_dir" --title="$name" -e glow -t -s "$STYLE" "$abs_dir"
else
  exec ghostty "${GHOSTTY_ARGS[@]}" --title="$target" -e "$HOME/.local/bin/glow-view.sh" --render "$target"
fi
