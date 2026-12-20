"""Ordered registry of all modular workstation theme generators."""
from . import apps, gtk, hyprland, launchers, qt, quickshell, terminal, vscode

ALL_GENERATORS = [
    ("hyprland", hyprland.generate),
    ("quickshell", quickshell.generate),
    ("launchers", launchers.generate),
    ("terminal", terminal.generate),
    ("apps", apps.generate),
    ("gtk", gtk.generate),
    ("qt", qt.generate),
    ("vscode", vscode.generate),
]
