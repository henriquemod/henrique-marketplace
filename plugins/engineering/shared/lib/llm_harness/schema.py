"""Briefing schema for the llm_harness package.

Defines and validates the JSON briefing consumed by ``harness.run``. Mirrors
the validation style of ``plugins/engineering/scripts/research-dispatch-impl.sh``:
fail fast on the first invalid key with a pt-BR message and raise
:class:`BriefingError`.

Public surface (re-exported by the package ``__init__``):

* :class:`BriefingError`
* :func:`load_briefing`
* :func:`validate_briefing`

This module is intentionally network-free and side-effect-free.
"""

from __future__ import annotations

import json
import re
from typing import Any, Dict


# ---------------------------------------------------------------------------
# Errors
# ---------------------------------------------------------------------------


class BriefingError(Exception):
    """Raised when a briefing dict fails schema validation.

    The message is always in pt-BR and identifies the first failing key, in
    the same style as ``research-dispatch-impl.sh``.
    """


# ---------------------------------------------------------------------------
# Constants
# ---------------------------------------------------------------------------


_VALID_ROLES = {"system", "user", "assistant", "tool"}
_VALID_REASONING_EFFORT = {"minimal", "low", "medium", "high", "max"}
_VALID_TOOLS = {"read_file", "list_dir", "grep"}
_PURPOSE_RE = re.compile(r"^[a-z0-9-]{1,40}$")

DEFAULT_MAX_CALLS = 32
DEFAULT_TOOLS_ENABLED = ("read_file", "list_dir", "grep")
DEFAULT_STREAMING = True


# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------


def _type_name(value: Any) -> str:
    """Return a human-readable type name in pt-BR style (matches jq tokens)."""
    if value is None:
        return "null"
    if isinstance(value, bool):
        return "boolean"
    if isinstance(value, str):
        return "string"
    if isinstance(value, int):
        return "integer"
    if isinstance(value, float):
        return "number"
    if isinstance(value, list):
        return "array"
    if isinstance(value, dict):
        return "object"
    return type(value).__name__


def _require_key(obj: Dict[str, Any], key: str) -> None:
    if key not in obj:
        raise BriefingError(
            f"briefing invalido: chave obrigatoria '{key}' ausente"
        )


def _require_string(obj: Dict[str, Any], key: str, *, allow_empty: bool = False) -> str:
    value = obj[key]
    if not isinstance(value, str):
        raise BriefingError(
            f"briefing invalido: chave '{key}' deve ser string "
            f"(tipo atual: {_type_name(value)})"
        )
    if not allow_empty and not value:
        raise BriefingError(
            f"briefing invalido: chave '{key}' nao pode ser vazia"
        )
    return value


# ---------------------------------------------------------------------------
# Public API
# ---------------------------------------------------------------------------


def validate_briefing(obj: Dict[str, Any]) -> None:
    """Validate a briefing dict in place. Raises :class:`BriefingError` on the first failure."""
    if not isinstance(obj, dict):
        raise BriefingError(
            f"briefing invalido: raiz deve ser objeto (tipo atual: {_type_name(obj)})"
        )

    # provider
    _require_key(obj, "provider")
    _require_string(obj, "provider")

    # model
    _require_key(obj, "model")
    _require_string(obj, "model")

    # messages
    _require_key(obj, "messages")
    messages = obj["messages"]
    if not isinstance(messages, list):
        raise BriefingError(
            f"briefing invalido: chave 'messages' deve ser array "
            f"(tipo atual: {_type_name(messages)})"
        )
    if not messages:
        raise BriefingError(
            "briefing invalido: chave 'messages' nao pode ser vazia"
        )
    for idx, msg in enumerate(messages):
        if not isinstance(msg, dict):
            raise BriefingError(
                f"briefing invalido: messages[{idx}] deve ser objeto "
                f"(tipo atual: {_type_name(msg)})"
            )
        if "role" not in msg:
            raise BriefingError(
                f"briefing invalido: messages[{idx}].role ausente"
            )
        if msg["role"] not in _VALID_ROLES:
            raise BriefingError(
                f"briefing invalido: messages[{idx}].role invalido: "
                f"'{msg['role']}'. Esperado: system|user|assistant|tool"
            )
        if "content" not in msg:
            raise BriefingError(
                f"briefing invalido: messages[{idx}].content ausente"
            )
        if not isinstance(msg["content"], str):
            raise BriefingError(
                f"briefing invalido: messages[{idx}].content deve ser string "
                f"(tipo atual: {_type_name(msg['content'])})"
            )

    # output_path
    _require_key(obj, "output_path")
    _require_string(obj, "output_path")

    # purpose
    _require_key(obj, "purpose")
    purpose = _require_string(obj, "purpose")
    if not _PURPOSE_RE.match(purpose):
        raise BriefingError(
            f"briefing invalido: chave 'purpose' deve casar com "
            f"[a-z0-9-]{{1,40}} (valor atual: '{purpose}')"
        )

    # optional: output_schema
    if "output_schema" in obj and not isinstance(obj["output_schema"], dict):
        raise BriefingError(
            f"briefing invalido: chave 'output_schema' deve ser objeto "
            f"(tipo atual: {_type_name(obj['output_schema'])})"
        )

    # optional: tools
    if "tools" in obj:
        tools = obj["tools"]
        if not isinstance(tools, dict):
            raise BriefingError(
                f"briefing invalido: chave 'tools' deve ser objeto "
                f"(tipo atual: {_type_name(tools)})"
            )
        if "allowlist_root" in tools:
            if not isinstance(tools["allowlist_root"], str) or not tools["allowlist_root"]:
                raise BriefingError(
                    "briefing invalido: chave 'tools.allowlist_root' deve ser "
                    "string nao vazia"
                )
        if "max_calls" in tools:
            mc = tools["max_calls"]
            if isinstance(mc, bool) or not isinstance(mc, int) or mc < 0:
                raise BriefingError(
                    f"briefing invalido: chave 'tools.max_calls' deve ser "
                    f"inteiro nao negativo (valor atual: {mc!r})"
                )
        if "enabled" in tools:
            enabled = tools["enabled"]
            if not isinstance(enabled, list):
                raise BriefingError(
                    f"briefing invalido: chave 'tools.enabled' deve ser array "
                    f"(tipo atual: {_type_name(enabled)})"
                )
            for item in enabled:
                if item not in _VALID_TOOLS:
                    raise BriefingError(
                        f"briefing invalido: chave 'tools.enabled' contem valor "
                        f"invalido: '{item}'. Esperado subconjunto de "
                        f"read_file|list_dir|grep"
                    )

    # optional: reasoning_effort
    if "reasoning_effort" in obj:
        re_val = obj["reasoning_effort"]
        if re_val not in _VALID_REASONING_EFFORT:
            raise BriefingError(
                f"briefing invalido: chave 'reasoning_effort' invalida: "
                f"'{re_val}'. Esperado: minimal|low|medium|high|max"
            )

    # optional: streaming
    if "streaming" in obj and not isinstance(obj["streaming"], bool):
        raise BriefingError(
            f"briefing invalido: chave 'streaming' deve ser boolean "
            f"(tipo atual: {_type_name(obj['streaming'])})"
        )


def load_briefing(path: str) -> Dict[str, Any]:
    """Load a briefing JSON file from ``path``, validate it, return the dict."""
    try:
        with open(path, "r", encoding="utf-8") as fh:
            data = json.load(fh)
    except FileNotFoundError as exc:
        raise BriefingError(
            f"briefing invalido: {path} nao encontrado"
        ) from exc
    except json.JSONDecodeError as exc:
        raise BriefingError(
            f"briefing invalido: {path} nao e JSON valido ({exc.msg})"
        ) from exc

    validate_briefing(data)
    return data


__all__ = ["BriefingError", "load_briefing", "validate_briefing"]
