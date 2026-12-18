"""Produce an account-free preview of the same local user interface."""

import re
from base64 import b64encode
from hashlib import sha256
from pathlib import Path

w = Path(__file__).resolve().parents[1] / "Web"
s = (
    (w / "index.html")
    .read_text()
    .replace(
        '<link rel="stylesheet" href="style.css">',
        "<style>" + (w / "style.css").read_text() + "</style>",
    )
)
hashes = []


def inline(m):
    js = (w / m[1]).read_text()
    hashes.append("'sha256-" + b64encode(sha256(js.encode()).digest()).decode() + "'")
    return "<script>" + js + "</script>"


s = re.sub(r'<script src="([^"]+)"></script>', inline, s)
s = s.replace("script-src 'self'", "script-src " + " ".join(hashes))
(w.parent.parent / "KroSecret-XP-Preview.html").write_text(s)
