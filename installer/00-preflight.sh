# Stage 00: Preflight checks, missing-tool bootstrap, sudo keepalive & stage verifier
if [[ "${EUID:-$(id -u)}" -eq 0 ]]; then
  echo "[FAIL] Do not run install.sh as root (sudo is used only where needed)." >&2
  exit 1
fi

export BACKUP_DIR="$HOME/.workstation-backups/install-$(date +%Y%m%d-%H%M%S)"
echo "=== [00] Preflight Checks ==="
echo "  Repo   : $REPO_ROOT"
echo "  Backup : $BACKUP_DIR"
[[ "$DRY_RUN" -eq 1 ]] && echo "  Mode   : DRY RUN (no changes will be made)"

# Helper used by stages 02..06 to verify each step immediately after running
verify_step() {
  local label="$1"
  shift
  if [[ "$DRY_RUN" -eq 1 ]]; then
    echo "  [DRY VERIFY] $label"
    return 0
  fi
  if "$@"; then
    echo "  [VERIFY OK] $label"
  else
    echo "  [VERIFY WARN] $label" >&2
  fi
}

# Check core bootstrap prerequisites so ./installer/install.sh works even without boot.sh
# (note: Arch 'base' does not guarantee python, git, stow, jq, or gum)
MISSING_BOOT=()
command -v git >/dev/null 2>&1     || MISSING_BOOT+=(git)
command -v python3 >/dev/null 2>&1 || MISSING_BOOT+=(python)
command -v stow >/dev/null 2>&1    || MISSING_BOOT+=(stow)
command -v zstd >/dev/null 2>&1    || MISSING_BOOT+=(zstd)
command -v jq >/dev/null 2>&1      || MISSING_BOOT+=(jq)
command -v tar >/dev/null 2>&1     || MISSING_BOOT+=(tar)

if [[ "${#MISSING_BOOT[@]}" -gt 0 ]]; then
  if [[ "$DRY_RUN" -eq 1 ]]; then
    echo "  [DRY RUN] Would install missing prerequisites: ${MISSING_BOOT[*]}"
  else
    echo "  [INFO] Installing missing prerequisites: ${MISSING_BOOT[*]}"
    sudo -v
    sudo pacman -Sy --needed --noconfirm "${MISSING_BOOT[@]}"
  fi
fi

# Verify Python >= 3.11 (required for stdlib tomllib)
if command -v python3 >/dev/null 2>&1; then
  if python3 -c 'import sys, tomllib; assert sys.version_info >= (3, 11)' 2>/dev/null; then
    echo "  [VERIFY OK] python3 >= 3.11 with stdlib tomllib"
  else
    echo "  [FAIL] python3 >= 3.11 is required (tomllib missing)." >&2
    exit 1
  fi
fi

if [[ "$DRY_RUN" -eq 0 ]]; then
  mkdir -p "$BACKUP_DIR"
  sudo -v
  ( while true; do sudo -n true; sleep 50; kill -0 "$$" || exit; done ) 2>/dev/null &
  SUDO_PID=$!
  trap 'kill "$SUDO_PID" 2>/dev/null || true' EXIT

  # Enforce !debug in /etc/makepkg.conf so AUR builds never leave *-debug bloat
  if [[ -f /etc/makepkg.conf ]] && grep -qE '^OPTIONS=.*\bdebug\b' /etc/makepkg.conf && ! grep -q '!debug' /etc/makepkg.conf; then
    sudo cp -a /etc/makepkg.conf /etc/makepkg.conf.bak
    sudo sed -i -E 's/(^OPTIONS=.*\()([^)]*)\bdebug\b/\1\2!debug/' /etc/makepkg.conf
    echo "  [VERIFY OK] Enabled !debug in /etc/makepkg.conf"
  fi
fi
