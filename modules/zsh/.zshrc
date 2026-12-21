export EDITOR=nvim
export ANDROID_HOME=/mnt/cold/android-sdk
export ANDROID_AVD_HOME=/mnt/cold/avd-images
PATH="$HOME/.cargo/bin:$HOME/.local/bin:$PATH"
[[ -d "$ANDROID_HOME/cmdline-tools/latest/bin" ]] && PATH="$ANDROID_HOME/cmdline-tools/latest/bin:$PATH"
[[ -d "$ANDROID_HOME/platform-tools" ]] && PATH="$ANDROID_HOME/platform-tools:$PATH"
export PATH

HISTFILE=~/.zsh_history
HISTSIZE=10000
SAVEHIST=10000
setopt SHARE_HISTORY AUTO_CD HIST_IGNORE_DUPS INTERACTIVE_COMMENTS

# Run full compaudit at most once every 24h; use fast cached dump otherwise
autoload -Uz compinit
_zcd=(~/.zcompdump(N.mh-24))
if (( ${#_zcd} )); then
  compinit -C
else
  compinit
fi
unset _zcd

if [[ -f /usr/share/zsh/plugins/fzf-tab-git/fzf-tab.plugin.zsh ]]; then
  source /usr/share/zsh/plugins/fzf-tab-git/fzf-tab.plugin.zsh
elif [[ -f /usr/share/zsh/plugins/fzf-tab/fzf-tab.plugin.zsh ]]; then
  source /usr/share/zsh/plugins/fzf-tab/fzf-tab.plugin.zsh
fi
[[ -f /usr/share/zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh ]] && \
  source /usr/share/zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh
[[ -f /usr/share/zsh/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh ]] && \
  source /usr/share/zsh/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh

# mise embeds the caller's PATH, so keep it dynamic
command -v mise >/dev/null 2>&1 && eval "$(mise activate zsh)"

# Cache static init scripts; regenerate automatically when a binary updates
_zsh_cache_source() {
  local name=$1 bin=$2; shift 2
  local bin_path cache_dir="$HOME/.cache/zsh" cache_file
  bin_path=$(command -v "$bin" 2>/dev/null) || return 0
  cache_file="$cache_dir/${name}.zsh"
  if [[ ! -s "$cache_file" || "$bin_path" -nt "$cache_file" ]]; then
    mkdir -p "$cache_dir"
    "$bin_path" "$@" >| "$cache_file" 2>/dev/null || return 0
  fi
  source "$cache_file"
}
_zsh_cache_source zoxide   zoxide   init zsh
_zsh_cache_source starship starship init zsh
_zsh_cache_source fzf      fzf      --zsh
unfunction _zsh_cache_source

alias ls='eza --icons --ignore-glob="$RECYCLE.BIN|System Volume Information|Config.Msi|lost+found"'
alias ll='eza -la --icons'
alias cat='bat --paging=never'
alias v='nvim'

# Fast Vault & Cold Storage Jumps
alias p="z /mnt/vault/projects"
alias pw="z /mnt/vault/projects/web"
alias pm="z /mnt/vault/projects/mobile"
alias pai="z /mnt/vault/projects/ai-tools"
alias psys="z /mnt/vault/projects/systems"
alias vlt="z /mnt/vault"
alias cld="z /mnt/cold"
alias yp="yazi /mnt/vault/projects"

# Lightweight on-demand TUI helpers (no startup banner, no bloat)
alias ff='fastfetch'
alias sys='fastfetch'

# Detached GUI app launchers (survive Ctrl+C and closing the terminal)
claude() {
  setsid -f /usr/bin/claude-desktop "$@" >/dev/null 2>&1 </dev/null
}
antigravity() {
  setsid -f /usr/bin/antigravity \
    --ozone-platform=wayland \
    --disable-features=WaylandWindowDecorations,WaylandLinuxDrmSyncobj \
    --enable-features=OverlayScrollbar \
    "$@" >/dev/null 2>&1 </dev/null
}
matrix() {
  if command -v cmatrix >/dev/null 2>&1; then
    cmatrix -abC blue "$@"
  else
    echo "cmatrix not installed yet. Run: sudo pacman -S cmatrix"
  fi
}

# Big centered clock: uses tty-clock when installed, built-in block clock otherwise (q or Ctrl+C to exit)
clock() {
  if command -v tty-clock >/dev/null 2>&1; then
    tty-clock -scDC 4 "$@"
    return
  fi
  local -A g0=(0 "███" 1 "  █" 2 "███" 3 "███" 4 "█ █" 5 "███" 6 "███" 7 "███" 8 "███" 9 "███" : " ")
  local -A g1=(0 "█ █" 1 "  █" 2 "  █" 3 "  █" 4 "█ █" 5 "█  " 6 "█  " 7 "  █" 8 "█ █" 9 "█ █" : "▪")
  local -A g2=(0 "█ █" 1 "  █" 2 "███" 3 "███" 4 "███" 5 "███" 6 "███" 7 "  █" 8 "███" 9 "███" : " ")
  local -A g3=(0 "█ █" 1 "  █" 2 "█  " 3 "  █" 4 "  █" 5 "  █" 6 "█ █" 7 "  █" 8 "█ █" 9 "  █" : "▪")
  local -A g4=(0 "███" 1 "  █" 2 "███" 3 "███" 4 "  █" 5 "███" 6 "███" 7 "  █" 8 "███" 9 "███" : " ")
  local key rows cols t d l0 l1 l2 l3 l4 i ch w r0
  tput civis
  trap 'tput cnorm; clear; return 0' INT TERM
  while true; do
    clear
    rows=$(tput lines); cols=$(tput cols)
    t=$(date '+%H:%M:%S'); d=$(date '+%a, %d %b %Y')
    l0=""; l1=""; l2=""; l3=""; l4=""
    for ((i = 1; i <= ${#t}; i++)); do
      ch=${t[i]}
      l0+="${g0[$ch]} "; l1+="${g1[$ch]} "; l2+="${g2[$ch]} "; l3+="${g3[$ch]} "; l4+="${g4[$ch]} "
    done
    w=${#l0}; r0=$(((rows - 7) / 2))
    printf '\033[%d;%dH\033[1;34m%s\033[0m' "$r0"       $(((cols - w) / 2)) "$l0"
    printf '\033[%d;%dH\033[1;34m%s\033[0m' $((r0 + 1)) $(((cols - w) / 2)) "$l1"
    printf '\033[%d;%dH\033[1;34m%s\033[0m' $((r0 + 2)) $(((cols - w) / 2)) "$l2"
    printf '\033[%d;%dH\033[1;34m%s\033[0m' $((r0 + 3)) $(((cols - w) / 2)) "$l3"
    printf '\033[%d;%dH\033[1;34m%s\033[0m' $((r0 + 4)) $(((cols - w) / 2)) "$l4"
    printf '\033[%d;%dH\033[2m%s\033[0m'    $((r0 + 6)) $(((cols - ${#d}) / 2)) "$d"
    read -r -k 1 -t 1 key 2>/dev/null && [[ "$key" == "q" ]] && break
  done
  tput cnorm; clear
}
