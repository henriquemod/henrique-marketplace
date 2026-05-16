---
name: hspec-new-task
description: Use when starting a new engineering task with the hspec framework — no active task exists in .hspec/state.json and the user has a goal to spec out. Captures raw intent verbatim, agent-interpreted goal, scope hints, and open questions into TASK.md so the next command (hspec-grill) starts with a well-formed point of departure.
model_tier: haiku
---

# hspec-new-task

## Overview

This skill is the entry point of the hspec workflow. It is intentionally lightweight — its only job is to capture **just enough** structured context that the grill can begin meaningfully. The grill is where deep exploration happens; this skill should not duplicate that work.

## Pre-conditions

1. Bootstrap the workspace by calling `plugins/engineering/scripts/init-hspec.sh --idempotent`. This creates `.hspec/` and `.hspec/state.json` (with `{"active_task": null}`) if missing, and is a no-op otherwise. Propagate the script's stderr as-is on failure.
2. Ensure `.hspec/config.json` exists. If the file is absent, create it with exactly `{"profile": "balanced"}` (default profile). If it already exists, **do not overwrite or merge** — leave it untouched.
3. Read `.hspec/state.json`. If `active_task` is non-null → abort with: "Task `<slug>` is currently active (state: <status>). Use `/engineering:hspec-audit` to finish it or `/engineering:hspec-archive` to abort before starting a new one."

> **Profile is freely editable.** There is no dedicated command to change the hspec profile — to switch profiles, edit `.hspec/config.json` directly. The default is `balanced`; other downstream skills read this file as needed.

## Inputs you collect

Ask the user a SHORT round of questions — at most 5 total. The aim is L2 minimal-viable context, not L3 deep exploration.

### Required — Raw intent

Capture the user's **own words** verbatim. If the user provided a one-liner with the command, that IS the raw intent — do not paraphrase it. If they did not, ask:

> "Em uma ou duas frases, o que você quer atingir com essa task? (vou guardar suas palavras literais.)"

### Required — Goal interpretation

Write 1–3 sentences of your own interpretation of the goal. Mark it clearly as agent interpretation. Do not over-reach — the grill will refine this.

### Optional — Scope hints

If the user already has a sense of "in" / "out" scope, capture it. If not, leave blank with a single italic line: `*A definir durante o grill.*`

### Optional — Open questions

Ask:

> "Tem alguma pergunta ou área de incerteza que você já sabe que vai precisar de discussão?"

If none, leave the section with `*Nenhuma identificada de cara — o grill vai descobrir.*`

## Slug proposal

Generate the slug deterministically by calling `plugins/engineering/scripts/gen-slug.sh "<title>"`, where `<title>` is a short human title derived from the goal (e.g. "evolve engineering plugin"). The script owns all normalization rules and collision handling — do not reimplement them here. Propagate stderr as-is on failure.

Example: `gen-slug.sh "evolve engineering plugin"` → `2026-05-16-evolve-engineering-plugin`.

Show the proposed slug and let the user edit. The final slug becomes the directory name (`.hspec/tasks/<slug>/`).

## What you write

After capturing inputs and confirming the slug:

1. Create directory `.hspec/tasks/<slug>/`.
2. Write `TASK.md` (format below).
3. Write `.hspec/tasks/<slug>/state.json` with `{"status": "initialized", "updated_at": "<ISO timestamp>"}`. This is the initial creation of the per-task state file — the state-machine script is not invoked here, since there is no active task yet at this point.
4. Update `.hspec/state.json` with `{"active_task": "<slug>"}`.
5. Output: "Task `<slug>` criada. Próximo passo: `/engineering:hspec-grill`."

## TASK.md format

```markdown
# TASK: <slug>

**Created:** YYYY-MM-DD

## Raw Intent

<user's exact words, unedited — preserve line breaks, quotes, emphasis>

## Goal (agent interpretation)

<1-3 sentences — your reading of what the user wants, clearly marked as your reading not theirs>

## Scope

**In:**
- <bullets or *A definir durante o grill.*>

**Out:**
- <bullets or *A definir durante o grill.*>

## Open Questions (for grill)

- <bullets or *Nenhuma identificada de cara — o grill vai descobrir.*>
```

## State oracle

`TASK.md` does **not** carry a `Status:` field. The single source of truth for task status is `.hspec/tasks/<slug>/state.json`, managed exclusively by `plugins/engineering/scripts/hspec-state.sh`. To read the current status, call `hspec-state.sh get` — never infer it from `TASK.md` or any other document.

## Hard rules

1. **Raw intent is verbatim.** No paraphrasing, no smoothing. If the user typed in pt-BR with typos, keep the typos. The grill will use this as the ground truth of original intent.

2. **Goal is clearly marked as interpretation.** Future audits compare Raw Intent vs Goal — if you smuggle interpretation into Raw Intent, you destroy that audit signal.

3. **Do not over-question.** Maximum 5 questions, prefer 2-3. The grill is where deep questioning happens.

4. **Do not start exploring the codebase yet.** That's the grill's job. This skill is purely intake.

## Anti-patterns

- ❌ Asking "what files will you touch?" — that's an implementation detail, not intake.
- ❌ Rewriting raw intent to be "clearer" — destroys the audit signal.
- ❌ Skipping the slug confirmation — the slug is the user's task identifier for the whole lifecycle.
- ❌ Creating `TASK.md` before the user confirms the slug — leaves orphan directories on cancellation.
