#!/usr/bin/env bash
# Installs staged rEFInd theme updates (1.5x icons + white dot selection indicator),
# eliminates the TTY1 console/text flash between rEFInd and Hyprland/hyprlock,
# and removes the secondary-HDD / Type=idle boot stalls without altering shutdown order.
# Run with: sudo bash ~/workstation/system/apply-boot-refind.sh
set -euo pipefail

if [[ "${EUID:-$(id -u)}" -ne 0 ]]; then
  echo "Please run as root: sudo bash $0" >&2
  exit 1
fi

STAGED="/home/yash/workstation/system/refind-minimal-black"
THEME_DIR="/boot/EFI/refind/themes/minimal-black"
REFIND_CONF="/boot/EFI/refind/refind.conf"
REFIND_LINUX="/boot/refind_linux.conf"
AUTOLOGIN="/etc/systemd/system/getty@tty1.service.d/autologin.conf"
FSTAB="/etc/fstab"

# 1. Backup existing files once
for f in "$THEME_DIR/selection_big.png" "$THEME_DIR/theme.conf" "$REFIND_CONF" "$REFIND_LINUX" "$AUTOLOGIN" "$FSTAB"; do
  if [[ -f "$f" && ! -f "${f}.bak" ]]; then
    cp -a "$f" "${f}.bak"
    echo "[BAK] ${f}.bak"
  fi
done

# 2. Install rEFInd 1.5x icon size config & crisp white dot selection indicator
install -m 644 "$STAGED/theme.conf" "$THEME_DIR/theme.conf"
install -m 644 "$STAGED/selection_big.png" "$THEME_DIR/selection_big.png"
echo "[OK]  Installed theme.conf & selection_big.png"

# 3. Silence boot/shutdown text & unbind fbcon from tty1 (tty2-6 remain full rescue consoles)
if [[ -f "$REFIND_CONF" ]]; then
  python3 - "$REFIND_CONF" <<'PY'
import re, sys

p = sys.argv[1]
txt = open(p, "r", encoding="utf-8").read()

silent_flags = [
    "quiet",
    "loglevel=0",
    "rd.udev.log_level=0",
    "udev.log_level=0",
    "systemd.show_status=false",
    "rd.systemd.show_status=false",
    "vt.global_cursor_default=0",
    "fbcon=vc:2-6",
]

def merge_opts(opts: str, desired: list[str]) -> str:
    tokens = opts.split()
    for t in desired:
        key = t.split("=")[0]
        replaced = False
        for i, tok in enumerate(tokens):
            if tok == key or tok.startswith(key + "="):
                tokens[i] = t
                replaced = True
                break
        if not replaced:
            tokens.append(t)
    return " ".join(tokens)

# Patch main Arch Linux stanza options inside COMPANION-REFIND block
main_pat = re.compile(
    r'(# === COMPANION-REFIND-START ===.*?menuentry "Arch Linux"\s*\{.*?^\s*options\s+")([^"]*)(")',
    re.S | re.M,
)
m = main_pat.search(txt)
if m:
    new_opts = merge_opts(m.group(2), silent_flags)
    txt = txt[:m.start(2)] + new_opts + txt[m.end(2):]
    print("[OK]  Updated Arch Linux options in refind.conf (silent + fbcon=vc:2-6)")
    # Extract base root=... options for rescue entry (without fbcon=vc:2-6)
    base_tokens = [
        tok for tok in new_opts.split()
        if tok.startswith("root=") or tok == "rw" or tok.startswith("rootflags=")
    ]
    rescue_opts = " ".join(base_tokens + ["systemd.unit=multi-user.target"])
else:
    print("[SKIP] Arch Linux options line not found in refind.conf")
    rescue_opts = None

# Ensure Text Rescue TTY submenuentry explicitly overrides options without fbcon=vc:2-6
if rescue_opts:
    rescue_pat = re.compile(
        r'(submenuentry "Boot Arch \(Text Rescue TTY\)"\s*\{\s*)(?:add_options|options)\s+"[^"]*"',
        re.S,
    )
    txt, rn = rescue_pat.subn(rf'\1options "{rescue_opts}"', txt, count=1)
    if rn:
        print("[OK]  Updated Text Rescue TTY entry to keep console visible on tty1")

open(p, "w", encoding="utf-8").write(txt)
PY
fi

# 4. Keep /boot/refind_linux.conf line 1 in sync with refind.conf silent options
if [[ -f "$REFIND_LINUX" ]]; then
  python3 - "$REFIND_LINUX" <<'PY'
import re, sys

p = sys.argv[1]
lines = open(p, "r", encoding="utf-8").read().splitlines(True)
desired = [
    "quiet",
    "loglevel=0",
    "rd.udev.log_level=0",
    "udev.log_level=0",
    "systemd.show_status=false",
    "rd.systemd.show_status=false",
    "vt.global_cursor_default=0",
    "fbcon=vc:2-6",
]

def merge_opts(opts: str) -> str:
    tokens = opts.split()
    initrd_toks = [t for t in tokens if t.startswith("initrd=")]
    tokens = [t for t in tokens if not t.startswith("initrd=")]
    for t in desired:
        key = t.split("=")[0]
        for i, tok in enumerate(tokens):
            if tok == key or tok.startswith(key + "="):
                tokens[i] = t
                break
        else:
            tokens.append(t)
    return " ".join(tokens + initrd_toks)

if lines:
    m = re.match(r'^("Boot Arch Linux"\s+")([^"]*)(".*)$', lines[0].rstrip("\n"))
    if m:
        lines[0] = f"{m.group(1)}{merge_opts(m.group(2))}{m.group(3)}\n"
        open(p, "w", encoding="utf-8").write("".join(lines))
        print("[OK]  Synced /boot/refind_linux.conf with silent boot options")
    else:
        print("[SKIP] /boot/refind_linux.conf line 1 did not match expected format")
PY
fi

# 5. Fix getty@tty1 autologin: Type=simple (no Type=idle stall for HDD mounts) & escape \\u
if [[ -d "$(dirname "$AUTOLOGIN")" ]]; then
  cat <<'EOF' > "$AUTOLOGIN"
[Service]
Type=simple
ExecStart=
ExecStart=-/sbin/agetty -o '-p -f -- \\u' --noissue --autologin yash %I $TERM
EOF
  chmod 644 "$AUTOLOGIN"
  echo "[OK]  Updated getty@tty1 autologin.conf (Type=simple, fixed \\\\u escape)"
fi

# 6. Lazy-mount secondary 2TB HDD partitions on first access so they never block boot.
#    Keeps nofail and leaves mnt-vault.mount.d/10-shutdown-order.conf untouched so shutdown
#    continues unmounting /mnt/vault cleanly after user sessions exit.
if [[ -f "$FSTAB" ]]; then
  python3 - "$FSTAB" <<'PY'
import sys

p = sys.argv[1]
targets = {"/mnt/vault", "/mnt/archive", "/mnt/cold", "/mnt/apps", "/mnt/media"}
out = []
changed = []

for line in open(p, "r", encoding="utf-8").read().splitlines(True):
    stripped = line.strip()
    if not stripped or stripped.startswith("#"):
        out.append(line)
        continue
    parts = line.split()
    if len(parts) >= 4 and parts[1] in targets:
        opts = parts[3].split(",")
        added = False
        for req in ("noauto", "x-systemd.automount", "nofail"):
            if req not in opts:
                opts.append(req)
                added = True
        if added:
            parts[3] = ",".join(opts)
            line = "\t".join(parts) + "\n"
            changed.append(parts[1])
    out.append(line)

if changed:
    open(p, "w", encoding="utf-8").write("".join(out))
    print("[OK]  Enabled noauto,x-systemd.automount on: " + ", ".join(changed))
else:
    print("[OK]  /etc/fstab secondary HDD mounts already configured for automount")
PY
fi

# 7. Reload systemd unit graph (do NOT unmount active /mnt/* drives; takes effect next reboot)
systemctl daemon-reload
echo "[OK]  Reloaded systemd daemon"
echo "[INFO] Preserved /etc/systemd/system/mnt-vault.mount.d/10-shutdown-order.conf for clean shutdown"
echo "[INFO] Ctrl+Alt+F2..F6 remain active text consoles; Text Rescue TTY keeps tty1 visible"

echo "Done! Reboot to apply all changes."
