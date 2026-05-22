# Findings Format

> **Language:** Durable artifacts in this skill are authored in en-US per [LANGUAGE-POLICY.md](../../LANGUAGE-POLICY.md). pt-BR exceptions are listed there.

Canonical structure for `.hspec/tasks/<slug>/FINDINGS.md`. Written by `hspec-grill` at the moment the user selects "Concluir sessão" in the closing AskUserQuestion. Never written incrementally — it is the synthesis pass.

## Purpose

Bind the atomic decisions in `decisions.json` into a coherent picture that the next command (`hspec-create-plan`) can consume. Without `FINDINGS.md`, the planner has to reconstruct narrative from a flat list of JSON entries.

## Structure

```markdown
# FINDINGS: <task slug>

**Generated:** YYYY-MM-DD | **Grilled decisions:** N

## 1. Narrative thread

<2-5 short paragraphs binding the locked decisions into one approach.
Tells the story: "we decided X, which led to Y, which means Z."
Cite decision ids inline: "(see decision #3)".
This is the only place where the grill's *reasoning arc* lives —
decisions.json captures the points but not the line that connects them.>

## 2. Scope (resolved)

<This is the canonical post-grill scope for the task. `TASK.md` Scope In/Out
sub-bullets are rewritten by `hspec-grill` to a literal pointer line that
reads `_Resolved in FINDINGS.md §Scope._`, pointing here. Two required
sub-headings:>

**In:**

- <Bullet per item the planner will deliver in this task.>

**Out:**

- <Bullet per item explicitly deferred (next task, future milestone, or
  never). Distinct from `## 3. Out of scope (for this task)` below, which
  is reserved for alternatives considered and rejected during the grill;
  `## 2. Scope (resolved)` is the post-grill snapshot of what the planner
  is and is not on the hook for.>

## 3. Out of scope (for this task)

<Bullets. Things actively considered during the grill and rejected
*for this task* — distinct from architectural rejections (those are ADRs).
Each bullet: what was rejected, why it's out of scope here.
Helps the planner not silently include them.>

- ...

## 4. Open for planner

<Bullets. Questions the grill deliberately did NOT resolve because
they are implementation-level details that depend on code reading
the planner should do. Each bullet states the question and any
constraints already locked.>

- ...

### Needs external research

<Optional sub-section. Present only when the grill identified open
questions that require *external* facts (current API behavior, library
versions, vendor docs, ecosystem conventions) — i.e. things the
codebase and the conversation cannot answer. Each bullet is a concrete
question that will be sent **verbatim** as the briefing to the
research backend (Codex/Gemini). Optional nested bullets refine the
question into specific sub-questions.>

- Does the Codex CLI `--json` flag stream events incrementally or only emit a final envelope?
  - If incremental: what is the event schema?
  - If final-only: what is the typical latency for a 4k-token briefing?
- Latest stable version of `@anthropic-ai/sdk` and any breaking changes since 0.30.x?

## 5. Suggested entry points

<Bullets. Files/modules/symbols the grill already touched or
identified as relevant. Helps the planner avoid duplicating
discovery work. Format: `path/to/file:purpose`.>

- `src/foo/bar.ts` — main implementation surface for X
- ...
```

## Hard rules

1. **All five sections must be present**, even if empty. If a section is empty, write a single italic line explaining why (`*Nada deliberadamente fora de escopo — todas alternativas viraram ADRs.*`). The `## 2. Scope (resolved)` section is the canonical post-grill scope and is the target of the literal pointer line `_Resolved in FINDINGS.md §Scope._` that `hspec-grill` writes into `TASK.md`.

2. **Narrative thread cites decision ids**, not paraphrases them. The decisions.json is the source of truth; the narrative is the connective tissue.

3. **Out-of-scope is not the same as future work.** "We're not doing X in this task" is out-of-scope. "We might do X in a future task" is also out-of-scope but only mention if it directly constrains the current task.

4. **Open-for-planner is bounded.** Each item must have at least one constraint from the grill that narrows the planner's choice space. Otherwise it's just "the planner figures it out" — which is the default and doesn't belong here.

5. **No new decisions in FINDINGS.md.** If a decision is real, it must have a corresponding entry in `decisions.json`. The grill agent must call ``hspec decision add`` first, then reference the id in the narrative.

6. **`### Needs external research` is optional and additive.** Absence of the sub-section — or its presence with no bullets — means no external research is needed, and downstream gates treat it as `not-needed`. Legacy FINDINGS files written before this sub-section existed remain fully valid; the format is backward-compatible.

7. **The sub-section content is the briefing.** Whatever bullets appear under `### Needs external research` are sent **literally, with no transformation, summarization, or rewriting** to the research backend. The grill must phrase each bullet as a self-contained question that a backend agent can act on without additional context from this document.

## Anti-patterns

- ❌ Restating each decision in prose ("Decision 1: …, Decision 2: …"). Use the narrative thread for the *connective story*; the points themselves live in JSON.
- ❌ Inventing entry points the agent never actually opened — the verifier later will catch this and it damages trust.
- ❌ Open-for-planner items that are really hidden ungrilled decisions. If it has a real alternative, it belongs in `decisions.json`.
