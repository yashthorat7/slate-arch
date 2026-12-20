#!/usr/bin/env bash
# One-Shot Modular Installer Orchestrator -> delegates to installer/00..06
set -euo pipefail

REPO_ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
export REPO_ROOT

export DRY_RUN=0
export NON_INTERACTIVE=0
export THEME_PRESET="catppuccin-mocha"
export INSTALL_CORE=1
export INSTALL_DESKTOP=1
export INSTALL_DEV=1
export INSTALL_FONTS=1
export INSTALL_AUR=1
export APPLY_SYSTEM=1
export APPLY_AUTOLOGIN=1
export APPLY_REFIND=0
export MONITOR_LINE=""
export SOLO_GAP_H=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    --dry-run)         DRY_RUN=1; shift ;;
    --non-interactive) NON_INTERACTIVE=1; shift ;;
    --preset)          THEME_PRESET="$2"; shift 2 ;;
    --no-system)       APPLY_SYSTEM=0; shift ;;
    --with-refind)     APPLY_REFIND=1; shift ;;
    -h|--help)
      echo "Usage: ./installer/install.sh [--dry-run] [--non-interactive] [--preset <name>] [--no-system] [--with-refind]"
      exit 0
      ;;
    *) echo "[FAIL] Unknown flag: $1" >&2; exit 1 ;;
  esac
done

source "$REPO_ROOT/installer/00-preflight.sh"
if [[ "$NON_INTERACTIVE" -eq 0 ]]; then
  source "$REPO_ROOT/installer/01-tui-menu.sh"
fi
source "$REPO_ROOT/installer/02-packages.sh"
source "$REPO_ROOT/installer/03-system-boot.sh"
source "$REPO_ROOT/installer/04-theme-assets.sh"
source "$REPO_ROOT/installer/05-deploy-configs.sh"
source "$REPO_ROOT/installer/06-services-verify.sh"
