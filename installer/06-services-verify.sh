# Stage 06: Enable system/user services & run 4-gate verifier
echo "=== [06] Enabling Services & Verifying ==="

if [[ "$DRY_RUN" -eq 1 ]]; then
  echo "  [DRY RUN] Enable NetworkManager, keyd, quickshell.service, gnome-keyring-daemon.socket"
  echo "  [DRY RUN] Run ~/workstation/scripts/verify-workstation.sh"
  return 0 2>/dev/null || exit 0
fi

sudo systemctl enable --now NetworkManager.service 2>/dev/null || true
command -v keyd >/dev/null 2>&1 && sudo systemctl enable --now keyd.service 2>/dev/null || true
systemctl --user daemon-reload 2>/dev/null || true
systemctl --user enable quickshell.service gnome-keyring-daemon.socket 2>/dev/null || true

if [[ -x "$HOME/.cargo/bin/wayland-wheeltani" ]]; then
  systemctl --user enable wayland-wheeltani.service 2>/dev/null || true
else
  echo "  [NOTE] Install wayland-wheeltani (see docs/EXTERNAL-TOOLS.md) for universal middle-click autoscroll."
fi
if [[ -x "$HOME/.local/bin/owlmic" ]]; then
  systemctl --user enable owlmic.service 2>/dev/null || true
else
  echo "  [NOTE] Install owlmic (see docs/EXTERNAL-TOOLS.md) if using phone-as-mic."
fi

echo ""
bash "$HOME/workstation/scripts/verify-workstation.sh" || true
echo ""
echo "[DONE] Installation complete. Reboot to land directly in Hyprland on TTY1."
