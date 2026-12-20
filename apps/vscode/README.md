# VS Code State

- **Settings (`settings.json`):** Single source of truth lives in
  `modules/vscode/.config/Code/User/settings.json` (compiled by
  `theme/generators/vscode.py` and stowed directly into `~/.config/Code/User/settings.json`).
- **Extensions (unpinned):** `extensions.txt` (used for always-latest installs).
- **Extensions (pinned lock):** `extensions.lock.txt` (exact captured versions).
- **Keybindings & snippets:** If you create `~/.config/Code/User/keybindings.json`
  or snippets, `pull_from_system.py` captures them into `apps/vscode/` automatically.
