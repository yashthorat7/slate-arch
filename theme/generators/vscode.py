"""VS Code ultra-minimal workbench settings generator."""
from __future__ import annotations

import json
from typing import Any

from ._helpers import MOD, Writer


def generate(palette: dict[str, Any], out: Writer) -> None:
    C = palette["colors"]
    T = palette["typography"]

    settings: dict[str, Any] = {
        # Remove all AI / Copilot UI
        "chat.disableAIFeatures": True,
        "chat.commandCenter.enabled": False,
        "workbench.secondarySideBar.defaultVisibility": "hidden",
        "editor.inlineSuggest.enabled": False,
        # Window & chrome
        "window.titleBarStyle": "native",
        "window.customTitleBarVisibility": "never",
        "window.menuStyle": "custom",
        "window.menuBarVisibility": "hidden",
        "window.commandCenter": False,
        "window.density.layout": "compact",
        "workbench.layoutControl.enabled": False,
        "workbench.browser.showInTitleBar": False,
        "workbench.activityBar.location": "hidden",
        "workbench.activityBar.compact": True,
        "workbench.statusBar.visible": False,
        "workbench.editor.showTabs": "none",
        "workbench.editor.editorActionsLocation": "hidden",
        "workbench.editor.empty.hint": "hidden",
        "workbench.startupEditor": "none",
        "workbench.sideBar.location": "right",
        "workbench.panel.showLabels": False,
        "workbench.tips.enabled": False,
        "workbench.enableExperiments": False,
        "workbench.experimental.modernUI": False,
        "workbench.iconTheme": "material-icon-theme",
        "breadcrumbs.enabled": False,
        # Typography & padding
        "editor.fontFamily": f"'{T['mono_font']}', monospace",
        "editor.fontSize": T["editor_font_size"],
        "editor.lineHeight": T["editor_line_height"],
        "editor.fontLigatures": True,
        "editor.padding.top": 16,
        # Gutter
        "editor.lineNumbers": "on",
        "editor.glyphMargin": False,
        "editor.folding": True,
        "editor.showFoldingControls": "mouseover",
        "editor.foldingHighlight": False,
        "scm.diffDecorations": "gutter",
        # Clean editor
        "editor.minimap.enabled": False,
        "editor.scrollbar.vertical": "hidden",
        "editor.scrollbar.horizontal": "hidden",
        "editor.scrollbar.verticalScrollbarSize": 0,
        "editor.scrollbar.horizontalScrollbarSize": 0,
        "editor.overviewRulerLanes": 0,
        "editor.overviewRulerBorder": False,
        "editor.hideCursorInOverviewRuler": True,
        "editor.stickyScroll.enabled": False,
        "editor.renderLineHighlight": "none",
        "editor.guides.indentation": False,
        "editor.occurrencesHighlight": "off",
        "editor.selectionHighlight": False,
        "editor.lightbulb.enabled": "off",
        "editor.codeLens": False,
        "editor.inlayHints.enabled": "off",
        "editor.colorDecorators": False,
        "editor.parameterHints.enabled": False,
        "editor.showUnused": False,
        "editor.showDeprecated": False,
        "problems.decorations.enabled": False,
        # Caret & smooth scrolling
        "editor.cursorStyle": "line",
        "editor.cursorWidth": 2,
        "editor.cursorBlinking": "smooth",
        "editor.cursorSmoothCaretAnimation": "on",
        "editor.smoothScrolling": True,
        "workbench.list.smoothScrolling": True,
        # Explorer
        "explorer.compactFolders": False,
        "explorer.openEditors.visible": 0,
        "explorer.confirmDragAndDrop": False,
        "workbench.tree.renderIndentGuides": "none",
        "outline.icons": False,
        # Silence popups, telemetry & nagging + autosave
        "security.workspace.trust.enabled": False,
        "telemetry.telemetryLevel": "off",
        "update.mode": "none",
        "update.showReleaseNotes": False,
        "extensions.ignoreRecommendations": True,
        "extensions.showRecommendationsOnlyOnDemand": True,
        "git.openRepositoryInParentFolders": "never",
        "git.autofetch": False,
        "npm.fetchOnlinePackageInfo": False,
        "files.autoSave": "onFocusChange",
        # Hide scrollbars/rulers/squiggles + flat minimal menus synced from palette.toml
        "workbench.colorCustomizations": {
            "editorError.foreground": "#00000000",
            "editorWarning.foreground": "#00000000",
            "editorInfo.foreground": "#00000000",
            "editorHint.foreground": "#00000000",
            "editorOverviewRuler.background": "#00000000",
            "editorOverviewRuler.border": "#00000000",
            "scrollbar.shadow": "#00000000",
            "scrollbarSlider.background": "#00000000",
            "scrollbarSlider.hoverBackground": "#00000000",
            "scrollbarSlider.activeBackground": "#00000000",
            "editorHoverWidget.border": "#00000000",
            "menu.background": C["bg_surface"],
            "menu.foreground": C["fg_primary"],
            "menu.border": C["border_subtle"],
            "menu.separatorBackground": C["bg_elevated"],
            "menu.selectionBackground": C["bg_elevated"],
            "menu.selectionForeground": C["fg_primary"],
        },
    }

    settings_path = MOD / "vscode/.config/Code/User/settings.json"
    if settings_path.exists():
        try:
            prev = json.loads(settings_path.read_text(encoding="utf-8"))
            if "workbench.colorTheme" in prev:
                settings["workbench.colorTheme"] = prev["workbench.colorTheme"]
        except json.JSONDecodeError:
            pass

    out.write(settings_path, json.dumps(settings, indent=2) + "\n")
