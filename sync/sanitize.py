"""Secret & credential scanner guarding pull_from_system.py before commit/push."""
from __future__ import annotations

import os
import re
from pathlib import Path
from typing import Any

SECRET_PATTERNS = [
    ("GitHub PAT (classic)", re.compile(r"\bgh[pousr]_[A-Za-z0-9]{30,}\b")),
    ("GitHub PAT (fine-grained)", re.compile(r"\bgithub_pat_[A-Za-z0-9_]{30,}\b")),
    ("AWS Access Key", re.compile(r"\bAKIA[0-9A-Z]{16}\b")),
    ("Private Key Header", re.compile(r"-----BEGIN (?:RSA |OPENSSH |EC |DSA )?PRIVATE KEY-----")),
    ("Generic API Key", re.compile(r"\bsk-[A-Za-z0-9_-]{32,}\b")),
    ("Owlmic Private Key", re.compile(r'"privateProtected"\s*:')),
]

SKIP_DIRS = {".git", "assets", "__pycache__"}
SKIP_EXTS = {".png", ".jpg", ".jpeg", ".webp", ".ttf", ".otf", ".zst", ".exe", ".bin"}


def scan_repo(repo_root: Path, reg: dict[str, Any]) -> list[str]:
    """Return a list of security findings; empty list means clean."""
    findings: list[str] = []
    blocked = set(reg["security"]["blocked_names"])

    for root, dirs, files in os.walk(repo_root):
        root_p = Path(root)
        dirs[:] = [d for d in dirs if d not in SKIP_DIRS]
        for fname in files:
            fp = root_p / fname
            rel = fp.relative_to(repo_root)
            if fname in blocked:
                findings.append(f"Blocked secret filename present: {rel}")
                continue
            if fp.suffix.lower() in SKIP_EXTS:
                continue
            # Skip vendored uosc binaries
            if "mpv/scripts/uosc/bin" in str(rel):
                continue
            try:
                if fp.stat().st_size > 1_000_000:
                    continue
                text = fp.read_text(encoding="utf-8", errors="ignore")
            except OSError:
                continue
            for label, pat in SECRET_PATTERNS:
                if pat.search(text):
                    findings.append(f"{label} matched in {rel}")
    return findings
