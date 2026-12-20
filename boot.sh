#!/usr/bin/env bash
# Zero-Git Bootstrapper — Run on a fresh Arch Linux install:
#   bash <(curl -fsSL https://raw.githubusercontent.com/yashthorat7/linux-ricing-config/main/boot.sh)
# Override REPO_URL if using a fork:
#   REPO_URL="https://github.com/<YOU>/linux-ricing-config.git" bash <(curl -fsSL ...)
set -euo pipefail

REPO_URL="${REPO_URL:-https://github.com/yashthorat7/linux-ricing-config.git}"
TARGET_DIR="${TARGET_DIR:-$HOME/linux-ricing-config}"

if [[ "${EUID:-$(id -u)}" -eq 0 ]]; then
  echo "[FAIL] Run boot.sh as your normal user, not root." >&2
  exit 1
fi

if [[ "$REPO_URL" == *"<USER>"* ]]; then
  echo "[INFO] Set REPO_URL to your GitHub repository URL before running boot.sh:" >&2
  echo "       REPO_URL=https://github.com/<YOU>/linux-ricing-config.git bash <(curl -fsSL <url>)" >&2
  exit 1
fi

echo "=== Bootstrapping Arch Workstation ==="
sudo -v
sudo pacman -Sy --needed --noconfirm git base-devel gum python stow zstd

if [[ -d "$TARGET_DIR/.git" ]]; then
  echo "[INFO] Updating existing clone at $TARGET_DIR..."
  git -C "$TARGET_DIR" pull --ff-only
else
  git clone --depth 1 "$REPO_URL" "$TARGET_DIR"
fi

exec bash "$TARGET_DIR/install.sh" "$@"
