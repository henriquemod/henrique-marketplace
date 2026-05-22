"""Unit tests for llm_harness.providers."""

from __future__ import annotations

import pytest

from llm_harness.providers import (
    Provider,
    ProviderError,
    get_api_key,
    get_provider,
)


def test_get_provider_deepseek_returns_expected_values() -> None:
    p = get_provider("deepseek")
    assert isinstance(p, Provider)
    assert p.name == "deepseek"
    assert p.base_url == "https://api.deepseek.com"
    assert p.api_key_env == "DEEPSEEK_API_KEY"
    assert p.default_model == "deepseek-v4-pro"
    assert p.capabilities.get("reasoning") is True
    assert p.capabilities.get("streaming") is True
    assert p.capabilities.get("tools") is True
    assert p.capabilities.get("reasoning_resend_in_tool_loop") is True


def test_get_provider_unknown_raises() -> None:
    with pytest.raises(ProviderError) as exc:
        get_provider("nope")
    assert "nope" in str(exc.value)


def test_get_api_key_reads_from_env(monkeypatch: pytest.MonkeyPatch) -> None:
    monkeypatch.setenv("DEEPSEEK_API_KEY", "sk-test-123")
    p = get_provider("deepseek")
    assert get_api_key(p) == "sk-test-123"


def test_get_api_key_raises_when_unset(monkeypatch: pytest.MonkeyPatch) -> None:
    monkeypatch.delenv("DEEPSEEK_API_KEY", raising=False)
    p = get_provider("deepseek")
    with pytest.raises(ProviderError) as exc:
        get_api_key(p)
    msg = str(exc.value)
    assert "DEEPSEEK_API_KEY" in msg
    # mensagem em pt-BR
    assert "não definida" in msg or "nao definida" in msg
