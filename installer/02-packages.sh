# Stage 02: Pacman sync, yay-bin bootstrap & unpinned manifest installs
echo "=== [02] Package Installation (Always-Latest Unpinned Manifests) ==="

read_manifest() {
  local f="$REPO_ROOT/manifests/$1"
  [[ -f "$f" ]] || return 0
  grep -vE '^\s*(#|$)' "$f" | tr '\n' ' '
}

PKGS=()
[[ "$INSTALL_CORE" -eq 1 ]]    && read -r -a _p <<<"$(read_manifest core.txt)"    && PKGS+=("${_p[@]}")
[[ "$INSTALL_DESKTOP" -eq 1 ]] && read -r -a _p <<<"$(read_manifest desktop.txt)" && PKGS+=("${_p[@]}")
[[ "$INSTALL_DEV" -eq 1 ]]     && read -r -a _p <<<"$(read_manifest dev.txt)"     && PKGS+=("${_p[@]}")
[[ "$INSTALL_FONTS" -eq 1 ]]   && read -r -a _p <<<"$(read_manifest fonts.txt)"   && PKGS+=("${_p[@]}")

if [[ "${#PKGS[@]}" -gt 0 ]]; then
  if [[ "$DRY_RUN" -eq 1 ]]; then
    echo "  [DRY RUN] sudo pacman -S --needed --noconfirm (${#PKGS[@]} official packages)"
  else
    sudo pacman -S --needed --noconfirm "${PKGS[@]}"
  fi
fi

if [[ "$INSTALL_AUR" -eq 1 ]]; then
  if ! command -v yay >/dev/null 2>&1; then
    if [[ "$DRY_RUN" -eq 1 ]]; then
      echo "  [DRY RUN] Bootstrap yay-bin from AUR"
    else
      tmp_yay="$(mktemp -d)"
      git clone --depth 1 https://aur.archlinux.org/yay-bin.git "$tmp_yay/yay-bin"
      ( cd "$tmp_yay/yay-bin" && makepkg -si --noconfirm )
      rm -rf "$tmp_yay"
    fi
  fi
  read -r -a AUR_PKGS <<<"$(read_manifest aur.txt)"
  if [[ "${#AUR_PKGS[@]}" -gt 0 ]]; then
    if [[ "$DRY_RUN" -eq 1 ]]; then
      echo "  [DRY RUN] yay -S --needed --noconfirm ${AUR_PKGS[*]}"
    else
      yay -S --needed --noconfirm "${AUR_PKGS[@]}"
    fi
  fi
fi

# Immediate post-stage verification
[[ "$INSTALL_DESKTOP" -eq 1 ]] && verify_step "hyprland & quickshell installed" bash -c 'command -v Hyprland >/dev/null && command -v quickshell >/dev/null'
[[ "$INSTALL_DEV" -eq 1 ]]     && verify_step "stow, git, zsh & jq installed"   bash -c 'command -v stow >/dev/null && command -v git >/dev/null && command -v zsh >/dev/null && command -v jq >/dev/null'
[[ "$INSTALL_AUR" -eq 1 ]]     && verify_step "yay installed"                     command -v yay
