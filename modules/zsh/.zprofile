if [[ -z "${WAYLAND_DISPLAY:-}" && -z "${DISPLAY:-}" && "$(tty)" == "/dev/tty1" ]]; then
  start-hyprland >/tmp/hyprland-session.log 2>&1
  _hl_rc=$?
  if [[ $_hl_rc -ne 0 ]]; then
    echo "Hyprland failed (exit $_hl_rc). Falling back to TTY shell."
    tail -n 25 /tmp/hyprland-session.log 2>/dev/null || true
  else
    clear
  fi
fi
