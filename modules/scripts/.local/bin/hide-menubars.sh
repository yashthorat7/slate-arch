#!/usr/bin/env bash
# Idempotent script to hide menu bars & CSD window chrome across workstation apps.
set -euo pipefail

ok()   { printf '  [OK]   %s\n' "$1"; }
skip() { printf '  [SKIP] %s\n' "$1"; }

echo "Hiding menu bars across workstation apps..."

# 1. Thunar (Xfce GTK3 file manager)
if command -v xfconf-query >/dev/null 2>&1 && xfconf-query -c thunar -l >/dev/null 2>&1; then
  xfconf-query -c thunar -p /last-menubar-visible -n -t bool -s false
  ok "Thunar: last-menubar-visible = false"
else
  skip "Thunar xfconf channel not available"
fi

# 2. Mousepad / Xfce terminal (if installed)
for ch in xfce4-terminal; do
  if command -v xfconf-query >/dev/null 2>&1 && xfconf-query -c "$ch" -l >/dev/null 2>&1; then
    xfconf-query -c "$ch" -p /misc-menubar-default -n -t bool -s false
    ok "$ch: misc-menubar-default = false"
  fi
done

# 3. VS Code (ensure menuBarVisibility hidden + customTitleBarVisibility never)
VSCODE_CFG="$HOME/workstation/modules/vscode/.config/Code/User/settings.json"
if [ -f "$VSCODE_CFG" ] && command -v python3 >/dev/null 2>&1; then
  python3 - "$VSCODE_CFG" <<'PY'
import json, sys
p = sys.argv[1]
with open(p, "r", encoding="utf-8") as f:
    data = json.load(f)
data["window.titleBarStyle"] = "native"
data["window.customTitleBarVisibility"] = "never"
data["window.menuBarVisibility"] = "hidden"
data["window.commandCenter"] = False
data["workbench.layoutControl.enabled"] = False
with open(p, "w", encoding="utf-8") as f:
    json.dump(data, f, indent=2)
    f.write("\n")
PY
  ok "VS Code: customTitleBarVisibility=never, menuBarVisibility=hidden"
else
  skip "VS Code settings.json not found"
fi

# 4. KDE/Qt apps (Dolphin / Konsole / Okular) if config files exist
for rc in "$HOME/.config/dolphinrc" "$HOME/.config/konsolerc" "$HOME/.config/okularrc"; do
  if [ -f "$rc" ]; then
    if grep -q '^MenuBar=' "$rc"; then
      sed -i 's/^MenuBar=.*/MenuBar=Disabled/' "$rc"
    elif grep -q '^\[MainWindow\]' "$rc"; then
      sed -i '/^\[MainWindow\]/a MenuBar=Disabled' "$rc"
    else
      printf '\n[MainWindow]\nMenuBar=Disabled\n' >> "$rc"
    fi
    ok "$(basename "$rc"): MenuBar=Disabled"
  fi
done

# 5. GTK3/GTK4 check (gtk-decoration-layout=: managed by theme/build.py)
for ini in "$HOME/.config/gtk-3.0/settings.ini" "$HOME/.config/gtk-4.0/settings.ini"; do
  if [ -f "$ini" ] && grep -q '^gtk-decoration-layout=:$' "$ini"; then
    ok "$(basename "$(dirname "$ini")")/settings.ini: gtk-decoration-layout=:"
  fi
done

# 6. Proprietary / custom-chrome apps note
skip "Antigravity: close/min/max buttons are rendered internally by the proprietary Electron UI (no user config setting exposed)"
echo "Done."
