#!/usr/bin/env bash
# Convenience wrapper -> pull_from_system.py (live PC & ~/workstation -> repo)
set -euo pipefail
REPO_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
exec python3 "$REPO_DIR/pull_from_system.py" "$@"
