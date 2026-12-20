# Antigravity Desktop Override (Wayland / Hyprland)

`/usr/bin/antigravity` is a direct symlink to `/opt/Antigravity/antigravity` and does not read `~/.config/electron-flags.conf` or `~/.config/code-flags.conf`. Without explicit flags, Antigravity falls back to XWayland (`--ozone-platform=x11`) on Hyprland with the NVIDIA GTX 1650, triggering repeated `GPU process gone (launch-failed, exitCode=1002)` warnings in `~/.config/Antigravity/logs/main.log` and elevated GPU-process CPU usage (~13%).

## Managed Files

- `modules/electron/.local/share/applications/antigravity.desktop`
  - Symlinked to `~/.local/share/applications/antigravity.desktop`
  - Overrides `/usr/share/applications/antigravity.desktop` with the same Wayland flags used in `modules/electron/.config/code-flags.conf`:
    - `--ozone-platform-hint=auto`
    - `--disable-features=WaylandWindowDecorations`
    - `--enable-features=OverlayScrollbar,WaylandLinuxDrmSyncobj`

## Apply / Verify

1. Fully quit and relaunch Antigravity from the app launcher.
2. Confirm native Wayland is active:
   - `ps -ef | grep -i "/opt/Antigravity/antigravity --type=gpu-process"` should show `--ozone-platform=wayland`.
3. If launching from a terminal or Hyprland keybind, pass the same flags manually.
4. If GPU crashes (`exitCode=1002`) or terminal stalls still occur, test launching with `--disable-gpu` as a fallback.
