"""Agent loop: streaming, tool dispatch, retry, artifact write.

stdout is never touched. All human-readable output flows through LiveStream
(live.txt + stderr mirror). See decisions #4 and #14.
"""

from __future__ import annotations

import json
import os
import shutil
import time
from datetime import datetime, timezone
from pathlib import Path
from typing import Any, Dict, List, Optional

from .providers import build_client, get_provider
from .reasoning import prepare_assistant_message_for_resend
from .schema import (
    DEFAULT_MAX_CALLS,
    DEFAULT_STREAMING,
    DEFAULT_TOOLS_ENABLED,
    load_briefing,
)
from .telemetry import TelemetryWriter
from .tools import TOOL_SCHEMAS, make_tool_registry
from .trajectory import LiveStream, RunDir, TrajectoryWriter


class HarnessError(Exception):
    """Erro generico do harness (mensagem em pt-BR)."""


class LoopBudgetExceeded(Exception):
    """Limite de chamadas de ferramenta (max_calls) excedido."""


_MAX_ATTEMPTS = 3
_BACKOFFS = (1.0, 2.0, 4.0)


def _utc_iso() -> str:
    return datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")


def _resolve_task_slug() -> str:
    state_path = Path(".hspec") / "state.json"
    try:
        with state_path.open("r", encoding="utf-8") as fh:
            state = json.load(fh)
    except FileNotFoundError as exc:
        raise HarnessError(
            f"estado hspec ausente: {state_path} nao encontrado"
        ) from exc
    except json.JSONDecodeError as exc:
        raise HarnessError(
            f"estado hspec invalido: {state_path} nao e JSON valido"
        ) from exc
    slug = state.get("active_task")
    if not isinstance(slug, str) or not slug:
        raise HarnessError(
            "estado hspec invalido: 'active_task' ausente ou vazio"
        )
    return slug


def _filter_schemas(enabled: List[str]) -> List[dict]:
    return [s for s in TOOL_SCHEMAS if s["function"]["name"] in enabled]


def _call_with_retry(
    client: Any,
    telemetry: TelemetryWriter,
    model: str,
    **kwargs: Any,
) -> tuple[Any, int]:
    last_exc: Optional[BaseException] = None
    for attempt in range(_MAX_ATTEMPTS):
        started = time.monotonic()
        try:
            result = client.chat.completions.create(model=model, **kwargs)
            latency_ms = int((time.monotonic() - started) * 1000)
            telemetry.record(
                {
                    "ts": _utc_iso(),
                    "model": model,
                    "latency_ms": latency_ms,
                    "tokens_in": 0,
                    "tokens_out": 0,
                    "retries": attempt,
                    "error": None,
                }
            )
            return result, attempt
        except Exception as exc:  # noqa: BLE001
            latency_ms = int((time.monotonic() - started) * 1000)
            last_exc = exc
            telemetry.record(
                {
                    "ts": _utc_iso(),
                    "model": model,
                    "latency_ms": latency_ms,
                    "tokens_in": 0,
                    "tokens_out": 0,
                    "retries": attempt,
                    "error": str(exc),
                }
            )
            if attempt < _MAX_ATTEMPTS - 1:
                time.sleep(_BACKOFFS[attempt])
                continue
            raise HarnessError(
                f"falha na chamada ao provider apos {_MAX_ATTEMPTS} tentativas: {exc}"
            ) from last_exc
    raise HarnessError("loop de retry exauriu sem retorno")


def _dispatch_tool_call(
    registry: Dict[str, Any], name: str, arguments_json: str
) -> str:
    try:
        args = json.loads(arguments_json) if arguments_json else {}
    except json.JSONDecodeError as exc:
        return json.dumps(
            {"ok": False, "error": f"argumentos JSON invalidos: {exc.msg}"},
            ensure_ascii=False,
        )
    if not isinstance(args, dict):
        return json.dumps(
            {"ok": False, "error": "argumentos devem ser objeto JSON"},
            ensure_ascii=False,
        )
    fn = registry.get(name)
    if fn is None:
        return json.dumps(
            {"ok": False, "error": f"ferramenta nao habilitada: {name}"},
            ensure_ascii=False,
        )
    try:
        result = fn(**args)
    except TypeError as exc:
        return json.dumps(
            {"ok": False, "error": f"argumentos invalidos para {name}: {exc}"},
            ensure_ascii=False,
        )
    except Exception as exc:  # noqa: BLE001
        return json.dumps(
            {"ok": False, "error": f"erro em {name}: {exc}"},
            ensure_ascii=False,
        )
    return json.dumps(result, ensure_ascii=False)


def _consume_stream(stream: Any, live: LiveStream) -> dict:
    content_parts: List[str] = []
    reasoning_parts: List[str] = []
    tool_calls_by_index: Dict[int, Dict[str, Any]] = {}
    for chunk in stream:
        choices = getattr(chunk, "choices", None) or []
        if not choices:
            continue
        delta = choices[0].delta
        delta_dict = (
            delta.model_dump() if hasattr(delta, "model_dump") else dict(delta)
        )
        rc = delta_dict.get("reasoning_content")
        if isinstance(rc, str) and rc:
            reasoning_parts.append(rc)
            live.emit("reasoning", rc)
        c = delta_dict.get("content")
        if isinstance(c, str) and c:
            content_parts.append(c)
            live.emit("content", c)
        tcs = delta_dict.get("tool_calls") or []
        for tc in tcs:
            idx = tc.get("index", 0)
            slot = tool_calls_by_index.setdefault(
                idx,
                {
                    "id": None,
                    "type": "function",
                    "function": {"name": "", "arguments": ""},
                },
            )
            if tc.get("id"):
                slot["id"] = tc["id"]
            fn = tc.get("function") or {}
            if fn.get("name"):
                slot["function"]["name"] = fn["name"]
            if fn.get("arguments"):
                slot["function"]["arguments"] += fn["arguments"]
    msg: Dict[str, Any] = {
        "role": "assistant",
        "content": "".join(content_parts),
    }
    if reasoning_parts:
        msg["reasoning_content"] = "".join(reasoning_parts)
    if tool_calls_by_index:
        msg["tool_calls"] = [
            tool_calls_by_index[k] for k in sorted(tool_calls_by_index.keys())
        ]
    return msg


def _message_from_nonstream(response: Any, live: LiveStream) -> dict:
    choice = response.choices[0]
    msg = choice.message
    msg_dict = msg.model_dump() if hasattr(msg, "model_dump") else dict(msg)
    rc = msg_dict.get("reasoning_content")
    if isinstance(rc, str) and rc:
        live.emit("reasoning", rc)
    c = msg_dict.get("content")
    if isinstance(c, str) and c:
        live.emit("content", c)
    return msg_dict


def run(briefing_path: str) -> str:
    briefing = load_briefing(briefing_path)

    provider = get_provider(briefing["provider"])
    client = build_client(provider)

    task_slug = _resolve_task_slug()
    run_dir = RunDir.create(task_slug, briefing["purpose"])
    trajectory = TrajectoryWriter(run_dir)
    telemetry = TelemetryWriter(run_dir)
    live = LiveStream(run_dir)

    tools_cfg = briefing.get("tools") or {}
    allowlist_root = tools_cfg.get("allowlist_root", os.getcwd())
    enabled = list(tools_cfg.get("enabled") or DEFAULT_TOOLS_ENABLED)
    max_calls = int(tools_cfg.get("max_calls", DEFAULT_MAX_CALLS))
    registry = make_tool_registry(allowlist_root, enabled)
    schemas = _filter_schemas(enabled)

    streaming = briefing.get("streaming", DEFAULT_STREAMING)
    reasoning_effort = briefing.get("reasoning_effort", "high")

    messages: List[Dict[str, Any]] = [dict(m) for m in briefing["messages"]]
    tool_call_count = 0
    step = 0
    final_text = ""

    while True:
        step += 1
        kwargs: Dict[str, Any] = {
            "messages": messages,
            "stream": streaming,
            "extra_body": {"thinking": {"type": "enabled"}},
            "reasoning_effort": reasoning_effort,
        }
        if schemas:
            kwargs["tools"] = schemas

        result, _ = _call_with_retry(
            client, telemetry, briefing["model"], **kwargs
        )

        if streaming:
            assistant_msg = _consume_stream(result, live)
        else:
            assistant_msg = _message_from_nonstream(result, live)

        rc = assistant_msg.get("reasoning_content")
        if isinstance(rc, str) and rc:
            trajectory.write_event(
                {"type": "reasoning", "step": step, "content": rc}
            )

        tool_calls = assistant_msg.get("tool_calls") or []
        content_text = assistant_msg.get("content") or ""

        if not tool_calls:
            trajectory.write_event(
                {"type": "response", "step": step, "content": content_text}
            )
            final_text = content_text
            break

        prepared = prepare_assistant_message_for_resend(
            assistant_msg,
            has_tool_calls=True,
            provider_capabilities=provider.capabilities,
        )
        messages.append(prepared)

        for tc in tool_calls:
            if tool_call_count >= max_calls:
                raise LoopBudgetExceeded(
                    f"limite de chamadas de ferramenta excedido (max_calls={max_calls})"
                )
            tool_call_count += 1
            fn = tc.get("function") or {}
            name = fn.get("name", "")
            args_raw = fn.get("arguments", "") or ""
            call_id = tc.get("id") or f"call_{step}_{tool_call_count}"
            live.emit("tool_call", f"{name} {args_raw}")
            trajectory.write_event(
                {
                    "type": "tool_call",
                    "step": step,
                    "name": name,
                    "arguments": args_raw,
                    "id": call_id,
                }
            )
            observation = _dispatch_tool_call(registry, name, args_raw)
            live.emit("tool_result", observation)
            trajectory.write_event(
                {
                    "type": "observation",
                    "step": step,
                    "name": name,
                    "id": call_id,
                    "content": observation,
                }
            )
            messages.append(
                {
                    "role": "tool",
                    "tool_call_id": call_id,
                    "content": observation,
                }
            )

    output_schema = briefing.get("output_schema")
    if output_schema is not None:
        try:
            parsed = json.loads(final_text)
        except json.JSONDecodeError as exc:
            raise HarnessError(
                f"saida final nao e JSON valido conforme output_schema: {exc.msg}"
            ) from exc
        if not isinstance(parsed, dict):
            raise HarnessError(
                "saida final deve ser objeto JSON quando output_schema esta presente"
            )

    output_path = Path(briefing["output_path"])
    output_path.parent.mkdir(parents=True, exist_ok=True)
    output_path.write_text(final_text, encoding="utf-8")

    try:
        shutil.copy2(output_path, run_dir.path / output_path.name)
    except OSError:
        pass

    return str(output_path.resolve())


__all__ = ["HarnessError", "LoopBudgetExceeded", "run"]
