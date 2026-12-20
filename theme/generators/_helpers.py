"""Shared helpers for theme token loading, color conversion, and output writing."""
from __future__ import annotations

import tomllib
from pathlib import Path
from typing import Any

HOME = Path.home()
ROOT = HOME / "workstation"
PALETTE_FILE = ROOT / "theme" / "palette.toml"
MOD = ROOT / "modules"

DEFAULT_COLORS: dict[str, str] = {
    "bg_base": "#1E1E2E",
    "bg_surface": "#1E1E2E",
    "bg_elevated": "#313244",
    "bg_hover": "#45475A",
    "border_subtle": "#45475A",
    "accent": "#89B4FA",
    "accent_cyan": "#94E2D5",
    "fg_bright": "#FFFFFF",
    "fg_primary": "#CDD6F4",
    "fg_muted": "#BAC2DE",
    "fg_dim": "#6C7086",
    "status_ok": "#A6E3A1",
    "status_warn": "#F9E2AF",
    "status_err": "#F38BA8",
}

DEFAULT_ANSI: dict[str, str] = {
    "purple": "#BB9AF7",
    "bright_red": "#F7768E",
    "bright_green": "#B9F27C",
    "bright_yellow": "#FF9E64",
    "bright_blue": "#7AA2F7",
    "bright_magenta": "#C099FF",
    "bright_cyan": "#89DDFF",
}

DEFAULT_SYNTAX: dict[str, str] = {
    "subtext0": "#A6ADC8",
    "mauve": "#CBA6F7",
    "peach": "#FAB387",
    "pink": "#F5C2E7",
    "code_bg": "#181825",
}

DEFAULT_TYPOGRAPHY: dict[str, Any] = {
    "ui_font": "Geist",
    "ui_weight": "Medium",
    "ui_size": 9,
    "mono_font": "JetBrainsMono Nerd Font",
    "mono_size": 9,
    "tooltip_size": 12,
    "editor_font_size": 15,
    "editor_line_height": 1.6,
    "ghostty_font_size": 10,
    "px_micro": 9,
    "px_badge": 10,
    "px_xs": 11,
    "px_sm": 12,
    "px_md": 13,
    "px_lg": 14,
    "px_xl": 15,
    "px_title": 17,
    "px_icon_btn": 18,
    "px_clock": 19,
    "px_timer": 20,
    "px_hero": 24,
}

DEFAULT_GEOMETRY: dict[str, Any] = {
    "bar_height": 24,
    "border_width": 1,
    "gap_inner": 2,
    "gap_outer": 4,
    "solo_gap_v": 132,
    "solo_gap_h": 320,
    "dpi": 96,
    "radius_win": 8,
    "radius_popup": 8,
    "radius_fillet": 8,
    "radius_control": 6,
    "radius_input": 5,
    "radius_sm": 4,
    "radius_tip": 3,
    "radius_bar": 2,
    "radius_hair": 1.5,
    "radius_xs": 1,
    "cursor_theme": "Bibata-Original-Ice",
    "cursor_size": 20,
    "icon_theme": "Colloid-Nord-Dark",
}

DEFAULT_MOTION: dict[str, Any] = {
    "enter_ms": 260,
    "exit_ms": 180,
    "modal_open_ms": 210,
    "modal_close_ms": 140,
    "base_ms": 180,
    "fade_ms": 160,
    "switch_ms": 140,
    "hover_ms": 130,
    "quick_ms": 120,
    "fast_ms": 100,
    "toast_in_ms": 200,
    "toast_slide_ms": 250,
    "toast_out_ms": 150,
    "toast_shift_ms": 240,
    "win_ms": 240,
    "ws_ms": 420,
    "layer_ms": 200,
    "layer_in_ms": 220,
    "layer_out_ms": 150,
    "layer_fade_in_ms": 180,
    "layer_fade_out_ms": 140,
    "popup_ms": 160,
    "popup_out_ms": 120,
    "bezier_enter": [0.22, 1.00, 0.36, 1.00],
    "bezier_exit": [0.32, 0.00, 0.67, 0.00],
    "bezier_in_out": [0.65, 0.00, 0.35, 1.00],
    "bezier_quick": [0.22, 0.90, 0.30, 1.00],
    "bezier_swipe": [0.32, 0.72, 0.00, 1.00],
    "bezier_bar": [0.25, 0.85, 0.25, 1.00],
}


def load_palette(path: Path = PALETTE_FILE) -> dict[str, Any]:
    """Load palette.toml and merge safe defaults so minimal presets always compile."""
    with open(path, "rb") as f:
        raw = tomllib.load(f)

    colors = {**DEFAULT_COLORS, **raw.get("colors", {})}
    colors.setdefault("bar_border", colors["border_subtle"])

    ansi = {**DEFAULT_ANSI, **raw.get("ansi", {})}
    syntax = {
        **DEFAULT_SYNTAX,
        "code_bg": colors["bg_base"],
        "mauve": ansi["purple"],
        "subtext0": colors["fg_muted"],
        **raw.get("syntax", {}),
    }

    geometry = {**DEFAULT_GEOMETRY, **raw.get("geometry", {})}
    # Derive smaller radii proportionally if a minimal preset only overrides radius_popup
    if "geometry" in raw and "radius_popup" in raw["geometry"]:
        rp = raw["geometry"]["radius_popup"]
        geometry.setdefault("radius_control", max(4, rp - 2))
        if "radius_control" not in raw["geometry"]:
            geometry["radius_control"] = max(4, rp - 2)

    return {
        "meta": raw.get("meta", {"name": "custom", "mode": "dark"}),
        "colors": colors,
        "ansi": ansi,
        "syntax": syntax,
        "typography": {**DEFAULT_TYPOGRAPHY, **raw.get("typography", {})},
        "geometry": geometry,
        "motion": {**DEFAULT_MOTION, **raw.get("motion", {})},
    }


def hex_no_hash(h: str) -> str:
    return h.lstrip("#").lower()


def hex_rgb(h: str) -> tuple[int, int, int]:
    s = hex_no_hash(h)
    return int(s[0:2], 16), int(s[2:4], 16), int(s[4:6], 16)


def hex_to_rgba(h: str, alpha: float) -> str:
    r, g, b = hex_rgb(h)
    return f"rgba({r}, {g}, {b}, {alpha:.2f})"


def hex_to_ansi_fg(h: str) -> str:
    r, g, b = hex_rgb(h)
    return f"38;2;{r};{g};{b}"


def ms_to_ds(ms: int | float) -> str:
    """Convert milliseconds to Hyprland deciseconds (100ms = 1.0)."""
    return f"{ms / 100.0:.1f}"


def qml_bezier(points: list[float]) -> str:
    """Format a 4-float cubic-bezier into a Qt Easing.BezierSpline 6-float array."""
    p = [float(v) for v in points]
    return f"[{p[0]}, {p[1]}, {p[2]}, {p[3]}, 1.0, 1.0]"


def lua_bezier(points: list[float]) -> str:
    """Format a 4-float cubic-bezier into a Hyprland Lua points table."""
    p = [float(v) for v in points]
    return f"{{ {{ {p[0]:.2f}, {p[1]:.2f} }}, {{ {p[2]:.2f}, {p[3]:.2f} }} }}"


class Writer:
    """Writes generated files cleanly and counts emitted targets."""

    def __init__(self, root: Path = ROOT) -> None:
        self.root = root
        self.count = 0

    def write(self, path: Path, content: str) -> None:
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(content.lstrip("\n"), encoding="utf-8")
        self.count += 1
        print(f"  [OK] {path.relative_to(self.root)}")
