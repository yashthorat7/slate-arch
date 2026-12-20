# Keybindings & Shortcuts

> Auto-synced from live `hyprctl -j binds` by `sync/pull_from_system.py`.
> Caps Lock is remapped via `keyd`: **Tap = `Esc`** · **Hold = `Ctrl`**.

## Global (90 bindings)

| Shortcut | Action | Dispatcher | Flags |
| --- | --- | --- | --- |
| `SUPER + Return` | Terminal (Ghostty) | `HL.Dispatcher(exec_cmd)` | — |
| `SUPER + Space` | App Launcher | `HL.Dispatcher(exec_cmd)` | — |
| `SUPER + B` | Browser (Chrome) | `HL.Dispatcher(exec_cmd)` | — |
| `SUPER + BackSpace` | Toggle Top Bar | `HL.Dispatcher(exec_cmd)` | — |
| `SUPER + E` | TUI Explorer (Yazi) | `HL.Dispatcher(exec_cmd)` | — |
| `SUPER + SHIFT + E` | GUI Explorer (Thunar) | `HL.Dispatcher(exec_cmd)` | — |
| `SUPER + V` | Clipboard History | `HL.Dispatcher(exec_cmd)` | — |
| `SUPER + SHIFT + V` | Clear Clipboard | `HL.Dispatcher(exec_cmd)` | — |
| `XF86Calculator` | Calculator | `HL.Dispatcher(exec_cmd)` | — |
| `SUPER + Q` | Close Window | `HL.Dispatcher(close)` | — |
| `SUPER + A` | Toggle Maximize (with gaps) | `HL.Dispatcher(fullscreen)` | — |
| `SUPER + T` | Toggle Float | `HL.Dispatcher(float)` | — |
| `SUPER + C` | Center Floating Window | `HL.Dispatcher(center)` | — |
| `SUPER + O` | Pin Floating Window | `HL.Dispatcher(pin)` | — |
| `SUPER + D` | Toggle Split Orientation | `HL.Dispatcher(layout)` | — |
| `SUPER + SHIFT + P` | Toggle Pseudo-Tile | `HL.Dispatcher(pseudo)` | — |
| `ALT + Tab` | Cycle Window Focus | `HL.Dispatcher(cycle_next)` | — |
| `SUPER + H` | Focus left | `HL.Dispatcher(focus)` | — |
| `SUPER + Left` | Focus left | `HL.Dispatcher(focus)` | — |
| `SUPER + SHIFT + H` | Move left | `HL.Dispatcher(move)` | — |
| `SUPER + SHIFT + Left` | Move left | `HL.Dispatcher(move)` | — |
| `SUPER + ALT + H` | Swap left | `HL.Dispatcher(swap)` | — |
| `SUPER + ALT + Left` | Swap left | `HL.Dispatcher(swap)` | — |
| `SUPER + J` | Focus down | `HL.Dispatcher(focus)` | — |
| `SUPER + Down` | Focus down | `HL.Dispatcher(focus)` | — |
| `SUPER + SHIFT + J` | Move down | `HL.Dispatcher(move)` | — |
| `SUPER + SHIFT + Down` | Move down | `HL.Dispatcher(move)` | — |
| `SUPER + ALT + J` | Swap down | `HL.Dispatcher(swap)` | — |
| `SUPER + ALT + Down` | Swap down | `HL.Dispatcher(swap)` | — |
| `SUPER + K` | Focus up | `HL.Dispatcher(focus)` | — |
| `SUPER + Up` | Focus up | `HL.Dispatcher(focus)` | — |
| `SUPER + SHIFT + K` | Move up | `HL.Dispatcher(move)` | — |
| `SUPER + SHIFT + Up` | Move up | `HL.Dispatcher(move)` | — |
| `SUPER + ALT + K` | Swap up | `HL.Dispatcher(swap)` | — |
| `SUPER + ALT + Up` | Swap up | `HL.Dispatcher(swap)` | — |
| `SUPER + L` | Focus right | `HL.Dispatcher(focus)` | — |
| `SUPER + Right` | Focus right | `HL.Dispatcher(focus)` | — |
| `SUPER + SHIFT + L` | Move right | `HL.Dispatcher(move)` | — |
| `SUPER + SHIFT + Right` | Move right | `HL.Dispatcher(move)` | — |
| `SUPER + ALT + L` | Swap right | `HL.Dispatcher(swap)` | — |
| `SUPER + ALT + Right` | Swap right | `HL.Dispatcher(swap)` | — |
| `SUPER + CTRL + H` | Resize Left | `HL.Dispatcher(resize)` | repeat |
| `SUPER + CTRL + L` | Resize Right | `HL.Dispatcher(resize)` | repeat |
| `SUPER + CTRL + K` | Resize Up | `HL.Dispatcher(resize)` | repeat |
| `SUPER + CTRL + J` | Resize Down | `HL.Dispatcher(resize)` | repeat |
| `SUPER + CTRL + Left` | Resize Left | `HL.Dispatcher(resize)` | repeat |
| `SUPER + CTRL + Right` | Resize Right | `HL.Dispatcher(resize)` | repeat |
| `SUPER + CTRL + Up` | Resize Up | `HL.Dispatcher(resize)` | repeat |
| `SUPER + CTRL + Down` | Resize Down | `HL.Dispatcher(resize)` | repeat |
| `SUPER + minus` | Shrink Width | `HL.Dispatcher(resize)` | repeat |
| `SUPER + equal` | Expand Width | `HL.Dispatcher(resize)` | repeat |
| `SUPER + SHIFT + minus` | Shrink Height | `HL.Dispatcher(resize)` | repeat |
| `SUPER + SHIFT + equal` | Expand Height | `HL.Dispatcher(resize)` | repeat |
| `SUPER + 1` | Workspace 1 | `HL.Dispatcher(focus)` | — |
| `SUPER + SHIFT + 1` | Move to WS 1 | `HL.Dispatcher(move)` | — |
| `SUPER + ALT + 1` | Send Silently to WS 1 | `HL.Dispatcher(move)` | — |
| `SUPER + 2` | Workspace 2 | `HL.Dispatcher(focus)` | — |
| `SUPER + SHIFT + 2` | Move to WS 2 | `HL.Dispatcher(move)` | — |
| `SUPER + ALT + 2` | Send Silently to WS 2 | `HL.Dispatcher(move)` | — |
| `SUPER + 3` | Workspace 3 | `HL.Dispatcher(focus)` | — |
| `SUPER + SHIFT + 3` | Move to WS 3 | `HL.Dispatcher(move)` | — |
| `SUPER + ALT + 3` | Send Silently to WS 3 | `HL.Dispatcher(move)` | — |
| `SUPER + 4` | Workspace 4 | `HL.Dispatcher(focus)` | — |
| `SUPER + SHIFT + 4` | Move to WS 4 | `HL.Dispatcher(move)` | — |
| `SUPER + ALT + 4` | Send Silently to WS 4 | `HL.Dispatcher(move)` | — |
| `SUPER + 5` | Workspace 5 | `HL.Dispatcher(focus)` | — |
| `SUPER + SHIFT + 5` | Move to WS 5 | `HL.Dispatcher(move)` | — |
| `SUPER + ALT + 5` | Send Silently to WS 5 | `HL.Dispatcher(move)` | — |
| `SUPER + Tab` | Next Workspace | `HL.Dispatcher(focus)` | — |
| `SUPER + SHIFT + Tab` | Previous Workspace | `HL.Dispatcher(focus)` | — |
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
| `SUPER + ALT + Print` | Enter Capture Mode | `HL.Dispatcher(submap)` | — |

## CAPTURE (6 bindings)

| Shortcut | Action | Dispatcher | Flags |
| --- | --- | --- | --- |
| `R` | — | `HL.Dispatcher(exec_cmd)` | — |
| `A` | — | `HL.Dispatcher(exec_cmd)` | — |
| `W` | — | `HL.Dispatcher(exec_cmd)` | — |
| `F` | — | `HL.Dispatcher(exec_cmd)` | — |
| `V` | — | `HL.Dispatcher(exec_cmd)` | — |
| `Escape` | — | `HL.Dispatcher(submap)` | — |

## LAYOUT (4 bindings)

| Shortcut | Action | Dispatcher | Flags |
| --- | --- | --- | --- |
| `S` | — | `HL.Dispatcher(exec_cmd)` | — |
| `C` | — | `HL.Dispatcher(exec_cmd)` | — |
| `P` | — | `HL.Dispatcher(exec_cmd)` | — |
| `Escape` | — | `HL.Dispatcher(submap)` | — |

## RESIZE (12 bindings)

| Shortcut | Action | Dispatcher | Flags |
| --- | --- | --- | --- |
| `H` | — | `HL.Dispatcher(resize)` | repeat |
| `L` | — | `HL.Dispatcher(resize)` | repeat |
| `K` | — | `HL.Dispatcher(resize)` | repeat |
| `J` | — | `HL.Dispatcher(resize)` | repeat |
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
