#!/usr/bin/env bash
set -euo pipefail
CHOICE=$(printf "Lock\nSuspend\nLogout\nReboot\nShutdown" | fuzzel --dmenu --minimal-lines --no-icons --hide-prompt --lines=5 --width=22 || true)
case "$CHOICE" in
  Lock)     hyprlock ;;
  Suspend)  systemctl suspend ;;
  Logout)   hyprctl eval 'hl.dispatch(hl.dsp.exit())' ;;
  Reboot)   systemctl reboot ;;
  Shutdown) systemctl poweroff ;;
esac
