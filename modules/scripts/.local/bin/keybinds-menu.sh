#!/usr/bin/env bash
set -euo pipefail
mkdir -p "$HOME/workstation/docs"

LIST=$(hyprctl -j binds | jq -r '
  .[]
  | select(.mouse == false)
  | (if (.submap // "") != "" then "[\(.submap)] " else "" end) as $sm
  | (if (.description // "") != "" then .description else "\(.dispatcher) \(.arg)" end) as $label
  | "\($sm)\(.modmask) + \(.key)  →  \($label)"
' | sed -E \
  -e 's/^(\[[^]]+\] )?64 \+ /\1SUPER + /' \
  -e 's/^(\[[^]]+\] )?65 \+ /\1SUPER+SHIFT + /' \
  -e 's/^(\[[^]]+\] )?68 \+ /\1SUPER+CTRL + /' \
  -e 's/^(\[[^]]+\] )?72 \+ /\1SUPER+ALT + /' \
  -e 's/^(\[[^]]+\] )?8 \+ /\1ALT + /' \
  -e 's/^(\[[^]]+\] )?1 \+ /\1SHIFT + /' \
  -e 's/^(\[[^]]+\] )?0 \+ /\1/')

{
  echo "# Live Auto-Synced Keybinds"
  echo ""
  echo "$LIST" | sed 's/^/- /'
} > "$HOME/workstation/docs/KEYBINDS.md"

echo "$LIST" | fuzzel --dmenu --minimal-lines --no-icons --lines=14 --width=56 --prompt="" --placeholder="Keybinds..." >/dev/null || true
