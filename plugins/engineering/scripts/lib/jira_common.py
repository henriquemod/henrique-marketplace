"""Jira auth + URL primitives for hspec scripts.

Python stdlib only. No network I/O at import time.
"""

import base64
import json
import os
import socket
import sys
import urllib.error
import urllib.request
from urllib.parse import urlencode, urlsplit, urlunsplit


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


class JiraNetworkError(Exception):
    """Raised when a network-level failure occurs talking to Jira."""


def _parse_body(raw: bytes) -> dict:
    if not raw:
        return {}
    try:
        parsed = json.loads(raw.decode("utf-8", errors="replace"))
    except (ValueError, UnicodeDecodeError):
        return {}
    if isinstance(parsed, dict):
        return parsed
    return {}


def http_request(method, path, env, body=None, query=None, verbose=False):
    """Perform an HTTP request against the Jira API.

    Returns ``(status_code, parsed_json_dict)``. On HTTPError, returns the
    error code and best-effort parsed body. On network/socket errors, raises
    ``JiraNetworkError``.
    """
    url = env["url"] + path
    if query:
        url = url + ("&" if "?" in url else "?") + urlencode(query)

    data = None
    if body is not None:
        data = json.dumps(body).encode("utf-8")

    headers = auth_header(env)
    req = urllib.request.Request(url, data=data, headers=headers, method=method)

    if verbose:
        sys.stderr.write(f"{method} {url}\n")

    try:
        with urllib.request.urlopen(req) as resp:
            status = resp.getcode()
            raw = resp.read()
            if verbose:
                sys.stderr.write(raw.decode("utf-8", errors="replace") + "\n")
            return status, _parse_body(raw)
    except urllib.error.HTTPError as e:
        raw = b""
        try:
            raw = e.read()
        except Exception:
            raw = b""
        if verbose:
            sys.stderr.write(raw.decode("utf-8", errors="replace") + "\n")
        return e.code, _parse_body(raw)
    except urllib.error.URLError as e:
        raise JiraNetworkError(str(e))
    except socket.error as e:
        raise JiraNetworkError(str(e))


_DEFAULT_MESSAGES = {
    "AUTH_MISSING": (
        "Variáveis de ambiente Jira ausentes. "
        "Exporte JIRA_API_TOKEN, JIRA_USERNAME e JIRA_URL antes de rodar este comando."
    ),
    "NOT_FOUND": "Ticket não encontrado.",
    "FORBIDDEN": "Acesso negado ao recurso Jira.",
    "INVALID_TICKET": "Formato de ticket inválido.",
    "NETWORK": "Falha de rede ao contatar Jira.",
    "UNKNOWN": "Erro desconhecido.",
}


def format_error(code, msg=None) -> str:
    """Format a single-line JSON error payload (no trailing newline)."""
    if code not in _DEFAULT_MESSAGES:
        raise ValueError(f"unknown error code: {code}")
    text = msg if msg is not None else _DEFAULT_MESSAGES[code]
    payload = {"ok": False, "code": code, "msg": text}
    out = json.dumps(payload, ensure_ascii=False, separators=(",", ":"))
    return out.replace("\n", "")


def map_http_status(status) -> str:
    """Map an HTTP status code to a format_error code."""
    if status in (401, 403):
        return "FORBIDDEN"
    if status == 404:
        return "NOT_FOUND"
    if status == 400:
        return "INVALID_TICKET"
    return "UNKNOWN"
