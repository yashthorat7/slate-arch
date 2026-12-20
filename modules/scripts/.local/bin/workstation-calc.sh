#!/usr/bin/env bash
set -euo pipefail

export QT_QPA_PLATFORM=wayland
exec /usr/bin/qml6 "$HOME/.config/workstation-calc/main.qml" "$@"
