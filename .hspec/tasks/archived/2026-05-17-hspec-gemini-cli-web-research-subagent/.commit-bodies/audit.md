# audit: 2026-05-17-hspec-gemini-cli-web-research-subagent

## Outcome
Task delivered as specified. The hspec web-research capability ships as a single bash dispatcher with three backends (gemini, codex, claude-internal sentinel), a fixed JSON output schema with 1-retry + Markdown fallback, persistence under `.hspec/tasks/<slug>/research/`, a shared protocol skill at `plugins/engineering/skills/web-research/`, and cross-references from the three consumer skills (hspec-grill, hspec-create-plan, hspec-audit). Verifier reported `severity: none` on all 8 plan tasks. No notable gaps against TASK.md or the 11 grill decisions.

## Decisions revisited
- #1 (hybrid AskUserQuestion trigger): still-valid — surface lives in shared skill SKILL.md §3.
- #2 (dynamic backend menu via `command -v`): still-valid — enforcement is at consumer-skill layer; flagged as chain seam in AUDIT.md §5.
- #3 (fixed JSON schema + 1 retry + Markdown fallback): still-valid — implemented in `research-dispatch.sh` with `--strict` opt-out for tests.
- #4 (curated briefing with output_schema embedded literally): still-valid — codified in `CONTRACTS.md`.
- #5 (1M-context models, IDs pinned at impl-time): still-valid — `GEMINI_MODEL_ID`/`CODEX_MODEL_ID` constants with refresh comments.
- #6 (transversal capability): still-valid — three consumer skills reference the shared skill.
- #7 (no cascade between external CLIs): still-valid — only claude-internal sentinel as fallback.
- #8 (default order `gemini > codex > claude-internal`, hardcoded): still-valid — no persisted config introduced.
- #9 (persist to `research/` + `links: "research:<basename>"` in decisions.json): still-valid — path layout matches spec.
- #10 (scripts only, no subagent layer): still-valid.
- #11 (shared skill referenced by consumers): still-valid — 6-line subsection in each of the three consumer SKILL.md files.

## Verification trail
- plan task T-01: PASS — `research-dispatch.sh` skeleton with strict mode, argv parsing, briefing validation, pt-BR stderr.
- plan task T-02: PASS — `CONTRACTS.md` documents briefing input and fixed output schema with worked examples.
- plan task T-03: PASS — `invoke_gemini`/`invoke_codex`/`invoke_claude` implemented; model ID constants present; no inter-CLI cascade.
- plan task T-04: PASS — `validate_schema` + 1 retry + Markdown fallback + `--strict` flag.
- plan task T-05: PASS — persistence under `<task_dir>/research/`, UTC timestamp + slug filename, absolute path echoed on last stdout line.
- plan task T-06: PASS — six-scenario test harness with PATH-stubbed CLIs; host-independent.
- plan task T-07: PASS — eight-section `web-research/SKILL.md` covering all required headers.
- plan task T-08: PASS — `### External web research` subsection added to each of the three consumer SKILL.md files.

## Follow-ups (optional)
- Centralize the "no external CLI → skip the menu" detection in a shared helper so the rule does not depend on each consumer skill re-implementing it correctly.
- Harden executor worktree isolation (path-safety contract; loud failure on `git worktree remove` when locked) — observed friction is documented in IMPLEMENTATION.md.
- Consider a hash-based cache on `research/` artifacts if real usage shows repeated identical briefings.
