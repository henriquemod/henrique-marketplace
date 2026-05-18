---
name: web-research
description: Shared protocol for hspec skills (grill, create-plan, audit) delegating open external questions to a backend (Gemini/Codex CLI or Claude fallback) with fixed briefing + schema at shared/lib/research-schema.json. Use WHEN consumer skill needs current external facts codebase/conversation lack. Triggers/ "preciso de research externo", "fetch external facts", "delegate to web-research"; consumer invokes with briefing; checking current docs of ext lib NOT the research gate (use hspec-research); NOT visual/UI (use hspec-ui-research); NOT for this codebase (use Read/Grep); NOT standalone user-facing.
---

<required_reading>
- plugins/engineering/shared/REQUIRED-READING.md
- plugins/engineering/shared/CONTEXT-BUDGET.md
- plugins/engineering/shared/TRIGGER-SURFACE.md
- plugins/engineering/shared/LANGUAGE-POLICY.md
- plugins/engineering/shared/lib/research-schema.json
</required_reading>

> **Language:** Durable artifacts in this skill are authored in en-US per [LANGUAGE-POLICY.md](../../LANGUAGE-POLICY.md). pt-BR exceptions are listed there.

> Output schema: see `plugins/engineering/shared/lib/research-schema.json`. The schema string consumers paste into `briefing.output_schema` derives from that file (the literal canonical text below stays as an operational example).

> Web-research scope: this section defines the canonical scope; shared consumers reference it via `plugins/engineering/shared/PRECONDITIONS.md` (Web-research scope disclaimer).

Contracts: see ./CONTRACTS.md

This SKILL defines the protocol consumer skills follow when they need to delegate an open question to an external research backend. The data contracts (briefing input + fixed output schema) live in `./CONTRACTS.md` and are the single source of truth — this file orchestrates *how* to use them.

### Scope: ad-hoc Q&A, NOT the pre-plan research gate

This skill is the **multi-backend (gemini / codex / claude-internal) ad-hoc Q&A protocol** used opportunistically during `hspec-grill` and `hspec-audit` to answer a single open question with current external facts. Backend choice is user-driven via AskUserQuestion, and the output is consumed inline by the calling skill.

It is **NOT** the pre-plan research gate. The pre-plan gate is a separate, structurally distinct mechanism implemented in `plugins/engineering/skills/hspec-create-plan/SKILL.md` (see *"Step 1.5 — Research gate"*): it is **Codex-only**, runs deterministically before planning starts, and emits a fixed schema artifact that gates plan generation. If you are looking for that gate, read `hspec-create-plan/SKILL.md` — do not extend this skill to cover it.

### When to offer

Offer web-research only when the question requires information that the current session cannot answer. Heuristics:

- An open question requires **current external facts** (e.g., a third-party CLI flag, an API version, an SDK release date) that are not present in the codebase or conversation.
- The **user explicitly requests** a search (e.g., "pesquise", "olha lá fora", "busca na web").
- A finding mentions an **external system whose docs are not in context** (e.g., a new vendor SDK, a third-party service the repo doesn't ship), and the answer materially affects a decision.

Do **NOT** offer web-research for:

- Questions answerable from files already in the repository (use grep/read instead).
- Questions answerable from the current conversation history (re-read context first).
- Subjective preference questions (ask the user directly).

### Detecting available backends

At protocol entry, detect which CLIs are installed on PATH and assemble the backend list. Claude-internal is always available as a sentinel and must be last:

```bash
BACKENDS=()
command -v gemini >/dev/null 2>&1 && BACKENDS+=("gemini")
command -v codex  >/dev/null 2>&1 && BACKENDS+=("codex")
BACKENDS+=("claude")  # always available — internal sentinel
```

Order of preference is fixed: `gemini > codex > claude-internal` (decision 8 of FINDINGS). The first external CLI present becomes the **default** in the AskUserQuestion step. If neither `gemini` nor `codex` is detected, skip the AskUserQuestion entirely and proceed silently with `backend=claude`.

### AskUserQuestion template

When at least one external CLI is detected, render the following pt-BR prompt verbatim. Options are built dynamically from the `BACKENDS` array — the first external CLI is the default; `Claude interno` is always present as the last option:

```text
Header: Qual backend de pesquisa usar para esta pergunta?

Options (constructed dynamically):
  1. Gemini CLI         (default if "gemini" ∈ BACKENDS)
  2. Codex CLI          (default if "gemini" ∉ BACKENDS and "codex" ∈ BACKENDS)
  3. Claude interno (busca na propria sessao)   ← sempre presente, última opção
```

Concrete pt-BR rendering when both `gemini` and `codex` are available:

> **Qual backend de pesquisa usar para esta pergunta?**
> - Gemini CLI (recomendado)
> - Codex CLI
> - Claude interno (busca na propria sessao)

Default selection is the **first external CLI available** in preference order (decision 8 + decision 2). If neither external CLI is detected, do NOT prompt — silently invoke with `backend=claude`.

### Assembling the briefing JSON

Once the backend is chosen, build the briefing file at:

```
.hspec/tasks/<slug>/research/_briefing-<UTC-timestamp>.json
```

The five keys are defined in `./CONTRACTS.md` and are all required: `question`, `sub_questions`, `context`, `success_criteria`, `output_schema`. The value of `output_schema` MUST be a **literal verbatim copy** of the fixed schema text from CONTRACTS.md (the block under "Texto canônico do schema"). Do not paraphrase, do not derive it dynamically — paste the canonical block as a string.

Inline example briefing:

```json
{
  "question": "Quais flags do Gemini CLI permitem desabilitar telemetria em runs não-interativos?",
  "sub_questions": [
    "Existe variável de ambiente equivalente?",
    "Há diferença entre modo --json e modo padrão?"
  ],
  "context": "Estamos integrando o Gemini CLI como backend de pesquisa em CI. Já descartamos usar API direta (decisão 2 do FINDINGS). Precisamos garantir que telemetria opcional não seja enviada em runs automatizados.",
  "success_criteria": [
    "Listar nome exato da flag e/ou env var",
    "Citar versão do CLI em que se aplica",
    "Incluir link para documentação oficial"
  ],
  "output_schema": "The response MUST be a single JSON object with exactly these top-level keys:\n\n- \"summary\": string. Short synthesis of the answer.\n- \"findings\": array. Each element is an object with exactly two keys:\n    - \"claim\": string. An atomic factual claim.\n    - \"source\": string. A URL or verifiable citation supporting the claim.\n- \"confidence\": string. One of \"high\", \"medium\", \"low\".\n- \"gaps\": array of strings. Each string describes a sub-question or aspect that was NOT answered.\n\nNo additional top-level keys. No prose outside the JSON object. No markdown fences around the JSON."
}
```

The `<UTC-timestamp>` in the filename is `date -u +%Y%m%dT%H%M%SZ` so artifacts sort lexically.

### Invoking `hspec research dispatch`

Run the dispatcher with two positional arguments — chosen backend and absolute path to the briefing file:

```bash
path=$(hspec research dispatch "$backend" "$briefing_path")
```

Stdout contract: on success the script prints **a single line** containing the **absolute path** to the persisted artifact under `.hspec/tasks/<slug>/research/`. Extension semantics:

- `.json` — the backend produced output that **passed schema validation** (T-04). This is the happy path.
- `.md` — Markdown fallback persisted **after a double schema miss** (T-04/T-05). The agent should treat this as best-effort prose and tell the user the structured contract was not met.

The artifact basename (filename minus extension) is what gets linked from `decisions.json` (see "Linking from decisions.json" below).

### Handling failure

If ``hspec research dispatch`` exits non-zero, the script writes a backend-specific diagnostic message (decision 7; scripts emit en-US per [LANGUAGE-POLICY.md](../../LANGUAGE-POLICY.md)). Capture that output and surface a translated version to the user via a **second** AskUserQuestion authored in pt-BR — do **not** silently retry with another external CLI:

> **`<backend>` falhou: `<stderr>`. Como prosseguir?**
> - Tentar com Claude interno
> - Cancelar busca

On `Tentar com Claude interno`, re-invoke the dispatcher with `backend=claude` and the same `$briefing_path`. On `Cancelar busca`, abort the research step and return control to the consumer skill with no artifact.

### Surfacing the result to the user

After the dispatcher returns a path, read the persisted JSON and surface **only** the `summary` and `gaps` fields to the conversation, in pt-BR. Example phrasing:

> **Resumo:** \<summary\>
> **Lacunas:** \<bullet list of gaps, if any\>
> Artefato completo em: `<path>`

Do **NOT** dump the full file (findings array, sources, raw prose) into the conversation. The artifact lives on disk and is referenced by basename from decisions; bloating the conversation with the full payload defeats the point of offloading research.

If the artifact is a `.md` fallback, present its first paragraph (or up to ~10 lines) and flag explicitly that the schema contract was not met.

### Linking from decisions.json

When a research result feeds a decision the consumer skill is about to lock, attach the link via `hspec decision add`:

```bash
hspec decision add \
  --id <decision-id> \
  --title "<decision title>" \
  --rationale "<rationale>" \
  --links "research:<basename-without-ext>"
```

The `<basename-without-ext>` is the filename of the persisted artifact under `.hspec/tasks/<slug>/research/`, minus its extension. Example: if the dispatcher returned `.hspec/tasks/2026-05-17-foo/research/result-20260517T143012Z.json`, link with `research:result-20260517T143012Z`.

This is what lets `hspec-audit` reconstruct the **decision → research artifact** chain end-to-end (decision 9). Always link when a research run materially shaped a locked decision; skip the link only if the run was exploratory and discarded.
