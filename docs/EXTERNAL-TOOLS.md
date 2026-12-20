# External (Non-Pacman) Tools, Services & Assets

Everything installed outside `pacman`/`yay`, with exact captured versions and sources:

| Component | Version | Binary / Path | Source / Reinstall Method |
| --- | --- | --- | --- |
| **owlmic** | `1.2.0` | `~/.local/bin/owlmic` | https://github.com/diveshpatil9104/owlmic (`modules/systemd-user/.config/systemd/user/owlmic.service`). Note: `~/.config/owlmic/owlmic.json` holds a private pairing key and is intentionally **excluded** from `~/workstation/`. |
| **wayland-wheeltani** | `1.4.0` | `~/.cargo/bin/wayland-wheeltani` (`wlw`) | https://github.com/docloulou/Wayland-Wheeltani (`cargo install`). Config: `modules/wayland-wheeltani/.config/wayland-wheeltani/config.toml`; udev rule: `system/etc/udev/rules.d/60-wayland-wheeltani.rules`; unit: `modules/systemd-user/.config/systemd/user/wayland-wheeltani.service`. |
| **mise runtimes** | `java temurin-17.0.21.1+2`, `node 24.24.0` | `~/.local/share/mise/` | Config: `modules/mise/.config/mise/config.toml` (`mise install`). |
| **rustup** | `stable-x86_64-unknown-linux-gnu` (`rustc 1.100.1`) | `~/.rustup/`, `~/.cargo/` | `rustup default stable`. |
| **Bibata-Original-Ice** | `v2.0.6` | `~/.local/share/icons/Bibata-Original-Ice/` | Vendored offline in `assets/icons/Bibata-Original-Ice/` (dual Hyprcursor + XCursor). |
| **Colloid-Nord-Dark** | bundled | `~/.local/share/icons/Colloid-Nord-Dark/` | Vendored offline in `assets/icons/Colloid-Nord-Dark/` (+ `Colloid-Nord/`). |
| **Geist OTF** | `1.10.0-1` (AUR `otf-geist`) | `/usr/share/fonts/OTF/Geist-*.otf` | Vendored offline in `assets/fonts/Geist/` (2.9 MB). |
| **JetBrainsMono Nerd Font** | bundled via `ttf-jetbrains-mono-nerd` | `/usr/share/fonts/TTF/JetBrainsMonoNerdFont-*.ttf` | Vendored offline in `assets/fonts/JetBrainsMonoNerdFont/` (40 MB). |
| **MPV uosc + thumbfast** | vendored | `modules/mpv/.config/mpv/scripts/` | Included directly inside `modules/mpv/`. |
| **VS Code Extensions** | locked in `apps/vscode/extensions.lock.txt` | `~/.vscode/extensions/` | Unpinned IDs in `apps/vscode/extensions.txt`: `catppuccin.catppuccin-vsc@3.19.0`, `pkief.material-icon-theme@5.41.0`. |
