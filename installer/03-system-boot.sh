# Stage 03: Root-owned /etc configs, keyd, journald, autologin & optional rEFInd
echo "=== [03] System & Boot Configuration ==="

deploy_etc() {
  local src="$REPO_ROOT/$1" dst="$2"
  [[ -f "$src" ]] || return 0
  if [[ "$DRY_RUN" -eq 1 ]]; then
    echo "  [DRY RUN] sudo install -Dm644 $1 -> $dst"
    return 0
  fi
  if [[ -f "$dst" && ! -f "${dst}.bak" ]]; then
    sudo cp -a "$dst" "${dst}.bak"
  fi
  sudo install -Dm644 "$src" "$dst"
  echo "  [OK] $dst"
}

if [[ "$APPLY_SYSTEM" -eq 1 ]]; then
  deploy_etc "system/etc/fonts/local.conf" "/etc/fonts/local.conf"
  deploy_etc "system/etc/keyd/default.conf" "/etc/keyd/default.conf"
  deploy_etc "system/etc/profile.d/freetype2.sh" "/etc/profile.d/freetype2.sh"
  deploy_etc "system/etc/environment" "/etc/environment"
  deploy_etc "system/etc/modprobe.d/nvidia-power.conf" "/etc/modprobe.d/nvidia-power.conf"
  deploy_etc "system/etc/udev/rules.d/60-wayland-wheeltani.rules" "/etc/udev/rules.d/60-wayland-wheeltani.rules"
  deploy_etc "system/etc/systemd/journald.conf.d/00-limit.conf" "/etc/systemd/journald.conf.d/00-limit.conf"
  deploy_etc "system/etc/systemd/system/mnt-vault.mount.d/10-shutdown-order.conf" "/etc/systemd/system/mnt-vault.mount.d/10-shutdown-order.conf"

  if [[ "$APPLY_AUTOLOGIN" -eq 1 ]]; then
    # Template username dynamically for portability across machines
    AUTOLOGIN_DST="/etc/systemd/system/getty@tty1.service.d/autologin.conf"
    if [[ "$DRY_RUN" -eq 1 ]]; then
      echo "  [DRY RUN] Write $AUTOLOGIN_DST for user=$USER"
    else
      sudo mkdir -p "$(dirname "$AUTOLOGIN_DST")"
      sudo tee "$AUTOLOGIN_DST" >/dev/null <<EOF
[Service]
Type=simple
ExecStart=
ExecStart=-/sbin/agetty -o '-p -f -- \\\\u' --noissue --autologin $USER %I \$TERM
EOF
      echo "  [OK] $AUTOLOGIN_DST (user=$USER)"
    fi
  fi

  # Remind about PAM gnome-keyring hook if missing
  if [[ -f /etc/pam.d/login ]] && ! grep -q 'pam_gnome_keyring.so' /etc/pam.d/login; then
    echo "  [NOTE] Add lines from system/etc/pam.d/login-gnome-keyring.snippet to /etc/pam.d/login to auto-unlock keyring on TTY1 login."
  fi

  if [[ "$DRY_RUN" -eq 0 ]]; then
    sudo fc-cache -f
    sudo udevadm control --reload-rules
    sudo systemctl daemon-reload
  fi
else
  echo "  [SKIP] System /etc deployment disabled (--no-system)."
fi

if [[ "$APPLY_REFIND" -eq 1 && -d /boot/EFI/refind/themes ]]; then
  if [[ "$DRY_RUN" -eq 1 ]]; then
    echo "  [DRY RUN] Install system/refind-minimal-black/ -> /boot/EFI/refind/themes/minimal-black/"
  else
    sudo mkdir -p /boot/EFI/refind/themes/minimal-black
    sudo cp -r "$REPO_ROOT/system/refind-minimal-black/." /boot/EFI/refind/themes/minimal-black/
    echo "  [OK] Installed rEFInd minimal-black theme"
  fi
fi

# Immediate post-stage verification
if [[ "$APPLY_SYSTEM" -eq 1 ]]; then
  verify_step "/etc/fonts/local.conf deployed"       test -f /etc/fonts/local.conf
  verify_step "/etc/keyd/default.conf deployed"      test -f /etc/keyd/default.conf
  verify_step "/etc/systemd/journald cap deployed"   test -f /etc/systemd/journald.conf.d/00-limit.conf
  [[ "$APPLY_AUTOLOGIN" -eq 1 ]] && verify_step "getty@tty1 autologin configured" test -f /etc/systemd/system/getty@tty1.service.d/autologin.conf
fi
[[ "$APPLY_REFIND" -eq 1 ]] && verify_step "rEFInd minimal-black theme present" test -f /boot/EFI/refind/themes/minimal-black/theme.conf
