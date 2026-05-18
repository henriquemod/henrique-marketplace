"""Reasoning trace normalization for DeepSeek (and compatible providers).

Pure helpers for handling `reasoning_content` returned by DeepSeek-style
Chat Completions responses. No IO, no network, no SDK imports — callers
pass plain dicts (use `obj.model_dump()` on OpenAI SDK objects).

DeepSeek pitfall (multi-turn tool loop)
---------------------------------------
DeepSeek's reasoner family emits a `reasoning_content` field alongside
`content` on the assistant message (and on streaming `delta` chunks).
The pitfall: when re-sending the assistant message back to the model in
a multi-turn tool-calling loop, DeepSeek expects `reasoning_content` to
be PRESERVED on assistant turns that carry `tool_calls`, but stripped
from final/no-tool-call assistant turns. Other providers (e.g. OpenAI
o-series) require the field to be stripped entirely. Capability flag
`reasoning_resend_in_tool_loop` selects the behavior per provider.

See research record:
  20260518T172826Z-o-que-define-um-harness-eficiente-para-coding-agents-em-2026.json
"""

from __future__ import annotations

from dataclasses import dataclass
from typing import Iterable, Optional


_REASONING_KEY = "reasoning_content"


@dataclass(frozen=True)
class ReasoningEvent:
    """Trajectory event emitted when a reasoning trace is observed.

    Shape matches decision #13: ``{type: "reasoning", step: int, content: str}``.
    """

    step: int
    content: str
    type: str = "reasoning"


def _nonempty(value: object) -> Optional[str]:
    if isinstance(value, str) and value:
        return value
    return None


def extract_reasoning_from_message(message: dict) -> Optional[str]:
    """Return `reasoning_content` from a non-stream completion choice's message.

    Returns ``None`` when the field is absent, not a string, or empty.
    """
    if not isinstance(message, dict):
        return None
    return _nonempty(message.get(_REASONING_KEY))


def extract_reasoning_from_delta(delta: dict) -> Optional[str]:
    """Return `reasoning_content` from a streaming chunk's delta.

    Returns ``None`` when the field is absent, not a string, or empty.
    """
    if not isinstance(delta, dict):
        return None
    return _nonempty(delta.get(_REASONING_KEY))


def accumulate_stream_reasoning(deltas: Iterable[dict]) -> str:
    """Concatenate non-None reasoning fragments from an ordered iterable of deltas."""
    parts: list[str] = []
    for delta in deltas:
        fragment = extract_reasoning_from_delta(delta)
        if fragment is not None:
            parts.append(fragment)
    return "".join(parts)


def prepare_assistant_message_for_resend(
    assistant_message: dict,
    has_tool_calls: bool,
    provider_capabilities: dict,
) -> dict:
    """Return a copy of `assistant_message` ready to re-send in a tool loop.

    Behavior (decision #13):

    * When ``provider_capabilities['reasoning_resend_in_tool_loop']`` is truthy
      AND ``has_tool_calls`` is True → PRESERVE ``reasoning_content``
      (DeepSeek multi-turn rule for tool-calling assistant turns).
    * Otherwise → STRIP ``reasoning_content`` from the copy.

    The input dict is never mutated.
    """
    copy = dict(assistant_message) if isinstance(assistant_message, dict) else {}
    preserve = bool(provider_capabilities.get("reasoning_resend_in_tool_loop")) and bool(
        has_tool_calls
    )
    if not preserve and _REASONING_KEY in copy:
        copy.pop(_REASONING_KEY, None)
    return copy


__all__ = [
    "ReasoningEvent",
    "accumulate_stream_reasoning",
    "extract_reasoning_from_delta",
    "extract_reasoning_from_message",
    "prepare_assistant_message_for_resend",
]
