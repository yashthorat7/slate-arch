# Stage 04: Set active theme preset & optional advanced monitor/gap overrides
echo "=== [04] Theme Preset & Overrides ==="

PRESET_SRC="$REPO_ROOT/theme/presets/${THEME_PRESET}.toml"
PALETTE_DST="$REPO_ROOT/theme/palette.toml"

if [[ -f "$PRESET_SRC" ]]; then
  if [[ "$DRY_RUN" -eq 1 ]]; then
    echo "  [DRY RUN] Select preset: $THEME_PRESET"
  else
    cp -f "$PRESET_SRC" "$PALETTE_DST"
    echo "  [OK] Active preset set to $THEME_PRESET"
  fi
fi

if [[ -n "$SOLO_GAP_H" && "$SOLO_GAP_H" =~ ^[0-9]+$ ]]; then
  if [[ "$DRY_RUN" -eq 1 ]]; then
    echo "  [DRY RUN] Set solo_gap_h = $SOLO_GAP_H"
  else
    sed -i -E "s/^(solo_gap_h[[:space:]]*=[[:space:]]*)[0-9]+/\1$SOLO_GAP_H/" "$PALETTE_DST"
    echo "  [OK] Set solo_gap_h = $SOLO_GAP_H"
  fi
fi

if [[ -n "$MONITOR_LINE" ]]; then
  HL_LUA="$REPO_ROOT/modules/hypr/.config/hypr/hyprland.lua"
  if [[ "$DRY_RUN" -eq 1 ]]; then
    echo "  [DRY RUN] Update hl.monitor output/mode from '$MONITOR_LINE'"
  else
    MON_OUT="${MONITOR_LINE%%,*}"
    MON_MODE="${MONITOR_LINE#*,}"
    if [[ -n "$MON_OUT" && -n "$MON_MODE" && "$MON_OUT" != "$MON_MODE" ]]; then
      sed -i -E "s|output = \"[^\"]+\", mode = \"[^\"]+\"|output = \"$MON_OUT\", mode = \"$MON_MODE\"|" "$HL_LUA"
      echo "  [OK] Updated hl.monitor -> $MON_OUT @ $MON_MODE"
    fi
  fi
fi

# Immediate post-stage verification
verify_step "theme/palette.toml valid TOML" python3 -c "import tomllib; tomllib.load(open('$PALETTE_DST','rb'))"
