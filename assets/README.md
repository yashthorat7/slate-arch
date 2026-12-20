# Vendored Assets

All visual assets are vendored inside `assets/` for 100% offline reproducibility. Icon and cursor themes are packed losslessly as `.tar.zst` archives so the repository stays compact and fast to clone.

| Path | Contents | Size | Upstream / Notes |
| --- | --- | ---: | --- |
| `wallpapers/` | `2026-12-19.png` (`current` symlink + `active.txt`), `cute-town-dark.png`, `talentless-wallpaper.png` | ~15 MB | Managed via `~/.local/bin/wallpaper-set.sh` |
| `fonts/Geist/` | 18 `Geist-*.otf` weights/italics | ~3 MB | AUR `otf-geist` (primary UI font — target: `~/.local/share/fonts/`) |
| `fonts/JetBrainsMonoNerdFont/` | 18 `JetBrainsMonoNerdFont-*.ttf` weights/italics | ~40 MB | Arch `ttf-jetbrains-mono-nerd` (primary mono font) |
| `icons/default/index.theme` | Default cursor inheritance (`Bibata-Original-Ice`) | 4 KB | Target: `~/.local/share/icons/default/` |
| `icons/Bibata-Original-Ice.tar.zst` | Dual Hyprcursor + XCursor (`v2.0.6`) | 3.3 MB | Extracted to `~/.local/share/icons/Bibata-Original-Ice/` |
| `icons/Colloid-Nord.tar.zst` | Base Nord folder icons | 331 KB | Extracted to `~/.local/share/icons/Colloid-Nord/` |
| `icons/Colloid-Nord-Dark.tar.zst` | Active dark icon theme | 2.4 MB | Extracted to `~/.local/share/icons/Colloid-Nord-Dark/` |

Refresh archives anytime with `python3 pull_from_system.py --assets` and unpack them on a new machine with `python3 push_to_system.py --assets`.
