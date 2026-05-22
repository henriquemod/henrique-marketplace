"""Unit tests for llm_harness.reasoning."""

from __future__ import annotations

import pytest

from llm_harness.reasoning import (
    accumulate_stream_reasoning,
    extract_reasoning_from_delta,
    extract_reasoning_from_message,
    prepare_assistant_message_for_resend,
)


# --- extract_reasoning_from_message ------------------------------------------


def test_extract_from_message_returns_string() -> None:
    assert extract_reasoning_from_message({"reasoning_content": "pensando"}) == "pensando"


def test_extract_from_message_returns_none_when_missing() -> None:
    assert extract_reasoning_from_message({"content": "oi"}) is None


def test_extract_from_message_returns_none_for_empty_or_wrong_type() -> None:
    assert extract_reasoning_from_message({"reasoning_content": ""}) is None
    assert extract_reasoning_from_message({"reasoning_content": 42}) is None
    assert extract_reasoning_from_message("nao-dict") is None  # type: ignore[arg-type]


# --- extract_reasoning_from_delta --------------------------------------------


def test_extract_from_delta_returns_string() -> None:
    assert extract_reasoning_from_delta({"reasoning_content": "frag"}) == "frag"


def test_extract_from_delta_returns_none_when_missing_or_empty() -> None:
    assert extract_reasoning_from_delta({}) is None
    assert extract_reasoning_from_delta({"reasoning_content": ""}) is None
    assert extract_reasoning_from_delta(None) is None  # type: ignore[arg-type]


# --- accumulate_stream_reasoning ---------------------------------------------


def test_accumulate_preserves_order_and_skips_empty() -> None:
    deltas = [
        {"reasoning_content": "a"},
        {"content": "outro"},
        {"reasoning_content": ""},
        {"reasoning_content": "b"},
        {"reasoning_content": "c"},
    ]
    assert accumulate_stream_reasoning(deltas) == "abc"


def test_accumulate_empty_iterable() -> None:
    assert accumulate_stream_reasoning([]) == ""


# --- prepare_assistant_message_for_resend (truth table) ----------------------


@pytest.mark.parametrize(
    "has_tool_calls,resend_cap,expect_preserved",
    [
        (True, True, True),    # DeepSeek tool-call turn → preserva
        (True, False, False),  # outro provider, tool-call → strip
        (False, True, False),  # DeepSeek final turn → strip
        (False, False, False), # outro provider, final → strip
    ],
    ids=["deepseek_tool", "openai_tool", "deepseek_final", "openai_final"],
)
def test_prepare_assistant_message_truth_table(
    has_tool_calls: bool, resend_cap: bool, expect_preserved: bool
) -> None:
    msg = {
        "role": "assistant",
        "content": "resposta",
        "reasoning_content": "raciocinio",
    }
    caps = {"reasoning_resend_in_tool_loop": resend_cap}
    out = prepare_assistant_message_for_resend(msg, has_tool_calls, caps)
    if expect_preserved:
        assert out.get("reasoning_content") == "raciocinio"
    else:
        assert "reasoning_content" not in out
    # input nunca é mutado
    assert msg["reasoning_content"] == "raciocinio"


def test_prepare_assistant_message_handles_missing_reasoning() -> None:
    msg = {"role": "assistant", "content": "oi"}
    out = prepare_assistant_message_for_resend(
        msg, has_tool_calls=True, provider_capabilities={"reasoning_resend_in_tool_loop": True}
    )
    assert "reasoning_content" not in out
    assert out["content"] == "oi"
