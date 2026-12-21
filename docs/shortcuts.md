# Master Shortcuts & Navigation Reference

Complete reference for every shortcut, mouse gesture, modal submap, IPC command, and navigation key available on this Arch Linux + Hyprland + Quickshell workstation.

> **Sources of Truth**
> - Live Hyprland binds are auto-exported to [`docs/KEYBINDS.md`](./KEYBINDS.md) by `sync/keybinds.py` (100 live binds: 83 Global + 8 `RESIZE` + 3 `LAYOUT` + 6 `CAPTURE`).
> - This document expands on that with **exact descriptions**, **top bar & popup interactions**, **mouse gestures**, **configured app bindings**, **shell navigation**, **default IDE/browser/media shortcuts**, and **conflict notes**.
> - Shortcuts verified directly from repository configs are marked cleanly; app-default shortcuts (where no custom keymap overrides them) are noted as **defaults** so you always know what is custom vs. built-in.

---

## Quick Legend & Modifier Architecture

| Modifier / Key | Symbol / Config | Role in This Setup |
| --- | --- | --- |
| **Super** (Windows/Meta) | `SUPER` | Window manager, workspaces, launchers, screenshots, system actions |
| **Caps Lock** (`keyd`) | `overload(control, esc)` | **Tap = `Esc`** · **Hold = `Ctrl`** (system-wide via `/etc/keyd/default.conf`) |
| **Shift** | `SHIFT` | Secondary/destructive variant (move instead of focus, reverse cycle, annotate, clear) |
| **Alt** | `ALT` | Window cycling (`Alt+Tab`), swapping windows (`Super+Alt+...`), Ghostty split navigation |
| **Ctrl** | `CTRL` | App shortcuts, terminal control, `Super+Ctrl+...` direct resize |
| **Leader (Neovim)** | `Space` | `vim.g.mapleader = " "` |

---

## 1. System-Level & Hardware Behavior

| Component | Behavior / Shortcut | Source |
| --- | --- | --- |
| **Caps Lock** | Tap → `Escape` · Hold → `Control` | `system/etc/keyd/default.conf` |
| **Auto-lock (idle)** | Locks session with `hyprlock` after **300 s (5 min)** of inactivity | `modules/hypr/.config/hypr/hypridle.conf` |
| **Monitor off (idle)** | Turns display off (`DPMS off`) after **600 s (10 min)**; wakes on any input | `modules/hypr/.config/hypr/hypridle.conf` |
| **Sleep / Resume** | Locks before sleep; runs `DPMS on` on wake | `modules/hypr/.config/hypr/hypridle.conf` |
| **Lock Screen (`hyprlock`)** | Password-only (`immediate_render = true`), cursor hidden. Type password + `Enter`; `Esc`/`Ctrl+U` clears input | `modules/hypr/.config/hypr/hyprlock.conf` |
| **Mouse Wheel Smoothing** | `wayland-wheeltani` active for `2.4G Wireless Mouse` (`1ea7:0067`) | `modules/wayland-wheeltani/.config/wayland-wheeltani/config.toml` |
| **Clipboard Daemon** | `wl-paste` automatically watches text & images and stores them in `cliphist` | `modules/hypr/.config/hypr/hyprland.lua` |

---

## 2. Hyprland — Global Keybindings (83 Live Binds)

Defined in [`modules/hypr/.config/hypr/binds.lua`](../modules/hypr/.config/hypr/binds.lua) and `binds_extra.lua` (live).

### Core Apps & Utilities

| Shortcut | Action | Command / Dispatcher |
| --- | --- | --- |
| `Super + Return` | Open Terminal (Ghostty) | `ghostty` |
| `Super + Space` | Toggle App Launcher | `qs ipc call launcher toggle` |
| `Super + B` | Open Browser (Google Chrome) | `google-chrome-stable` |
| `` Super + ` `` (`grave`) | Toggle Top Bar visibility | `qs ipc call bar toggle` |
| `Super + E` | Open GUI File Explorer (Thunar) at `~/yash` | `thunar ~/yash` |
| `Super + Shift + E` | Open TUI File Explorer (Yazi) | `ghostty -e yazi` |
| `Super + V` | Toggle Clipboard History popup | `qs ipc call clipboard toggle` |
| `Super + =` (`equal`) | Open Workstation Calculator (Qt6 QML) | `~/.local/bin/workstation-calc.sh` |
| `XF86Calculator` | Open Workstation Calculator (Qt6 QML) | `~/.local/bin/workstation-calc.sh` |

### App Keys (Focus-or-Launch)

Uses `~/.local/bin/focus-or-run.sh` (focuses existing window if running, launches otherwise).

| Shortcut | App | Match (class regex) | Launch Command |
| --- | --- | --- | --- |
| `Super + 7` | Antigravity | `^antigravity$` | `gtk-launch antigravity` |
| `Super + 8` | VS Code | `^code$` | `code` |
| `Super + 9` | Claude Desktop | `^(com\.anthropic\.Claude\|claude)$` | `claude-desktop` |

### Window Control & State

| Shortcut | Action | Notes |
| --- | --- | --- |
| `Super + BackSpace` | Close focused window (graceful) | `Super + Q` is intentionally unbound |
| `Super + Shift + BackSpace` | Force-kill focused window (`SIGKILL`) | For frozen/unresponsive apps |
| `Super + F` | Toggle Maximize (keeps top bar & 4 px gaps) | `Super + A` is intentionally unbound |
| `Super + Shift + F` | Toggle True Fullscreen (hides top bar & gaps) | — |
| `Super + T` | Toggle Floating mode | Floating windows pop in from center |
| `Super + C` | Center active floating window | Works on floating windows |
| `Super + O` | Pin floating window across all workspaces | — |
| `Super + D` | Toggle dwindle split orientation (horizontal ↔ vertical) | — |
| `Alt + Tab` | Cycle focus to next window | — |
| `Alt + Shift + Tab` | Cycle focus to previous window | — |

### Directional Focus, Move, Swap & Resize (Arrow keys only)

`HJKL` directional duplicates and `Super + -/=` resize binds are retired. Use Arrow keys for all directional window actions (or `Super + R` to enter `RESIZE` mode).

| Direction | Focus | Move Window | Swap Window | Resize (±40 px, repeatable) |
| --- | --- | --- | --- | --- |
| **Left** | `Super + Left` | `Super + Shift + Left` | `Super + Alt + Left` | `Super + Ctrl + Left` |
| **Down** | `Super + Down` | `Super + Shift + Down` | `Super + Alt + Down` | `Super + Ctrl + Down` |
| **Up** | `Super + Up` | `Super + Shift + Up` | `Super + Alt + Up` | `Super + Ctrl + Up` |
| **Right** | `Super + Right` | `Super + Shift + Right` | `Super + Alt + Right` | `Super + Ctrl + Right` |

### Workspaces (1–6) & Scratchpad

| Shortcut | Action |
| --- | --- |
| `Super + 1` … `6` | Switch to workspace 1–6 |
| `Super + Shift + 1` … `6` | Move active window to workspace 1–6 **and follow** |
| `Super + Ctrl + 1` … `6` | Send active window **silently** to workspace 1–6 (stay on current WS) |
| `Super + Tab` | Toggle **previous workspace** (`previous`) |
| `Super + .` (`period`) | Next occupied/relative workspace (`e+1`) |
| `Super + ,` (`comma`) | Previous workspace (`e-1`) |
| `Super + Scroll Down` | Next workspace (`e+1`) |
| `Super + Scroll Up` | Previous workspace (`e-1`) |
| `Super + S` | Toggle Scratchpad (`special:magic`) |
| `Super + Shift + S` | Move/stash active window into Scratchpad (`special:magic`) |

> **Workspace 5** uses the horizontal **scrolling** layout (`hl.workspace_rule({ workspace = "5", layout = "scrolling" })`), ideal for docs and logs.

### Screenshots (Instant-Freeze, Compositor-Intercepted)

Uses `~/.local/bin/screenshot.sh` (freezes screen so open menus & tooltips stay intact).

| Shortcut | Action |
| --- | --- |
| `Print` | Freeze region screenshot |
| `Super + P` | Freeze region screenshot (alias) |
| `Super + Shift + P` | Freeze region & annotate in **Satty** (no `Print` key needed) |
| `Shift + Print` | Freeze region & annotate in **Satty** (bonus) |
| `Super + Print` | Fullscreen screenshot |
| `Super + Shift + Print` | Active window screenshot |

### Session, Power & Cheatsheet

| Shortcut | Action | Notes |
| --- | --- | --- |
| `Super + X` | Lock screen (`hyprlock`) | Bound on `X` to keep `HJKL` conflict-free |
| `Super + Escape` | Toggle Power Menu (keyboard mode active) | Opens Quickshell `PowerPopup` |
| `Super + /` (`slash`) | Toggle Live Keybinds Cheatsheet (with inline rebind!) | Opens Quickshell `KeybindsPopup` |

### Audio Media Keys

| Shortcut | Action | Notes |
| --- | --- | --- |
| `XF86AudioRaiseVolume` / `Super + F12` | Volume +5% (capped at 100%) | Repeatable (`wpctl set-volume -l 1.0`) |
| `XF86AudioLowerVolume` / `Super + F11` | Volume −5% | Repeatable |
| `XF86AudioMute` / `Super + F10` | Toggle mute | `wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle` |

### Mouse Window Manipulation

| Gesture | Action |
| --- | --- |
| `Super + Left-Click & Drag` (`mouse:272`) | Drag / move window |
| `Super + Right-Click & Drag` (`mouse:273`) | Resize window |

### Modal Submap Triggers

| Shortcut | Submap Entered | Exit Keys |
| --- | --- | --- |
| `Super + R` | `RESIZE` | `Esc` or `Return` (also auto-resets on `0`/`=`) |
| `Super + W` | `LAYOUT` | `Esc` (also auto-resets after action) |
| `Super + Ctrl + P` | `CAPTURE` | `Esc` (also auto-resets after action) |

The active submap is displayed as `[RESIZE]`, `[LAYOUT]`, or `[CAPTURE]` on the left side of the Quickshell top bar.

---

## 3. Hyprland — Modal Submaps (17 Live Binds)

### `RESIZE` Mode — Enter with `Super + R` (8 binds)

| Key | Action | Flags |
| --- | --- | --- |
| `Left` | Shrink width (`-35 px`) | repeat |
| `Right` | Expand width (`+35 px`) | repeat |
| `Up` | Shrink height (`-35 px`) | repeat |
| `Down` | Expand height (`+35 px`) | repeat |
| `0` or `=` (`equal`) | Equalize split ratio (`splitratio exact 1`) & exit mode | auto-reset |
| `Escape` or `Return` | Exit `RESIZE` mode | — |

### `LAYOUT` Mode — Enter with `Super + W` (3 binds)

| Key | Action |
| --- | --- |
| `C` | Toggle workspace layout between `dwindle` ↔ `scrolling` & exit mode |
| `P` | Toggle pseudo-tile on active window & exit mode |
| `Escape` | Exit `LAYOUT` mode |

### `CAPTURE` Mode — Enter with `Super + Ctrl + P` (6 binds)

| Key | Action |
| --- | --- |
| `R` | Region screenshot (`screenshot.sh region`) & exit mode |
| `A` | Region screenshot & annotate with Satty (`screenshot.sh annotate`) & exit mode |
| `W` | Active window screenshot (`screenshot.sh window`) & exit mode |
| `F` | Fullscreen screenshot (`screenshot.sh full`) & exit mode |
| `V` | Toggle screen recording (`record-toggle.sh`, NVENC 60 fps) & exit mode |
| `Escape` | Exit `CAPTURE` mode |

---

## 4. Automatic Window Rules & Navigation Behavior

From [`modules/hypr/.config/hypr/rules.lua`](../modules/hypr/.config/hypr/rules.lua):

- **Solo-Window 50% Centering:** A single normal window on a workspace automatically centers at ~50% screen area (`1280×792`) with a `popin 80%` animation. Press `Super + F` to toggle maximized (`1920×1056` usable area with top bar & 4 px gaps).
- **Auto Side-by-Side Pair:** When opening a 2nd tiled window that stacks vertically, it automatically toggles split to side-by-side.
- **Auto-Maximize Last Window:** When closing or moving a window leaves 1 lone tiled window, it stays maximized until toggled with `Super + F`.
- **Auto-Float Matrix:**
  - File dialogs (`xdg-desktop-portal-gtk`, `Open File`, `Save File`, `Select Folder`, `All Files`): float, center, `960×640`
  - `Picture-in-Picture`: float, pin, keep aspect ratio, `480×270`, bottom-right corner
  - Chrome Task Manager / DevTools: float, center, `1080×700`
  - `pavucontrol`, `nm-connection-editor`, `hyprpolkitagent`: float, center, `720×500`
  - Thunar `File Operation Progress` / `Rename*`: float, center
  - `swayimg`: float, center, `1200×760`
  - `mpv`: inhibits idle while focused
- **Client maximize requests suppressed:** Apps cannot force-maximize themselves on launch; `Super + F` always works.

---

## 5. Quickshell Top Bar & Popups

Defined in [`modules/quickshell/.config/quickshell/`](../modules/quickshell/.config/quickshell/).

### Top Bar Mouse & Wheel Actions

| Element | Left-Click | Right-Click | Middle-Click | Scroll Wheel |
| --- | --- | --- | --- | --- |
| **Workspace pill (`1`–`5`)** | Activate workspace | — | — | — |
| **Date / Time / Day** (center) | Toggle Calendar, Clock, Timer, Stopwatch & Alarms drawer | — | — | — |
| **CPU %** | Toggle CPU/RAM drawer | Launch `btop` (falls back to `htop`/`btm`/`top`) in Ghostty | — | — |
| **RAM GB** | Toggle CPU/RAM drawer | Launch `htop` (falls back to `btop`/`btm`/`top`) in Ghostty | — | — |
| **Speaker icon** | Toggle mute | Toggle Audio drawer | — | ±5% volume |
| **Volume slider** | Click = Audio drawer; Drag = set volume | Toggle Audio drawer | — | ±5% volume |
| **Wi-Fi icon** | Toggle Wi-Fi drawer (hover shows SSID & ↓/↑ speed) | — | — | — |
| **Notification bell** | Toggle Notifications drawer | Toggle **Do Not Disturb (DND)** | Toggle **Do Not Disturb (DND)** | — |
| **Power icon** | Toggle Power drawer | — | — | — |

### Quickshell IPC Commands (usable from terminal or custom binds)

| Command | Action |
| --- | --- |
| `qs ipc call launcher toggle` / `open` / `close` | App launcher |
| `qs ipc call clipboard toggle` / `open` / `close` / `clear` | Clipboard history |
| `qs ipc call keybinds toggle` / `open` / `close` | Live keybinds cheatsheet |
| `qs ipc call bar toggle` / `reveal` / `hide` | Top bar visibility |
| `qs ipc call bar togglePower` | Power menu (keyboard mode) |

### Inside App Launcher (`Super + Space`)

| Key | Action |
| --- | --- |
| *Type* | Fuzzy search apps (name, generic name, comment, ID, keywords) |
| `Enter` | Launch selected app |
| `↑` / `↓` | Move selection up / down one row (2 columns) |
| `←` / `→` | Move selection left / right (when cursor is at start/end of query) |
| `Tab` / `Shift + Tab` | Next / previous app |
| `Page Up` / `Page Down` | Jump 4 rows (8 items) |
| `Esc` | Close launcher |

### Inside Clipboard History (`Super + V`)

| Key / Gesture | Action |
| --- | --- |
| *Type* | Filter clipboard history |
| `Enter` | Copy selected item back to clipboard & close |
| `↑` / `↓` / `Tab` / `Shift + Tab` | Move selection |
| `Page Up` / `Page Down` | Jump 6 items |
| `Delete` or `Ctrl + D` | Delete selected entry |
| `Ctrl + Shift + Backspace` | Clear **all** clipboard history |
| *Drag row* | Reorder items (when search query is empty) |
| `Esc` | Close popup |

### Inside Live Keybinds Cheatsheet (`Super + /`)

| Key | Action |
| --- | --- |
| *Type* | Fuzzy search bindings by description, submap, or key combo |
| `↑` / `↓` / `Tab` / `Shift + Tab` | Move selection |
| `Page Up` / `Page Down` | Jump 8 rows |
| `Enter` | **Start live inline rebind** for selected shortcut (press new combo to save; `Esc` cancels) |
| `Esc` | Close popup (or cancel rebind if recording) |

### Inside Power Menu (`Super + Escape`)

| Key | Action |
| --- | --- |
| `↑` / `↓` | Cycle Lock → Suspend → Logout → Reboot → Shutdown |
| `Enter` | Execute selected action |
| `Esc` | Close menu |

### Inside Calendar / Timer / Stopwatch / Alarms Drawer

- **Timer display:** Scroll wheel adjusts timer duration; buttons `-1m`, `Start/Pause`, `Reset`, `+1m`.
- **Alarm hour / minute pickers:** Click or scroll wheel to change values; click `AM/PM` to toggle.
- **Calendar header:** Click `<` / `>` to step months; click month/year to jump back to today.

---

## 6. Ghostty Terminal

Configured in [`modules/ghostty/.config/ghostty/config`](../modules/ghostty/.config/ghostty/config).

### Custom Configured Shortcuts

| Shortcut | Action |
| --- | --- |
| `Ctrl + C` | **Smart copy** when text is selected; otherwise sends `SIGINT` |
| `Ctrl + V` | Paste from clipboard |
| `Ctrl + Shift + C` | Copy selection to clipboard (plain) |
| `Ctrl + Shift + V` | Paste from clipboard |
| `Right-Click` | Paste from clipboard (no context menu) |
| `Ctrl + Shift + T` | New tab |
| `Ctrl + Shift + W` | Close surface (split or tab) |
| `Ctrl + Shift + D` | Split right |
| `Ctrl + Shift + E` | Split down |
| `Ctrl + Shift + Z` | Toggle split zoom |
| `Ctrl + Shift + =` | Equalize splits |
| `Alt + H` / `J` / `K` / `L` | Focus split left / down / up / right |
| `Alt + Shift + H` / `J` / `K` / `L` | Resize split left / down / up / right (15 px) |
| `Ctrl + Shift + P` | Toggle Ghostty command palette |

### Built-In Ghostty Defaults (still active)

| Shortcut | Action |
| --- | --- |
| `Ctrl + Shift + F` | Search terminal scrollback |
| `Ctrl + Tab` / `Ctrl + Shift + Tab` | Next / previous tab |
| `Alt + 1` … `9` | Jump to tab 1–9 |
| `Ctrl + +` / `Ctrl + -` / `Ctrl + 0` | Increase / decrease / reset font size |
| `Ctrl + Shift + ,` | Reload Ghostty config |

---

## 7. Workstation Calculator (`XF86Calculator`)

Configured in [`modules/calc/.config/workstation-calc/main.qml`](../modules/calc/.config/workstation-calc/main.qml).

| Shortcut | Action |
| --- | --- |
| `0`–`9`, `.`, `+`, `-`, `*`, `/`, `(`, `)`, `%`, `^` | Type expression directly |
| `Enter` / `=` | Evaluate expression |
| `Backspace` | Delete last character |
| `Esc` / `Delete` | Clear all |
| `Ctrl + C` | Copy current result / expression |
| `Ctrl + V` | Paste from clipboard |
| `S` | Toggle Scientific mode |
| `P` | Toggle Programmer mode |
| `H` | Toggle History drawer (when window < 640 px wide) |
| `D` | Toggle Degrees ↔ Radians (in Scientific mode) |

---

## 8. Zsh, Readline, FZF & Shell Aliases

Configured in [`modules/zsh/.zshrc`](../modules/zsh/.zshrc).

### Line Editing & History Navigation (Zsh / Readline defaults)

| Shortcut | Action |
| --- | --- |
| `Ctrl + A` / `Home` | Jump to start of line |
| `Ctrl + E` / `End` | Jump to end of line |
| `Ctrl + ←` / `Ctrl + →` | Jump backward / forward one word |
| `Alt + B` / `Alt + F` | Jump backward / forward one word |
| `Ctrl + W` | Delete previous word |
| `Alt + D` | Delete next word |
| `Ctrl + U` | Clear from cursor to start of line |
| `Ctrl + K` | Clear from cursor to end of line |
| `Ctrl + L` | Clear screen |
| `Ctrl + R` | **FZF fuzzy history search** |
| `Ctrl + T` | **FZF fuzzy file path picker** |
| `Alt + C` | **FZF fuzzy `cd` into subdirectory** |
| `Tab` | `fzf-tab` interactive completion menu |
| `→` / `End` | Accept `zsh-autosuggestions` inline suggestion |
| `Ctrl + D` | Exit shell (on empty line) |
| `Ctrl + Z` | Suspend foreground job (`fg` to resume) |

### Custom Vault & TUI Aliases / Functions

| Alias / Command | Action |
| --- | --- |
| `ls` / `ll` | `eza --icons` (ignores Windows metadata) / long listing with hidden files |
| `cat` | `bat --paging=never` |
| `v` | `nvim` |
| `p` | `z /mnt/vault/projects` |
| `pw` / `pm` / `pai` / `psys` | `z` into `web`, `mobile`, `ai-tools`, `systems` |
| `vlt` / `cld` | `z /mnt/vault` / `z /mnt/cold` |
| `yp` | `yazi /mnt/vault/projects` |
| `ff` / `sys` | `fastfetch` |
| `matrix` | `cmatrix -abC blue` |
| `clock` | Centered digital clock (`q` or `Ctrl+C` to exit) |

---

## 9. Neovim (`nvim` / `v`)

Configured in `~/.config/nvim/init.lua` (`mapleader = Space`, `clipboard = unnamedplus`, `number`, `relativenumber`, 2-space indent). Uses standard Vim motions:

| Category | Shortcut | Action |
| --- | --- | --- |
| **Modes** | `i` / `a` / `o` / `O` | Insert / append / open line below / above |
| **Modes** | `Esc` (or **tap `Caps Lock`**) | Return to Normal mode |
| **Modes** | `v` / `V` / **`Ctrl + Q`** | Visual / Visual Line / Visual Block (use `Ctrl+Q` in Ghostty since `Ctrl+V` pastes) |
| **Motion** | `h` `j` `k` `l` | Left / down / up / right |
| **Motion** | `w` / `b` / `e` | Next word / prev word / end of word |
| **Motion** | `0` / `^` / `$` | Start of line / first non-blank / end of line |
| **Motion** | `gg` / `G` / `{n}G` | Top / bottom / line `n` |
| **Motion** | `Ctrl + D` / `Ctrl + U` | Half-page down / up (centered with `zz` if desired) |
| **Edit** | `dd` / `yy` / `p` / `P` | Delete (cut) line / yank (copy) line / paste after / before |
| **Edit** | `u` / `Ctrl + R` | Undo / redo |
| **Edit** | `ciw` / `di"` / `yi)` | Change word / delete inside quotes / yank inside parens |
| **Search** | `/` / `?` / `n` / `N` | Search forward / backward / next / previous match |
| **Splits** | `Ctrl + W` then `h`/`j`/`k`/`l` | Move between Vim splits (`v` vertical, `s` horizontal, `q` close) |
| **Files** | `:w` / `:q` / `:wq` / `:q!` | Save / quit / save & quit / force quit |

---

## 10. Yazi (TUI File Manager — `Super + Shift + E`)

Configured in [`modules/yazi/.config/yazi/yazi.toml`](../modules/yazi/.config/yazi/yazi.toml) (`ratio = [1, 3, 3]`, natural sort, dirs first, `.md` opens with **Glow**). Standard Yazi defaults:

| Shortcut | Action |
| --- | --- |
| `h` / `j` / `k` / `l` (or Arrows) | Parent dir / down / up / enter dir or open file |
| `g` then `g` / `G` | Jump to top / bottom |
| `g` then `h` / `c` / `d` | Go to `~` / `~/.config` / `~/Downloads` |
| `Space` | Toggle selection |
| `v` / `V` | Visual select / clear selection |
| `a` / `r` / `d` / `D` | Create file (or dir with trailing `/`) / rename / trash / delete permanently |
| `y` / `x` / `p` | Copy (yank) / cut / paste |
| `/` / `n` / `N` | Search / next / previous |
| `s` / `S` | Search filenames (`fd`) / file contents (`rg`) |
| `z` / `Z` | Jump with `zoxide` / `fzf` |
| `.` | Toggle hidden files |
| `t` / `1`–`9` / `[` / `]` | New tab / switch tab / prev / next tab |
| `~` | Show live Yazi help |
| `q` | Quit |

---

## 11. Thunar (GUI File Manager — `Super + E`)

Custom action in [`modules/thunar/.config/Thunar/uca.xml`](../modules/thunar/.config/Thunar/uca.xml): **Right-click directory → Open Terminal Here** (`ghostty --working-directory=%f`).

| Shortcut (default) | Action |
| --- | --- |
| `Ctrl + L` | Focus / edit location path bar |
| `Ctrl + H` | Toggle hidden files |
| `Ctrl + T` / `Ctrl + W` | New tab / close tab |
| `Ctrl + N` | New window |
| `Alt + ←` / `Alt + →` / `Alt + ↑` | Back / forward / parent directory |
| `F2` | Rename selected file |
| `Ctrl + Shift + N` | Create new folder |
| `Ctrl + C` / `X` / `V` / `Delete` | Copy / cut / paste / move to trash |
| `Shift + Delete` | Delete permanently |
| `Ctrl + +` / `Ctrl + -` / `Ctrl + 0` | Zoom icons (default saved at 150%) |
| `Ctrl + F` | Filter / search |
| `Alt + Enter` | Properties |

---

## 12. Glow Markdown Viewer & `less` Pager

Launched via `~/.local/bin/glow-view.sh` (piped through `less -R -~ -K --prompt="?e "`).

| Key | Action |
| --- | --- |
| `j` / `k` or `↓` / `↑` | Scroll down / up 1 line |
| `Space` / `d` / `Page Down` | Scroll down page / half-page |
| `b` / `u` / `Page Up` | Scroll up page / half-page |
| `g` / `G` | Top / bottom |
| `/` then query, `n` / `N` | Search forward / next / previous |
| `q` or `Ctrl + C` | Quit (`-K` allows instant `Ctrl+C` exit) |

---

## 13. Swayimg (Image Viewer)

All 4 configured binds in [`modules/swayimg/.config/swayimg/config.lua`](../modules/swayimg/.config/swayimg/config.lua):

| Key | Action |
| --- | --- |
| `H` | Previous image |
| `L` | Next image |
| `Q` | Quit |
| `Esc` | Quit |

---

## 14. MPV + `uosc` (Video Player)

Configured in [`modules/mpv/.config/mpv/mpv.conf`](../modules/mpv/.config/mpv/mpv.conf) (`vo=gpu-next`, `hwdec=nvdec`, borderless, `uosc` + `thumbfast`, `save-position-on-quit=yes`, `volume-max=150`). Standard MPV defaults:

| Shortcut | Action |
| --- | --- |
| `Space` / `p` | Play / pause |
| `←` / `→` | Seek −5 s / +5 s |
| `↓` / `↑` | Seek −1 min / +1 min |
| `Shift + ←` / `Shift + →` | Exact seek −1 s / +1 s |
| `.` / `,` | Step forward / backward 1 frame |
| `[` / `]` / `Backspace` | Slower / faster / reset playback speed |
| `9` / `0` (or `/` / `*`) | Volume down / up |
| `m` | Mute / unmute |
| `f` or double-click | Toggle fullscreen |
| `v` / `j` | Toggle subtitles / cycle subtitle track |
| `#` | Cycle audio track |
| `<` / `>` | Previous / next file in playlist |
| `s` | Take screenshot |
| `o` | Toggle OSD progress/time |
| `q` / `Q` | Quit (position auto-saved) |

---

## 15. System Monitors (`btop` & `htop`)

Right-click **CPU%** on top bar for `btop`; right-click **RAM** for `htop`.

### `btop` (note: `vim_keys = false` in `btop.conf`)

| Key (default) | Action |
| --- | --- |
| `1` / `2` / `3` / `4` | Toggle CPU / Mem / Net / Proc boxes |
| `p` | Cycle layout presets |
| `↑` / `↓` / `Page Up` / `Page Down` | Navigate process list |
| `f` | Filter processes |
| `e` | Toggle tree view |
| `r` | Reverse sort order |
| `←` / `→` | Change sort column |
| `Enter` | Expand detailed info for selected process |
| `k` / `t` | Kill / terminate selected process |
| `m` / `o` / `h` | Main menu / options / help |
| `q` / `Esc` | Quit |

### `htop`

| Key (default) | Action |
| --- | --- |
| `F1` / `h` | Help |
| `F2` / `S` | Setup |
| `F3` / `/` | Search processes |
| `F4` / `\` | Filter processes |
| `F5` / `t` | Toggle tree view |
| `F6` / `>` | Sort by column |
| `F9` / `k` | Kill selected process |
| `F10` / `q` | Quit |
| `Space` | Tag process |

---

## 16. VS Code & Antigravity IDE (Standard Defaults)

VS Code runs in ultra-minimal distraction-free mode (tabs, activity bar, status bar, minimap, menu bar, and sidebar chrome are hidden in `modules/vscode/.config/Code/User/settings.json`). No custom `keybindings.json` overrides are present, so standard VS Code & Antigravity shortcuts apply:

### Core Navigation & Panel Toggles (Essential in Minimal Mode!)

| Shortcut | Action |
| --- | --- |
| `Ctrl + P` | Quick Open file by name |
| `Ctrl + Shift + P` / `F1` | **Command Palette** |
| `Ctrl + Shift + E` | Explorer sidebar (right side) |
| `Ctrl + Shift + F` | Search across workspace |
| `Ctrl + Shift + G` | Source Control (Git) |
| `Ctrl + Shift + X` | Extensions |
| `Ctrl + B` | Toggle sidebar visibility |
| `Ctrl + J` / ``Ctrl + ` `` | Toggle bottom panel / integrated terminal |
| `Ctrl + Shift + N` / `W` | New window / close window |
| `Ctrl + W` | Close current editor |
| `Ctrl + Tab` | Switch between open editors |
| `Ctrl + \` | Split editor right |
| `Ctrl + 1` / `2` / `3` | Focus editor group 1 / 2 / 3 |
| `Ctrl + K` then `Z` | Toggle Zen Mode |
| `Ctrl + ,` | Settings |
| `Ctrl + K` then `Ctrl + S` | Keyboard Shortcuts editor (search/rebind any IDE shortcut) |

### Editing & Multi-Cursor

| Shortcut | Action |
| --- | --- |
| `Ctrl + D` | Select next occurrence of word |
| `Ctrl + Shift + L` | Select all occurrences |
| `Alt + ↑` / `Alt + ↓` | Move line up / down |
| `Shift + Alt + ↑` / `↓` | Duplicate line up / down |
| `Ctrl + Shift + K` | Delete line |
| `Ctrl + /` | Toggle line comment |
| `Ctrl + Space` | Trigger autocomplete |
| `F2` | Rename symbol |
| `F12` / `Alt + F12` | Go to Definition / Peek Definition |
| `Ctrl + G` | Go to line number |
| `Ctrl + F` / `Ctrl + H` | Find / Replace in file |

### Antigravity-Specific Shortcuts (defaults)

| Shortcut | Action |
| --- | --- |
| `Ctrl + L` | Focus / open Antigravity Agent chat panel |
| `Ctrl + I` | Inline AI edit / command prompt |
| `Tab` / `Esc` | Accept / dismiss inline suggestion |
| `Ctrl + Enter` | Submit prompt / accept pending action |

---

## 17. Google Chrome (Standard Wayland Defaults)

| Shortcut | Action |
| --- | --- |
| `Ctrl + T` / `Ctrl + W` | New tab / close tab |
| `Ctrl + Shift + T` | Reopen last closed tab |
| `Ctrl + N` / `Ctrl + Shift + N` | New window / incognito window |
| `Ctrl + Tab` / `Ctrl + Shift + Tab` | Next / previous tab |
| `Ctrl + 1`–`8` / `Ctrl + 9` | Jump to tab 1–8 / last tab |
| `Ctrl + L` / `Alt + D` | Focus address bar |
| `Ctrl + R` / `F5` | Reload page (`Ctrl+Shift+R` hard reload) |
| `Alt + ←` / `Alt + →` | Back / forward |
| `Ctrl + F` | Find on page |
| `Ctrl + D` | Bookmark current page |
| `Ctrl + H` / `Ctrl + J` | History / Downloads |
| `Ctrl + +` / `Ctrl + -` / `Ctrl + 0` | Zoom in / out / reset |
| `F12` / `Ctrl + Shift + I` | DevTools (auto-floats `1080×700` centered) |
| `Shift + Esc` | Chrome Task Manager (auto-floats `1080×700` centered) |

---

## 18. Fuzzel (Fallback Overlay Launcher / dmenu)

Configured in [`modules/fuzzel/.config/fuzzel/fuzzel.ini`](../modules/fuzzel/.config/fuzzel/fuzzel.ini) (`match-mode=fzf`). Default navigation keys:

| Key | Action |
| --- | --- |
| *Type* | Fuzzy filter items |
| `↑` / `↓` or `Ctrl + P` / `Ctrl + N` | Previous / next item |
| `Enter` | Launch selected item |
| `Esc` / `Ctrl + C` | Dismiss |

---

## 19. Conflict Notes & Gotchas

1. **Neovim Visual Block Mode in Ghostty:** Because `Ctrl + V` is mapped to paste in Ghostty, use **`Ctrl + Q`** inside Neovim to enter Visual Block mode (or press `Ctrl+Shift+V` to paste explicitly).
2. **Caps Lock dual role:** Tap for `Esc` (great for Vim, popups, submaps), hold for `Ctrl` (every `Ctrl+...` shortcut works ergonomically from home row).
3. **Lock screen is `Super + X`**, not `Super + L`, so `Super + H/J/K/L` remains purely directional.
4. **Maximize vs. Fullscreen:** `Super + F` maximizes *inside* the usable area (top bar stays visible, 4 px gaps). `Super + Shift + F` (or app fullscreen like `f` in MPV/YouTube) hides the top bar automatically.
5. **`btop` navigation:** `vim_keys = false` in `modules/btop/.config/btop/btop.conf`, so use **Arrow keys**, not `h/j/k/l` (unless you flip it in `btop` options).
6. **Live Rebinding:** You can rebind any Hyprland key directly inside `Super + /` by pressing `Enter` on a row and pressing the new combo — no manual file editing required.
