# Theme Tokens & Scaling Guide

`slate-arch` uses a single cohesive theme: **Catppuccin Mocha**. `theme/palette.toml` (kept in sync with `theme/presets/catppuccin-mocha.toml`) is the **single source of truth** for colors, typography sizes, corner radii, borders, gaps, and motion curves across **30 generated target files** compiled by 8 stdlib-only scripts in `theme/generators/`.

## Quick Commands

```bash
# Recompile theme/palette.toml -> all 30 targets & hot-reload
~/.local/bin/theme-apply.sh

# Compile directly from the repo (or test a single generator module)
python3 theme/build.py
python3 theme/build.py --only quickshell --only gtk
```

> Never hand-edit generated files (`theme.lua`, `Theme.qml`, `CalcTheme.qml`, `gtk.css`, `minimal.qss`, `fuzzel.ini`, `uosc.conf`, `settings.json`, `catppuccin-mocha.json`, `fastfetch/config.jsonc`, etc.). Edit `theme/palette.toml` and re-run `python3 theme/build.py`.

## Token Hierarchy (`theme/palette.toml`)

1. **`[colors]`** — Core semantic surfaces, borders, accents, text (`fg_bright`, `fg_primary`, `fg_muted`, `fg_dim`), and statuses (`status_ok`, `status_warn`, `status_err`).
2. **`[ansi]`** — Extended Ghostty ANSI slots (`purple`, `bright_*`).
3. **`[syntax]`** — Extended Glow markdown/code accents (`subtext0`, `mauve`, `peach`, `pink`, `code_bg`).
4. **`[typography]`** — Families (`ui_font`, `mono_font`), GTK/Qt base pt (`ui_size`, `mono_size`), app sizes (`editor_font_size`, `ghostty_font_size`), and hierarchical UI pixel scale (`px_micro=9` → `px_badge=10` → `px_xs=11` → `px_sm=12` → `px_md=13` → `px_lg=14` → `px_xl=15` → `px_title=17` → `px_icon_btn=18` → `px_clock=19` → `px_timer=20` → `px_hero=24`).
5. **`[geometry]`** — `bar_height`, `border_width`, gaps (`gap_inner`, `gap_outer`, `solo_gap_v`, `solo_gap_h`), `dpi`, cursor/icon themes, and hierarchical radii (`radius_xs=1` → `radius_hair=1.5` → `radius_bar=2` → `radius_tip=3` → `radius_sm=4` → `radius_input=5` → `radius_control=6` → `radius_popup=8` / `radius_win=8` / `radius_fillet=8`).
6. **`[motion]`** — Shared durations in ms (auto-converted to Hyprland deciseconds in `theme.lua`) and standard 4-point cubic-bezier curves (auto-formatted for both Hyprland Lua and Qt `Easing.BezierSpline`).

## Generator Modules (`theme/generators/`)

| Module | Generated Targets |
| --- | --- |
| `hyprland.py` | `theme.lua`, `hyprlock.conf`, `hyprtoolkit.conf` |
| `quickshell.py` | `Theme.qml`, `qmldir` |
| `launchers.py` | `fuzzel.ini`, `mako/config`, `colors.env`, `glow/catppuccin-mocha.json` |
| `terminal.py` | `ghostty/themes/workstation`, `starship.toml`, `btop.theme`, `fastfetch/config.jsonc` |
| `apps.py` | `yazi/theme.toml`, `swayimg/config.lua`, `mpv/script-opts/uosc.conf`, `CalcTheme.qml`, calc `qmldir` |
| `gtk.py` | `gtk-3.0/{settings.ini,gtk.css}`, `gtk-4.0/{settings.ini,gtk.css}`, mousepad XML + SVGs, thunar SVGs |
| `qt.py` | `qt6ct/qt6ct.conf`, `qt6ct/qss/minimal.qss` |
| `vscode.py` | `Code/User/settings.json` (preserves user `workbench.colorTheme`) |

## Customizing Tokens

Edit `theme/palette.toml` (and keep `theme/presets/catppuccin-mocha.toml` matching it), adjust any `[colors]`, `[typography]`, `[geometry]`, or `[motion]` values, and run `python3 theme/build.py` (or `~/.local/bin/theme-apply.sh` to hot-reload live). Missing keys inherit safe defaults automatically via `theme/generators/_helpers.py`.
