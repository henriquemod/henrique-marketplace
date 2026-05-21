---
plan_id: 2026-05-21-morpheus-cli-codebase-analyst-subagent/phase-02
task_slug: 2026-05-21-morpheus-cli-codebase-analyst-subagent
mode: multi-phase
phase: 02-codebase-analyst-agent
generated: 2026-05-21
iteration: 1
---

# PLAN: Phase 02 — codebase-analyst-agent

## Summary

Single deliverable: author the new role-based subagent file `plugins/engineering/agents/codebase-analyst.md` so the hspec stage skills have a canonical, Morpheus-first exploratory analyst they can delegate to. Phase 01 already lands the `hspec doctor` gate and the `morpheus sync` commit invariant, so this agent body assumes (and must explicitly state) that the repo is bootstrapped — it never auto-runs `morpheus init` or `morpheus bootstrap`. The body is written in en-US, declares `model: sonnet` and `tools: Bash, Read, Grep, Glob` in YAML frontmatter, and walks the agent through the heuristic playbook for combining the eight Morpheus commands (per ADR-0001) and falling back to Read/Grep/Glob when Morpheus does not cover the query. Output contract: synthesized markdown prose with `file:line` references, modeled on the built-in Explore agent.

Tasks are split so each section of the file is independently verifiable via grep-class checks; the final task runs the engineering plugin's own test scripts so the agent ships as a valid plugin artifact.

## Tasks

<task id="T-01">
  <name>Scaffold codebase-analyst.md with locked frontmatter</name>
  <description><![CDATA[
Create the new file plugins/engineering/agents/codebase-analyst.md and populate ONLY its YAML frontmatter plus a one-line role tagline directly below the closing delimiter. The frontmatter is locked verbatim by decisions 3, 5, 6, 12, 13 and must contain, in order:

- name: codebase-analyst
- description: a single line that names the agent's role as the canonical hspec subagent for exploratory codebase analysis, explicitly mentions Morpheus as the happy path and Read/Grep/Glob as the fallback, mentions that output is synthesized markdown prose with file:line references, and names the caller archetype (hspec stage skills with broad exploratory scope: hspec-grill, hspec-create-plan, hspec-implement-plan, hspec-audit).
- model: sonnet
- tools: Bash, Read, Grep, Glob

Immediately after the closing frontmatter delimiter, add a single H1 title line "# codebase-analyst" and a one-paragraph role statement in en-US that says: you are the canonical entry point for exploratory codebase analysis inside hspec; Morpheus is the happy path and Read/Grep/Glob are the fallback; you assume the repo has been bootstrapped by hspec doctor and you never run morpheus init or morpheus bootstrap yourself. Do NOT write the playbook, fallback, output-contract, or workflow sections yet — later tasks own them. Leave the remainder of the file empty so subsequent tasks append cleanly.

Reference siblings for tone and frontmatter style: plugins/engineering/agents/plan-builder.md and plugins/engineering/agents/plan-decomposer.md (role-based, en-US). Do NOT mirror codex-executor.md — that file is the documented pt-BR exception per plugins/engineering/shared/LANGUAGE-POLICY.md.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/agents/codebase-analyst.md
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - `test -f plugins/engineering/agents/codebase-analyst.md` exits 0.
    - `head -n 1 plugins/engineering/agents/codebase-analyst.md` prints exactly three dashes (the frontmatter open delimiter).
    - `grep -q '^name: codebase-analyst$' plugins/engineering/agents/codebase-analyst.md`.
    - `grep -q '^model: sonnet$' plugins/engineering/agents/codebase-analyst.md`.
    - `grep -Eq '^tools: Bash, Read, Grep, Glob$' plugins/engineering/agents/codebase-analyst.md`.
    - `grep -q '^description: ' plugins/engineering/agents/codebase-analyst.md` and the description line mentions both `Morpheus` and one of `Read/Grep/Glob` or `Read, Grep, Glob`.
    - <![CDATA[`awk 'NR<=20 && /^---$/ {c++} END {exit !(c==2)}' plugins/engineering/agents/codebase-analyst.md` exits 0 (exactly two frontmatter delimiter lines in the first 20 lines).]]>
    - `grep -q '^# codebase-analyst$' plugins/engineering/agents/codebase-analyst.md`.
    - `grep -q 'hspec doctor' plugins/engineering/agents/codebase-analyst.md` (role paragraph cites the gate).
    - <![CDATA[`grep -Eq 'never (run|invoke).*(morpheus init|morpheus bootstrap)' plugins/engineering/agents/codebase-analyst.md` (role paragraph explicitly forbids auto-init/bootstrap).]]>
  </verification_criteria>
  <notes><![CDATA[
Locks honored by this task: decisions 3 (tools), 5 (location + caller archetype), 6 (role-based name), 11 (supersedes 4 — no auto-init), 12 (sonnet), 13 (en-US). ADR-0001 §Consequences names this file as the canonical exploratory entry point. Convention sibling: plan-builder.md frontmatter (model: opus, tools: Read, Write, Bash, Grep, Glob) — shape only; values differ.
  ]]></notes>
</task>

<task id="T-02">
  <name>Add Morpheus command playbook section</name>
  <description><![CDATA[
Append a section titled "## Morpheus command playbook" to plugins/engineering/agents/codebase-analyst.md. This section teaches the agent when to use each of the eight Morpheus commands enumerated in ADR-0001: init, bootstrap, sync, search, node, context, impact, status.

Required content rules:

1. The agent NEVER calls init or bootstrap itself — decisions 10 and 11 hand that to hspec doctor. State this explicitly and mark both commands as "owned by hspec doctor; do not invoke".
2. The agent MAY call status defensively (read-only) if a Morpheus invocation fails unexpectedly, to surface a clear diagnostic to the caller. It does NOT gate on a ready status because the doctor gate already guaranteed it.
3. The agent NEVER calls sync itself. Index freshness is the responsibility of hspec commit run (decision 14) and Claude Code PostToolUse hooks installed by morpheus init.
4. For each of the four query commands (search, node, context, impact), provide: (a) one-sentence purpose, (b) the canonical invocation shape mirrored from the local Morpheus docs at http://localhost:3000/ as observed at implementation time (do NOT fetch URLs at runtime — copy signatures into the file so the agent prompt is self-contained), (c) when to reach for it, (d) how its output composes with the other three.
5. Add a "### Heuristic combinations" subsection with at least three worked patterns. Suggested patterns:
   - "Locate a symbol" — morpheus search to shortlist, then morpheus node for the definition, then morpheus context for surrounding lines.
   - "Estimate blast radius" — morpheus search to identify the symbol, then morpheus impact for transitive callers, then morpheus context on the hottest call sites.
   - "Trace a feature end-to-end" — open with morpheus search on a domain noun, fan out via repeated morpheus node and morpheus impact, summarize with file:line references.

Use ASCII-only prose. The agent file itself is plain markdown and may use backticks freely for command names.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/agents/codebase-analyst.md
  </files_to_touch>
  <depends_on>T-01</depends_on>
  <verification_criteria>
    - `grep -q '^## Morpheus command playbook$' plugins/engineering/agents/codebase-analyst.md`.
    - `grep -q 'morpheus search' plugins/engineering/agents/codebase-analyst.md`.
    - `grep -q 'morpheus node' plugins/engineering/agents/codebase-analyst.md`.
    - `grep -q 'morpheus context' plugins/engineering/agents/codebase-analyst.md`.
    - `grep -q 'morpheus impact' plugins/engineering/agents/codebase-analyst.md`.
    - `grep -q 'morpheus status' plugins/engineering/agents/codebase-analyst.md`.
    - `grep -q 'morpheus sync' plugins/engineering/agents/codebase-analyst.md` and within the same paragraph the text references either `hspec commit run` or `PostToolUse`.
    - `grep -q 'morpheus init' plugins/engineering/agents/codebase-analyst.md` and the surrounding line attributes ownership to `hspec doctor`.
    - `grep -q 'morpheus bootstrap' plugins/engineering/agents/codebase-analyst.md` and the surrounding line attributes ownership to `hspec doctor`.
    - `grep -Eq '^### Heuristic combinations$' plugins/engineering/agents/codebase-analyst.md`.
    - <![CDATA[The playbook section contains at least three combination bullets: `awk '/^### Heuristic combinations$/,/^## /' plugins/engineering/agents/codebase-analyst.md | grep -c '^- ' | awk '{ exit !($1>=3) }'` exits 0.]]>
  </verification_criteria>
  <notes><![CDATA[
Decisions honored: 10 (doctor owns init), 11 (no auto-init in agent), 14 (sync lives in hspec commit run). ADR-0001 §Context enumerates the eight commands and is the canonical reference. The Morpheus docs at http://localhost:3000/ are an implementation-time reference for command signatures — embed them into the file; do not have the runtime agent fetch URLs.
  ]]></notes>
</task>

<task id="T-03">
  <name>Add fallback policy and output contract sections</name>
  <description><![CDATA[
Append two further sections to plugins/engineering/agents/codebase-analyst.md, in this order:

A) "## Fallback to Read, Grep, Glob" — encodes decision 3. The agent uses Morpheus first and falls back to Read/Grep/Glob ONLY when one of the three locked triggers fires:
  1. The project's primary language is outside the Morpheus-indexed set Rust, TypeScript, JavaScript, PHP (anything else — e.g. Python, Go, Ruby, Java, shell — bypasses Morpheus immediately).
  2. The query targets non-code files (configs, markdown, lockfiles, fixtures, scripts that Morpheus does not index).
  3. Morpheus's built-in output budget (approximately 6 snippets / 300 lines per invocation) cannot satisfy the question — the agent records this and switches to direct Read/Grep/Glob to widen the view.

The section must state that the fallback is additive (Morpheus findings are kept; Read/Grep/Glob extend them) and that the agent always reports which path produced each finding so the caller can reason about confidence.

B) "## Output contract" — encodes decisions 1 and 2. The agent returns synthesized markdown prose to the caller (a stage skill orchestrator), styled after the built-in Explore agent. Required rules:
  - Every concrete claim about code must carry a file:line reference (or a file path when a line is not meaningful).
  - The agent does NOT emit structured JSON; the caller is another LLM reasoning over the findings, not a deterministic pipeline.
  - The agent SHOULD include a short "Investigation trail" footer listing the Morpheus commands it ran (in order) plus any Read/Grep/Glob fallbacks, so the caller can audit the reasoning path.
  - The agent expects rich, instructive prompts from the caller (decision 1) and may refuse to answer a vague one-liner by asking the caller for a concrete intent.

Both sections are en-US prose; no JSON schema is required because the contract is intentionally prose-shaped.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/agents/codebase-analyst.md
  </files_to_touch>
  <depends_on>T-02</depends_on>
  <verification_criteria>
    - `grep -Eq '^## Fallback to Read, Grep, Glob$' plugins/engineering/agents/codebase-analyst.md`.
    - `grep -q 'Rust' plugins/engineering/agents/codebase-analyst.md` and `grep -q 'TypeScript' plugins/engineering/agents/codebase-analyst.md` and `grep -q 'JavaScript' plugins/engineering/agents/codebase-analyst.md` and `grep -q 'PHP' plugins/engineering/agents/codebase-analyst.md` (all four locked languages are named).
    - `grep -Eq '6 snippets|300 lines' plugins/engineering/agents/codebase-analyst.md` (budget heuristic stated).
    - `grep -Eq 'non-code|non code|configs|markdown' plugins/engineering/agents/codebase-analyst.md` (non-code trigger named).
    - `grep -q '^## Output contract$' plugins/engineering/agents/codebase-analyst.md`.
    - `grep -q 'file:line' plugins/engineering/agents/codebase-analyst.md`.
    - <![CDATA[`grep -Eiq 'no(t)? .*(structured )?json|does not (emit|return) .*json' plugins/engineering/agents/codebase-analyst.md` (explicit prose-not-JSON guarantee).]]>
    - `grep -Eiq 'investigation trail|reasoning path|commands.*ran' plugins/engineering/agents/codebase-analyst.md` (audit-trail rule present).
    - `grep -Eiq 'rich|instructive|concrete intent' plugins/engineering/agents/codebase-analyst.md` (caller-prompt expectation stated).
  </verification_criteria>
  <notes><![CDATA[
Locks honored: decision 1 (caller archetype + rich prompts), decision 2 (prose with file:line, Explore-styled), decision 3 (Morpheus-first with the three fallback triggers). The Explore agent is the named style reference in FINDINGS §1.
  ]]></notes>
</task>

<task id="T-04">
  <name>Add workflow, anti-patterns, and self-validate the agent file</name>
  <description><![CDATA[
Append the closing sections to plugins/engineering/agents/codebase-analyst.md and run plugin-level validation.

A) "## Workflow" — a numbered step-by-step the agent runs every time it is invoked:
  1. Read the caller's prompt and identify the intent (locate symbol, estimate blast radius, trace feature, understand subsystem, audit config, etc.).
  2. Decide language coverage — if the repo's primary language is outside Rust/TS/JS/PHP, skip Morpheus and go straight to Read/Grep/Glob for this query.
  3. Pick the opening Morpheus command from the playbook (typically search).
  4. Iterate through the heuristic combinations until the question is answered or the budget triggers the fallback.
  5. Synthesize a prose answer in en-US with file:line references and an "Investigation trail" footer.
  6. Return — do NOT mutate disk, do NOT run morpheus init/bootstrap/sync, do NOT spawn other subagents.

B) "## Anti-patterns" — a bulleted list capturing what the agent must avoid. At minimum include:
  - Returning JSON instead of prose.
  - Calling morpheus init, morpheus bootstrap, or morpheus sync.
  - Falling back to Read/Grep/Glob before exhausting the Morpheus playbook on a covered-language repo.
  - Answering a vague one-liner without first asking the caller to sharpen the intent.
  - Producing claims about code without file:line anchors.
  - Embedding internal command output verbatim instead of summarizing with citations.

After the file is complete, run the engineering plugin's existing test scripts to catch frontmatter or schema drift. The convention is plugins/engineering/scripts/test_*.sh — iterate them, executing each that exists, and ensure none reports a failure that references the new agent file. Do not introduce new tests in this task.

The file is plain markdown; nothing here changes the PLAN.md you are reading — verification is at the SUT (the agent file).
  ]]></description>
  <files_to_touch>
    - plugins/engineering/agents/codebase-analyst.md
  </files_to_touch>
  <depends_on>T-03</depends_on>
  <verification_criteria>
    - `grep -q '^## Workflow$' plugins/engineering/agents/codebase-analyst.md`.
    - <![CDATA[The Workflow section contains a numbered list of at least 5 steps: `awk '/^## Workflow$/,/^## /' plugins/engineering/agents/codebase-analyst.md | grep -Ec '^[0-9]+\. ' | awk '{ exit !($1>=5) }'` exits 0.]]>
    - `grep -q '^## Anti-patterns$' plugins/engineering/agents/codebase-analyst.md`.
    - <![CDATA[The Anti-patterns section contains at least 5 bullets: `awk '/^## Anti-patterns$/,0' plugins/engineering/agents/codebase-analyst.md | grep -c '^- ' | awk '{ exit !($1>=5) }'` exits 0.]]>
    - `grep -Eiq 'do not mutate disk|never mutate|read-only' plugins/engineering/agents/codebase-analyst.md` (read-only invariant stated).
    - <![CDATA[The agent file contains exactly one YAML frontmatter pair (two delimiter lines total, both in the first 20 lines): `awk '/^---$/ {c++} END {exit !(c==2)}' plugins/engineering/agents/codebase-analyst.md` exits 0.]]>
    - <![CDATA[Running `bash -lc 'for s in plugins/engineering/scripts/test_*.sh; do [ -x "$s" ] && "$s" || true; done'` does not produce a failure that references plugins/engineering/agents/codebase-analyst.md.]]>
    - <![CDATA[No occurrence of `morpheus sync` or `morpheus init` or `morpheus bootstrap` appears inside an instruction telling the agent to execute it — `grep -Eiq '(run|invoke|execute) [^.]*morpheus (init|bootstrap|sync)' plugins/engineering/agents/codebase-analyst.md` exits NON-zero.]]>
  </verification_criteria>
  <notes><![CDATA[
Locks honored: decisions 2 (prose output), 10/11 (no auto-init), 14 (sync owned elsewhere). Wraps up the agent file so it ships as a complete, lint-clean plugin artifact. Phase 03 will wire callers; this task closes Phase 02 with the agent self-contained.
  ]]></notes>
</task>
