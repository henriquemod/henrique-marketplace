"""Jira auth + URL primitives for hspec scripts.

Python stdlib only. No network I/O at import time.
"""

import base64
import json
import os
import sys
from urllib.parse import urlsplit, urlunsplit


def normalize_url(raw: str) -> str:
    """Normalize a Jira base URL.

    - Strips trailing slashes.
    - Prepends ``https://`` when no scheme is present.
    - Lowercases the host portion.
    """
    if raw is None:
        return ""
    s = str(raw).strip()
    if not s:
        return ""
    # Strip trailing slashes
    while s.endswith("/"):
        s = s[:-1]
    # Prepend scheme if missing
    if "://" not in s:
        s = "https://" + s
    parts = urlsplit(s)
    netloc = parts.netloc.lower()
    return urlunsplit((parts.scheme.lower(), netloc, parts.path, parts.query, parts.fragment))


def _emit_auth_missing_and_exit() -> None:
    msg = (
        "Variáveis de ambiente Jira ausentes. "
        "Exporte JIRA_API_TOKEN, JIRA_USERNAME e JIRA_URL antes de rodar este comando."
    )
    payload = {"ok": False, "code": "AUTH_MISSING", "msg": msg}
    sys.stderr.write(json.dumps(payload, ensure_ascii=False) + "\n")
    sys.exit(1)


def load_jira_env() -> dict:
    """Load Jira credentials from environment.

    Returns ``{"token", "username", "url"}`` with URL normalized.
    On any missing/empty var, emits single-line JSON error to stderr and exits 1.
    """
    token = os.environ.get("JIRA_API_TOKEN", "")
    username = os.environ.get("JIRA_USERNAME", "")
    url = os.environ.get("JIRA_URL", "")
    if not token or not username or not url:
        _emit_auth_missing_and_exit()
    return {
        "token": token,
        "username": username,
        "url": normalize_url(url),
    }


def auth_header(env: dict) -> dict:
    """Build HTTP headers for a Jira Basic-auth request."""
    raw = f"{env['username']}:{env['token']}".encode("utf-8")
    encoded = base64.b64encode(raw).decode("ascii")
    return {
        "Authorization": f"Basic {encoded}",
        "Accept": "application/json",
        "Content-Type": "application/json",
    }
