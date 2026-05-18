# TRIGGER-SURFACE.md

## Purpose

The `description:` frontmatter field of every skill is the recall+precision **trigger surface** the orchestrator reads to decide whether to load that skill. Anthropic's own guidance on agent skills is explicit: the description is where matching happens, not the body. Treat it as four named parts — WHAT, WHEN, Positive triggers, Negative triggers — and tune each part on its own merits. Anything that does not advance one of those four parts is wasted budget.

## The four parts of a description

Every skill description in `plugins/engineering/skills/*/SKILL.md` MUST cover the four parts below, in this order, in a single paragraph (no headings inside the frontmatter).

- **WHAT** — one short clause naming the artifact the skill produces or the state-change it performs. Examples: "produces AUDIT.md and DEBRIEFING.md", "renames the task folder to `<TICKET>-<slug>`", "opens a pull request from the hspec task". Do NOT bundle implementation detail here (no subagent names, no script paths, no library names). The reader only needs to know the externally visible outcome.

- **WHEN** — an explicit precondition or trigger state. The canonical shape is "Use when an hspec task is in `'<status>'` state and …" or "Use when no active task exists in `.hspec/state.json` and …". WHEN must be falsifiable: if a sibling skill could also plausibly match the user's request, WHEN is the field that disambiguates.

- **Positive triggers** — concrete user phrases or contexts that SHOULD fire this skill. List them in pt-BR AND en-US — the user mixes both languages mid-sentence ("abrir PR", "open a pull request", "mandar pra review"). Phrase them as the user would actually type them, not as a topic taxonomy. Aim for 3–6 short examples.

- **Negative triggers** — concrete user phrases or contexts that should NOT fire this skill, naming the next-most-similar skill that WOULD fire instead. This is the **"negate the sibling" rule** — every skill names the closest skill it is not. Without this part the orchestrator over-triggers on overlapping vocabulary (e.g., "review" matching three different skills).

## Length budget

The same budget rules in `plugins/engineering/shared/CONTEXT-BUDGET.md` apply here, scoped to a single skill description:

- **Alarm at 400 chars.** Above this, audit whether all four parts are still pulling weight or whether one part has grown a parenthetical.
- **Hard cap at 600 chars.** Above this, the skill MUST be rewritten — either compress a part or split the skill in two. The 600-char hard cap is non-negotiable; see `CONTEXT-BUDGET.md` for the rationale (line-budget propagation into the orchestrator's match prompt).

Character count is measured on the raw description string only, excluding the surrounding frontmatter keys and quotes.

## Anti-patterns

The following descriptions are known to misfire and MUST be rewritten when found:

- **"Use when …" with no WHEN clause.** Example: "Use when you want to ship the task." Missing state precondition — over-triggers on any "ship" mention.
- **WHAT bundled with implementation detail.** Example: "Runs the codex-research subagent against the briefing-builder pipeline to produce RESEARCH.md." The reader does not need to know about subagents; they need to know "produces RESEARCH.md".
- **Positive triggers all in one language.** Example: only listing "open PR", "create pull request" without "abrir PR" / "mandar pra review". The user codeswitches; descriptions must too.
- **No negative trigger at all.** Over-trigger risk: the skill fires on any vocabulary the WHAT clause happens to share with siblings.
- **Length over 600 chars.** Past the hard cap, the orchestrator's match prompt loses signal density.

## Rewrite procedure

When auditing or rewriting a description, follow these three steps in order:

1. **Read the current description and identify missing parts of the four.** Write down which of WHAT / WHEN / Positive triggers / Negative triggers is absent, weak, or bundled into another part. If three of the four are missing, the description is effectively unscored — rewrite from scratch rather than patching.
2. **Draft a replacement, building the four parts in order.** WHAT-clause first (one short clause, no implementation detail), then WHEN (explicit precondition citing state or absence of state), then Positive triggers (3–6 phrases, bilingual when applicable), then Negative triggers (1–2 phrases naming the closest sibling skill).
3. **Validate against the length budget and the four-signal rubric in `CONTEXT-BUDGET.md`.** Count characters — alarm at 400, hard cap at 600. Then re-read the description from the orchestrator's perspective and check for over-trigger (does it fire on requests that belong to a sibling?) and under-trigger (does it fail to fire on requests the WHAT clause clearly covers?).

## Worked example

Below is the existing `hspec-nuke` description and a rewritten version that covers all four parts within the length budget.

**Before** (current `plugins/engineering/skills/hspec-nuke/SKILL.md`):

```
Use when an active hspec task must be destructively removed before implementation lands — wipes `.hspec/tasks/<slug>/`, clears `active_task`, and records a single dedicated commit. Refuses on later statuses (implementing/implemented/auditing/audited/shipped) and prompts pt-BR confirmation with Cancelar as default. Para abortar tarefas em fase inicial sem deixar resíduo no disco.
```

Parts present: WHAT (wipes task dir, clears active_task), WHEN (active task in early status). Parts missing: explicit positive triggers, negative trigger naming the sibling (`hspec-archive`).

**After** (rewritten):

```
Use when an active hspec task in 'initialized' or 'grilled' state must be destructively removed before implementation lands — wipes `.hspec/tasks/<slug>/`, clears `active_task`, records a single dedicated commit. Refuses on 'implementing' and later. Positive triggers: "nuke this task", "apagar essa task", "start over from scratch", "descartar a task atual". Negative trigger: if the task is in 'audited' or 'shipped' and the user wants to close it cleanly, use `hspec-archive` instead.
```

All four parts present, within the 600-char hard cap, sibling skill (`hspec-archive`) explicitly named as the negative trigger.

Provenance: derived from F-EXT-06 of audit at docs/hspec/audits/2026-05-17-context-engineering.md.
