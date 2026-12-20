#!/usr/bin/env bash
# Convenience wrapper -> pull_from_system.py (live PC & ~/workstation -> repo)
set -euo pipefail
SYNC_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
exec python3 "$SYNC_DIR/pull_from_system.py" "$@"
