# Stage 01: 3-Step Interactive Menu (gum TUI, with pure-bash Q&A fallback)

ask_yn() {
  local prompt="$1" default="${2:-y}" ans=""
  if [[ "$default" == "y" ]]; then
    read -r -p "  $prompt [Y/n]: " ans
    [[ -z "$ans" || "$ans" =~ ^[Yy] ]]
  else
    read -r -p "  $prompt [y/N]: " ans
    [[ "$ans" =~ ^[Yy] ]]
  fi
}

if command -v gum >/dev/null 2>&1; then
  export GUM_CHOOSE_CURSOR_FOREGROUND="#89B4FA"
  export GUM_CHOOSE_SELECTED_FOREGROUND="#CDD6F4"
  export GUM_CHOOSE_HEADER_FOREGROUND="#89B4FA"
  export GUM_CONFIRM_SELECTED_BACKGROUND="#89B4FA"
  export GUM_CONFIRM_SELECTED_FOREGROUND="#1E1E2E"

  gum style --border rounded --border-foreground "#89B4FA" --padding "0 2" \
    "Arch Workstation — One-Shot Setup (linux-ricing-config)"

  # Step 1: Stack selection
  SELECTED="$(gum choose --no-limit --header "Step 1/3 — Select stacks to install:" \
    --selected "Core OS & Hyprland Desktop,Developer Toolchain,Fonts,AUR & GUI Apps" \
    "Core OS & Hyprland Desktop" \
    "Developer Toolchain" \
    "Fonts" \
    "AUR & GUI Apps")"

  INSTALL_CORE=1
  INSTALL_DESKTOP=0; INSTALL_DEV=0; INSTALL_FONTS=0; INSTALL_AUR=0
  grep -q "Core OS" <<<"$SELECTED" && INSTALL_DESKTOP=1
  grep -q "Developer" <<<"$SELECTED" && INSTALL_DEV=1
  grep -q "Fonts" <<<"$SELECTED" && INSTALL_FONTS=1
  grep -q "AUR" <<<"$SELECTED" && INSTALL_AUR=1

  # Step 2: Theme preset & boot/ergonomics
  THEME_PRESET="$(gum choose --header "Step 2/3 — Choose theme preset:" \
    "catppuccin-mocha" "deep-blue" "slate-mono")"
  gum confirm "Enable TTY1 auto-login straight into Hyprland?" && APPLY_AUTOLOGIN=1 || APPLY_AUTOLOGIN=0

  # Step 3: Opt-in advanced settings
  if gum confirm --default=false "Step 3/3 — Configure advanced monitor / solo-gap / system options?"; then
    MONITOR_LINE="$(gum input --placeholder 'e.g. HDMI-A-1,1920x1080@60.00000 (blank = keep current)')"
    SOLO_GAP_H="$(gum input --placeholder 'Solo window horizontal gap px (blank = keep 320)')"
    gum confirm "Deploy /etc system configs (fonts, keyd, nvidia, journald, udev)?" && APPLY_SYSTEM=1 || APPLY_SYSTEM=0
    gum confirm --default=false "Install rEFInd minimal-black boot theme to /boot/EFI/refind/?" && APPLY_REFIND=1 || APPLY_REFIND=0
  fi

  # Summary confirmation
  gum style --border normal --border-foreground "#45475A" --padding "0 2" \
    "Preset    : $THEME_PRESET" \
    "Stacks    : desktop=$INSTALL_DESKTOP dev=$INSTALL_DEV fonts=$INSTALL_FONTS aur=$INSTALL_AUR" \
    "System    : apply_etc=$APPLY_SYSTEM autologin=$APPLY_AUTOLOGIN refind=$APPLY_REFIND" \
    "Advanced  : monitor=${MONITOR_LINE:-default} solo_gap_h=${SOLO_GAP_H:-default}"

  gum confirm "Proceed with installation?" || { echo "Cancelled."; exit 0; }
else
  # Pure-bash interactive Q&A fallback (works with zero TUI dependencies!)
  echo ""
  echo "=== [01] Setup Questions (gum not installed — using bash prompts) ==="
  echo "Step 1/3 — Select package stacks:"
  INSTALL_CORE=1
  ask_yn "Install Core OS & Hyprland Desktop?" y && INSTALL_DESKTOP=1 || INSTALL_DESKTOP=0
  ask_yn "Install Developer Toolchain?" y && INSTALL_DEV=1 || INSTALL_DEV=0
  ask_yn "Install Fonts?" y && INSTALL_FONTS=1 || INSTALL_FONTS=0
  ask_yn "Install AUR & GUI Apps?" y && INSTALL_AUR=1 || INSTALL_AUR=0

  echo ""
  echo "Step 2/3 — Theme preset & boot:"
  echo "  1) catppuccin-mocha (default)"
  echo "  2) deep-blue"
  echo "  3) slate-mono"
  read -r -p "  Choose preset [1-3]: " preset_choice
  case "${preset_choice:-1}" in
    2) THEME_PRESET="deep-blue" ;;
    3) THEME_PRESET="slate-mono" ;;
    *) THEME_PRESET="catppuccin-mocha" ;;
  esac
  ask_yn "Enable TTY1 auto-login straight into Hyprland?" y && APPLY_AUTOLOGIN=1 || APPLY_AUTOLOGIN=0

  echo ""
  if ask_yn "Step 3/3 — Configure advanced monitor / solo-gap / system options?" n; then
    read -r -p "  Monitor mode (e.g. HDMI-A-1,1920x1080@60.00000, blank=keep): " MONITOR_LINE
    read -r -p "  Solo-window horizontal gap px (blank=320): " SOLO_GAP_H
    ask_yn "Deploy /etc system configs (fonts, keyd, nvidia, journald, udev)?" y && APPLY_SYSTEM=1 || APPLY_SYSTEM=0
    ask_yn "Install rEFInd minimal-black boot theme?" n && APPLY_REFIND=1 || APPLY_REFIND=0
  fi

  echo ""
  echo "=== Summary ==="
  echo "  Preset    : $THEME_PRESET"
  echo "  Stacks    : core=1 desktop=$INSTALL_DESKTOP dev=$INSTALL_DEV fonts=$INSTALL_FONTS aur=$INSTALL_AUR"
  echo "  System    : apply_etc=$APPLY_SYSTEM autologin=$APPLY_AUTOLOGIN refind=$APPLY_REFIND"
  echo "  Advanced  : monitor=${MONITOR_LINE:-default} solo_gap_h=${SOLO_GAP_H:-default}"
  ask_yn "Proceed with installation?" y || { echo "Cancelled."; exit 0; }
fi
