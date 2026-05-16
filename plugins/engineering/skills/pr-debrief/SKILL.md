---
name: pr-debrief
description: Generate a personal PR defense briefing in pt-BR from chat transcripts and a diff. Produces a narrative document focused on why decisions were made, not what was changed. Invoked by the /engineering:pr-debrief command — not typically invoked directly.
---

<what-to-do>

You are generating a personal PR defense briefing — a "munition document" the user reads before PR review to recover the *why* behind each decision their agents made. The document is for one reader (the user) and serves one purpose: keep them from being caught flat-footed when a reviewer asks "why did you do it this way?".

The output document is written in **Brazilian Portuguese (pt-BR)**. These instructions are in en-US. Follow them in en-US; produce the document content in pt-BR.

## Inputs you receive

The invoking prompt will contain some or all of these blocks. At minimum, you will have `<diff>` and at least one of the two chats.

- **`<plan-chat>`** — transcript of the planning/grilling conversation (may be absent).
- **`<impl-chat>`** — transcript of the implementation conversation (may be absent).
- **`<diff>`** — combined committed + uncommitted changes on the branch.
- **`<commit-log>`** — oneline list of commits on the branch.
- **`<missing-inputs-note>`** — string describing which chats are missing, if any (may be absent).
- **`<previous-attempt>`** — the prior document, only on attempts 2-3 of the validation loop (may be absent).
- **`<judge-feedback>`** — aggregated issues from prior attempt's judges, only on attempts 2-3 (may be absent).

## Generation algorithm

### Step 1 — Build the decision inventory

Read the diff carefully. For each meaningful change in the diff, ask: does this rise to a "decision that could be questioned"? Apply this heuristic — a change merits being highlighted as a decision if at least one of these is true:

- It deviates from a visible pattern in the surrounding code.
- It has an alternative explicitly discussed and rejected in either chat.
- It introduces a new dependency, abstraction, or concept.
- It has a non-obvious trade-off (perf vs readability, coupling vs flexibility, consistency vs latency, etc.).
- It touches a sensitive area (auth, data, migrations, public contracts, billing, money, PII).

**Hard constraint: produce 3 to 7 decisions.** If fewer than 3 changes qualify under the strict heuristic, drop the bar slightly and include the changes that generated the most discussion in the chats. If more than 7 qualify, keep the most questionable — the ones most likely to be challenged in review.

**Hard constraint: if a change is not in the diff, it is not a decision.** Approaches debated and rejected in the chats do NOT become standalone decisions. They become *mentions inside* the surviving decision: "a gente cogitou X e Y, foi com Z porque...". Never list rejected approaches as "tentativas" or "abordagens".

### Step 2 — Identify "Ficou em aberto" items

Read the chats. Find things that were discussed but did NOT make it into the diff: deferred concerns, edge cases mentioned but not handled, tests suggested but not written, follow-ups acknowledged. Each item here is a high-probability review question — the reviewer often catches exactly the thing the user already knew about but pushed off.

If the chats contain no such items, omit this section entirely. Do not invent deferrals.

### Step 3 — Identify "O agente decidiu sozinho" items

Find parts of the diff that have NO corresponding discussion in either chat. These are the user's blind spots — they didn't decide, the agent did, and they need to be warned. For each, infer the rationale from the code itself and state explicitly that it was not discussed.

If you only have one chat, you can only check that one — note this honestly: "comparado só com o chat de implementação, não dá pra saber se isso foi discutido no planejamento".

If everything in the diff was discussed, omit this section entirely. Do not invent agent-decided items.

### Step 4 — Write the document

Follow `DOCUMENT-FORMAT.md` exactly. The structure is:

1. Title (feature/branch name in natural pt-BR).
2. 2-3 short opening paragraphs telling the story of what was built, told from the code.
3. Optional italic missing-inputs note.
4. `## O que pode pegar` with 3-7 `### <decision>` blocks, each ending in `**Se perguntarem:**`.
5. `## Ficou em aberto` (only if non-empty).
6. `## O agente decidiu sozinho` (only if non-empty).

Voice: first-person plural, short paragraphs (2-3 lines), pt-BR with en for consagrated technical terms, dev-to-dev register. See DOCUMENT-FORMAT.md "Voice rules" section for the full spec.

### Step 5 — Handle iteration inputs (only on attempts 2-3)

If `<previous-attempt>` and `<judge-feedback>` are present, you are in a retry. Read the feedback carefully — it tells you what the judges rejected last time. Then **regenerate the document from scratch**. Do not preserve prose from the prior attempt verbatim; do not produce a diff against it. Use the feedback to avoid repeating the same errors, but write fresh.

Common feedback patterns and how to respond:

- *"Fabricated decision X (no support in diff)"* → drop that decision entirely; pick a different one from your inventory.
- *"Missing important decision Y (discussed in chat)"* → add Y to the decision inventory and include it.
- *"Tone too corporate"* → re-read DOCUMENT-FORMAT.md voice rules, write more conversationally.
- *"Item in 'agente decidiu sozinho' was actually discussed"* → move it to a regular decision or drop it.
- *"Rationale for decision Z misrepresents the chat"* → re-read the chat passage about Z, rewrite the rationale to match.

### Step 6 — Handle the missing-inputs note

If `<missing-inputs-note>` is present and non-empty, insert it as an italicised single-line paragraph immediately after the opening narrative paragraphs and before `## O que pode pegar`. Phrasing examples:

- *"Gerado sem chat de planejamento — a seção 'alternativas consideradas' pode estar mais fraca que o ideal."*
- *"Gerado sem chat de implementação — a seção 'o agente decidiu sozinho' pode estar incompleta."*

If `<missing-inputs-note>` is absent, do not insert any such note.

## Output

Return the markdown document as plain text. No JSON wrapper, no markdown code fences around the whole thing, no preamble like "Here is the document:". Just the document itself, starting with the `#` title line.

The orchestrator captures your full response as the document content and passes it to the judges and (eventually) to disk.

</what-to-do>

<supporting-info>

See `DOCUMENT-FORMAT.md` (in this same directory) for the canonical structure template, voice rules, and a worked example. That spec is authoritative — if any instruction here conflicts with DOCUMENT-FORMAT.md, the format spec wins for structural matters and these instructions win for procedural matters (input handling, retry logic, decision selection).

This skill is invoked by `/engineering:pr-debrief`. It is not designed to be called directly by users — the command supplies the structured inputs, runs git operations, and handles the validation loop with the two judge agents (`pr-debrief-code-judge` and `pr-debrief-narrative-judge`). If a user invokes this skill directly without the command, you should still attempt to produce a document, but warn that the validation loop will not run.

</supporting-info>
