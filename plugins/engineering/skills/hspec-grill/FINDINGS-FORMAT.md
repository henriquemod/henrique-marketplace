# Findings Format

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

## 2. Out of scope (for this task)

<Bullets. Things actively considered during the grill and rejected
*for this task* — distinct from architectural rejections (those are ADRs).
Each bullet: what was rejected, why it's out of scope here.
Helps the planner not silently include them.>

- ...

## 3. Open for planner

<Bullets. Questions the grill deliberately did NOT resolve because
they are implementation-level details that depend on code reading
the planner should do. Each bullet states the question and any
constraints already locked.>

- ...

## 4. Suggested entry points

<Bullets. Files/modules/symbols the grill already touched or
identified as relevant. Helps the planner avoid duplicating
discovery work. Format: `path/to/file:purpose`.>

- `src/foo/bar.ts` — main implementation surface for X
- ...
```

## Hard rules

1. **All four sections must be present**, even if empty. If a section is empty, write a single italic line explaining why (`*Nada deliberadamente fora de escopo — todas alternativas viraram ADRs.*`).

2. **Narrative thread cites decision ids**, not paraphrases them. The decisions.json is the source of truth; the narrative is the connective tissue.

3. **Out-of-scope is not the same as future work.** "We're not doing X in this task" is out-of-scope. "We might do X in a future task" is also out-of-scope but only mention if it directly constrains the current task.

4. **Open-for-planner is bounded.** Each item must have at least one constraint from the grill that narrows the planner's choice space. Otherwise it's just "the planner figures it out" — which is the default and doesn't belong here.

5. **No new decisions in FINDINGS.md.** If a decision is real, it must have a corresponding entry in `decisions.json`. The grill agent must call `add-decision.sh` first, then reference the id in the narrative.

## Anti-patterns

- ❌ Restating each decision in prose ("Decision 1: …, Decision 2: …"). Use the narrative thread for the *connective story*; the points themselves live in JSON.
- ❌ Inventing entry points the agent never actually opened — the verifier later will catch this and it damages trust.
- ❌ Open-for-planner items that are really hidden ungrilled decisions. If it has a real alternative, it belongs in `decisions.json`.
