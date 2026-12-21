# Keybindings & Shortcuts

> Auto-synced from live `hyprctl -j binds` by `pull_from_system.py`.
> Caps Lock is remapped via `keyd`: **Tap = `Esc`** · **Hold = `Ctrl`**.

## Global (83 bindings)

| Shortcut | Action | Dispatcher | Flags |
| --- | --- | --- | --- |
| `SUPER + Return` | Terminal (Ghostty) | `HL.Dispatcher(exec_cmd)` | — |
| `SUPER + Space` | App Launcher | `HL.Dispatcher(exec_cmd)` | — |
| `SUPER + B` | Browser (Chrome) | `HL.Dispatcher(exec_cmd)` | — |
| `SUPER + grave` | Toggle Top Bar | `HL.Dispatcher(exec_cmd)` | — |
| `SUPER + E` | GUI Explorer (Thunar) | `HL.Dispatcher(exec_cmd)` | — |
| `SUPER + SHIFT + E` | TUI Explorer (Yazi) | `HL.Dispatcher(exec_cmd)` | — |
| `SUPER + V` | Clipboard History | `HL.Dispatcher(exec_cmd)` | — |
| `XF86Calculator` | Calculator | `HL.Dispatcher(exec_cmd)` | — |
| `SUPER + BackSpace` | Close Window | `HL.Dispatcher(close)` | — |
| `SUPER + F` | Toggle Maximize (with gaps) | `HL.Dispatcher(fullscreen)` | — |
| `SUPER + T` | Toggle Float | `HL.Dispatcher(float)` | — |
| `SUPER + C` | Center Floating Window | `HL.Dispatcher(center)` | — |
| `SUPER + O` | Pin Floating Window | `HL.Dispatcher(pin)` | — |
| `SUPER + D` | Toggle Split Orientation | `HL.Dispatcher(layout)` | — |
| `ALT + Tab` | Cycle Window Focus | `HL.Dispatcher(cycle_next)` | — |
| `SUPER + Left` | Focus left | `HL.Dispatcher(focus)` | — |
| `SUPER + SHIFT + Left` | Move left | `HL.Dispatcher(move)` | — |
| `SUPER + ALT + Left` | Swap left | `HL.Dispatcher(swap)` | — |
| `SUPER + Down` | Focus down | `HL.Dispatcher(focus)` | — |
| `SUPER + SHIFT + Down` | Move down | `HL.Dispatcher(move)` | — |
| `SUPER + ALT + Down` | Swap down | `HL.Dispatcher(swap)` | — |
| `SUPER + Up` | Focus up | `HL.Dispatcher(focus)` | — |
| `SUPER + SHIFT + Up` | Move up | `HL.Dispatcher(move)` | — |
| `SUPER + ALT + Up` | Swap up | `HL.Dispatcher(swap)` | — |
| `SUPER + Right` | Focus right | `HL.Dispatcher(focus)` | — |
| `SUPER + SHIFT + Right` | Move right | `HL.Dispatcher(move)` | — |
| `SUPER + ALT + Right` | Swap right | `HL.Dispatcher(swap)` | — |
| `SUPER + CTRL + Left` | Resize Left | `HL.Dispatcher(resize)` | repeat |
| `SUPER + CTRL + Right` | Resize Right | `HL.Dispatcher(resize)` | repeat |
| `SUPER + CTRL + Up` | Resize Up | `HL.Dispatcher(resize)` | repeat |
| `SUPER + CTRL + Down` | Resize Down | `HL.Dispatcher(resize)` | repeat |
| `SUPER + 1` | Workspace 1 | `HL.Dispatcher(focus)` | — |
| `SUPER + SHIFT + 1` | Move to WS 1 | `HL.Dispatcher(move)` | — |
| `SUPER + CTRL + 1` | Send Silently to WS 1 | `HL.Dispatcher(move)` | — |
| `SUPER + 2` | Workspace 2 | `HL.Dispatcher(focus)` | — |
| `SUPER + SHIFT + 2` | Move to WS 2 | `HL.Dispatcher(move)` | — |
| `SUPER + CTRL + 2` | Send Silently to WS 2 | `HL.Dispatcher(move)` | — |
| `SUPER + 3` | Workspace 3 | `HL.Dispatcher(focus)` | — |
| `SUPER + SHIFT + 3` | Move to WS 3 | `HL.Dispatcher(move)` | — |
| `SUPER + CTRL + 3` | Send Silently to WS 3 | `HL.Dispatcher(move)` | — |
| `SUPER + 4` | Workspace 4 | `HL.Dispatcher(focus)` | — |
| `SUPER + SHIFT + 4` | Move to WS 4 | `HL.Dispatcher(move)` | — |
| `SUPER + CTRL + 4` | Send Silently to WS 4 | `HL.Dispatcher(move)` | — |
| `SUPER + 5` | Workspace 5 | `HL.Dispatcher(focus)` | — |
| `SUPER + SHIFT + 5` | Move to WS 5 | `HL.Dispatcher(move)` | — |
| `SUPER + CTRL + 5` | Send Silently to WS 5 | `HL.Dispatcher(move)` | — |
| `SUPER + 6` | Workspace 6 | `HL.Dispatcher(focus)` | — |
| `SUPER + SHIFT + 6` | Move to WS 6 | `HL.Dispatcher(move)` | — |
| `SUPER + CTRL + 6` | Send Silently to WS 6 | `HL.Dispatcher(move)` | — |
| `SUPER + mouse_down` | Scroll Next Workspace | `HL.Dispatcher(focus)` | — |
| `SUPER + mouse_up` | Scroll Prev Workspace | `HL.Dispatcher(focus)` | — |
| `SUPER + S` | Toggle Scratchpad | `HL.Dispatcher(toggle_special)` | — |
| `SUPER + SHIFT + S` | Stash to Scratchpad | `HL.Dispatcher(move)` | — |
| `Print` | Freeze Region Screenshot | `HL.Dispatcher(exec_cmd)` | — |
| `SUPER + P` | Freeze Region Screenshot | `HL.Dispatcher(exec_cmd)` | — |
| `SHIFT + Print` | Freeze & Annotate (Satty) | `HL.Dispatcher(exec_cmd)` | — |
| `SUPER + Print` | Fullscreen Screenshot | `HL.Dispatcher(exec_cmd)` | — |
| `SUPER + SHIFT + Print` | Active Window Screenshot | `HL.Dispatcher(exec_cmd)` | — |
| `SUPER + X` | Lock Screen | `HL.Dispatcher(exec_cmd)` | — |
| `SUPER + Escape` | Power Menu | `HL.Dispatcher(exec_cmd)` | — |
| `SUPER + slash` | Live Keybinds Cheatsheet | `HL.Dispatcher(exec_cmd)` | — |
| `XF86AudioRaiseVolume` | Volume Up | `HL.Dispatcher(exec_cmd)` | repeat |
| `XF86AudioLowerVolume` | Volume Down | `HL.Dispatcher(exec_cmd)` | repeat |
| `XF86AudioMute` | Toggle Mute | `HL.Dispatcher(exec_cmd)` | — |
| `SUPER + mouse:272` | — | `HL.Dispatcher(drag)` | mouse |
| `SUPER + mouse:273` | — | `HL.Dispatcher(resize)` | mouse |
| `SUPER + R` | Enter Resize Mode | `HL.Dispatcher(submap)` | — |
| `SUPER + W` | Enter Layout Mode | `HL.Dispatcher(submap)` | — |
| `SUPER + CTRL + P` | Enter Capture Mode | `HL.Dispatcher(submap)` | — |
| `SUPER + SHIFT + BackSpace` | Force Kill Window | `HL.Dispatcher(kill)` | — |
| `SUPER + SHIFT + F` | Toggle True Fullscreen | `HL.Dispatcher(fullscreen)` | — |
| `SUPER + SHIFT + P` | Freeze & Annotate (Satty) | `HL.Dispatcher(exec_cmd)` | — |
| `SUPER + Tab` | Previous Workspace (Toggle) | `HL.Dispatcher(focus)` | — |
| `SUPER + period` | Next Workspace | `HL.Dispatcher(focus)` | — |
| `SUPER + comma` | Previous Workspace | `HL.Dispatcher(focus)` | — |
| `SHIFT + ALT + Tab` | Cycle Window Focus Backwards | `HL.Dispatcher(cycle_next)` | — |
| `SUPER + equal` | Calculator | `HL.Dispatcher(exec_cmd)` | — |
| `SUPER + 7` | Focus/Launch Antigravity | `HL.Dispatcher(exec_cmd)` | — |
| `SUPER + 8` | Focus/Launch VS Code | `HL.Dispatcher(exec_cmd)` | — |
| `SUPER + 9` | Focus/Launch Claude Desktop | `HL.Dispatcher(exec_cmd)` | — |
| `SUPER + F12` | Volume Up | `HL.Dispatcher(exec_cmd)` | repeat |
| `SUPER + F11` | Volume Down | `HL.Dispatcher(exec_cmd)` | repeat |
| `SUPER + F10` | Toggle Mute | `HL.Dispatcher(exec_cmd)` | — |

## CAPTURE (6 bindings)

| Shortcut | Action | Dispatcher | Flags |
| --- | --- | --- | --- |
| `R` | — | `HL.Dispatcher(exec_cmd)` | — |
| `A` | — | `HL.Dispatcher(exec_cmd)` | — |
| `W` | — | `HL.Dispatcher(exec_cmd)` | — |
| `F` | — | `HL.Dispatcher(exec_cmd)` | — |
| `V` | — | `HL.Dispatcher(exec_cmd)` | — |
| `Escape` | — | `HL.Dispatcher(submap)` | — |

## LAYOUT (3 bindings)

| Shortcut | Action | Dispatcher | Flags |
| --- | --- | --- | --- |
| `C` | — | `HL.Dispatcher(exec_cmd)` | — |
| `P` | — | `HL.Dispatcher(exec_cmd)` | — |
| `Escape` | — | `HL.Dispatcher(submap)` | — |

## RESIZE (8 bindings)

| Shortcut | Action | Dispatcher | Flags |
| --- | --- | --- | --- |
| `Left` | — | `HL.Dispatcher(resize)` | repeat |
| `Right` | — | `HL.Dispatcher(resize)` | repeat |
| `Up` | — | `HL.Dispatcher(resize)` | repeat |
| `Down` | — | `HL.Dispatcher(resize)` | repeat |
| `0` | — | `HL.Dispatcher(exec_cmd)` | — |
| `equal` | — | `HL.Dispatcher(exec_cmd)` | — |
| `Escape` | — | `HL.Dispatcher(submap)` | — |
| `Return` | — | `HL.Dispatcher(submap)` | — |

## Ghostty Terminal Shortcuts

| Shortcut | Action |
| --- | --- |
| `Ctrl + C` | Smart copy (when selected) or SIGINT |
| `Ctrl + V` / `Right-Click` | Paste from clipboard |
| `Ctrl + Shift + T` / `W` | New tab / close surface |
| `Ctrl + Shift + D` / `E` | Split right / split down |
| `Alt + H/J/K/L` | Focus split left/down/up/right |
| `Alt + Shift + H/J/K/L` | Resize split |
| `Ctrl + Shift + Z` / `=` | Zoom / equalize splits |
| `Ctrl + Shift + P` | Command palette |

## Swayimg Image Viewer

| Key | Action |
| --- | --- |
| `H` / `L` | Previous / next image |
| `Q` / `Esc` | Quit |
