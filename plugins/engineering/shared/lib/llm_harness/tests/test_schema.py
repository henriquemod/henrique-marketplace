"""Unit tests for llm_harness.schema."""

from __future__ import annotations

import copy

import pytest

from llm_harness.schema import (
    BriefingError,
    DEFAULT_MAX_CALLS,
    validate_briefing,
)


def _valid_briefing() -> dict:
    return {
        "provider": "deepseek",
        "model": "deepseek-v4-pro",
        "messages": [{"role": "user", "content": "oi"}],
        "output_path": "/tmp/out.json",
        "purpose": "minha-pesquisa-01",
    }


def test_happy_path_accepts_minimal_valid_briefing() -> None:
    validate_briefing(_valid_briefing())


def test_happy_path_accepts_optional_keys() -> None:
    briefing = _valid_briefing()
    briefing["tools"] = {"enabled": ["read_file", "grep"], "max_calls": 4}
    briefing["reasoning_effort"] = "medium"
    briefing["streaming"] = False
    briefing["output_schema"] = {"type": "object"}
    validate_briefing(briefing)


# --- failure: chaves obrigatórias ausentes -----------------------------------


@pytest.mark.parametrize(
    "key",
    ["provider", "model", "messages", "output_path", "purpose"],
)
def test_missing_required_key_raises(key: str) -> None:
    briefing = _valid_briefing()
    briefing.pop(key)
    with pytest.raises(BriefingError) as exc:
        validate_briefing(briefing)
    assert key in str(exc.value), f"mensagem deveria citar a chave '{key}'"


# --- purpose slug regex -------------------------------------------------------


@pytest.mark.parametrize(
    "bad",
    ["", "Tem-Maiuscula", "espaço-aqui", "x" * 41, "under_score", "ponto.aqui"],
)
def test_purpose_slug_rejects_invalid(bad: str) -> None:
    briefing = _valid_briefing()
    briefing["purpose"] = bad
    with pytest.raises(BriefingError):
        validate_briefing(briefing)


@pytest.mark.parametrize("good", ["a", "abc-123", "x" * 40, "0-1-2"])
def test_purpose_slug_accepts_valid(good: str) -> None:
    briefing = _valid_briefing()
    briefing["purpose"] = good
    validate_briefing(briefing)


# --- tools.max_calls default --------------------------------------------------


def test_tools_max_calls_default_is_exported_and_positive() -> None:
    # The constant exists and is a positive int. The library treats absence as
    # "use default" — validation does not inject the default into the dict.
    assert isinstance(DEFAULT_MAX_CALLS, int)
    assert DEFAULT_MAX_CALLS > 0

    briefing = _valid_briefing()
    briefing["tools"] = {}  # max_calls ausente → default aplicado pelo runtime
    validate_briefing(briefing)
    # validate_briefing nao muta o dict para preencher default
    assert "max_calls" not in briefing["tools"]


def test_tools_max_calls_rejects_negative() -> None:
    briefing = _valid_briefing()
    briefing["tools"] = {"max_calls": -1}
    with pytest.raises(BriefingError):
        validate_briefing(briefing)


def test_tools_max_calls_rejects_bool() -> None:
    briefing = _valid_briefing()
    briefing["tools"] = {"max_calls": True}
    with pytest.raises(BriefingError):
        validate_briefing(briefing)


# --- reasoning_effort enum ----------------------------------------------------


@pytest.mark.parametrize("good", ["minimal", "low", "medium", "high", "max"])
def test_reasoning_effort_accepts_enum(good: str) -> None:
    briefing = _valid_briefing()
    briefing["reasoning_effort"] = good
    validate_briefing(briefing)


@pytest.mark.parametrize("bad", ["ultra", "MEDIUM", "", "none", 1])
def test_reasoning_effort_rejects_invalid(bad: object) -> None:
    briefing = _valid_briefing()
    briefing["reasoning_effort"] = bad
    with pytest.raises(BriefingError):
        validate_briefing(briefing)


def test_messages_must_be_nonempty_list() -> None:
    briefing = _valid_briefing()
    briefing["messages"] = []
    with pytest.raises(BriefingError):
        validate_briefing(copy.deepcopy(briefing))
