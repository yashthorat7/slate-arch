# Stage 05: Delegate config, asset, font, icon, Stow, GSettings & VS Code deployment
# directly to sync/push_to_system.py (zero duplicated deployment logic!)
echo "=== [05] Deploying Configs, Vendored Assets & App State ==="

PUSH_ARGS=(--assets --install-fonts --extensions --no-verify)
[[ "$DRY_RUN" -eq 1 ]] && PUSH_ARGS+=(--dry-run)
python3 "$REPO_ROOT/sync/push_to_system.py" "${PUSH_ARGS[@]}"

# Immediate post-stage verification
verify_step "~/.config/hypr/hyprland.lua stowed"  test -e "$HOME/.config/hypr/hyprland.lua"
verify_step "~/.config/quickshell/shell.qml stowed" test -e "$HOME/.config/quickshell/shell.qml"
verify_step "~/.config/Code/User/settings.json stowed" test -e "$HOME/.config/Code/User/settings.json"
