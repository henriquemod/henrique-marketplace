### F-DW-01 — Architectural-ambiguity TODO in hspec-audit

- **Location:** `plugins/engineering/skills/hspec-audit/SKILL.md:269-273`
- **Type:** Outdated meta-commentary / known-bug note
- **Evidence:** `## Notes — known architectural ambiguity` section documents an unresolved question about phase 01 `commit-task.sh --slug` flag. It is author-to-author commentary, not operator instructions, yet ships in every load of the audit skill.
- **Impact:** Token cost on every audit invocation; no behavioral path consumes it; presence implies "still being figured out", undermining the skill's authority.
- **Recommendation:** **Remove** the section from `SKILL.md`. If the TODO is still live, relocate to a `.hspec/` issues backlog or to the canonical commit-task.sh tracker — not into a runtime skill.

### F-DW-02 — Bootstrap caveat in hspec-implement-plan

- **Location:** `plugins/engineering/skills/hspec-implement-plan/SKILL.md:8-15`
- **Type:** Historical meta-note about an already-completed bootstrap task
- **Evidence:** `## Bootstrap caveat` describes how the worktree bootstrap was once a chicken-and-egg problem. Bootstrap has shipped; the caveat now narrates archaeology that no operator action depends on.
- **Impact:** ~8 lines of dead context in the largest SKILL.md (576 lines).
- **Recommendation:** **Remove**. If preservation is desired for institutional memory, move to `.hspec/tasks/<bootstrap-task>/DEBRIEFING.md` (which is the canonical place for past-decision archaeology), not to the live executor skill.

### F-DW-03 — "Reversão da decisão #6" callout in hspec-implement-plan

- **Location:** `plugins/engineering/skills/hspec-implement-plan/SKILL.md:133-138`
- **Type:** Decision-history meta-commentary
- **Evidence:** Callout block narrating that an earlier decision (#6) was reversed. The current behavior is described elsewhere in the file; the callout only explains "why we are not doing the old thing".
- **Impact:** Dead context surviving every invocation; signals indecision to the LLM.
- **Recommendation:** **Remove**. Reversal rationale belongs in the originating task's DEBRIEFING.md or in an ADR — not as a permanent callout in the executor skill.

### F-DW-04 — "State oracle" defensive section in hspec-new-task

- **Location:** `plugins/engineering/skills/hspec-new-task/SKILL.md:251-253`
- **Type:** Defensive doc against a foot-gun that cannot occur
- **Evidence:** The section exists only to remind the reader that TASK.md has no `Status:` field. Nothing in the surrounding contract suggests one would expect such a field — pure preemptive warning.
- **Impact:** Three lines of "do not look for X" instruction in load context every intake.
- **Recommendation:** **Remove**. The warning protects against a misconception that the surrounding TASK.md schema definition already precludes.

### F-DW-05 — Recovery section in hspec-nuke

- **Location:** `plugins/engineering/skills/hspec-nuke/SKILL.md:48-56`
- **Type:** Recovery instructions only relevant post-destruction
- **Evidence:** The `Recovery` section is only ever consulted *after* the operator regrets nuking; yet it loads into context on every invocation, *before* the destructive action.
- **Impact:** 9 lines of context that, by construction, are read at the wrong time.
- **Recommendation:** **Relocate** to a companion file `RECOVERY.md` referenced only when the script detects post-nuke recovery is needed (or simply linked from the post-action stderr message).

### F-DW-06 — Failure-semantics section in hspec-open-ticket

- **Location:** `plugins/engineering/skills/hspec-open-ticket/SKILL.md:144-147`
- **Type:** Corner-case partial-failure recovery guidance
- **Evidence:** "Failure semantics" describes what to do if the API call succeeds but state-write fails. The case is rare; the instructions are dead 99% of invocations.
- **Impact:** Persistent load cost for a branch that almost never fires.
- **Recommendation:** **Relocate** to a companion `FAILURE-RECOVERY.md`, surfaced only when the script returns the corresponding non-zero exit code.

### F-DW-07 — Trigger-phrase bloat in hspec-pr-comments-review description

- **Location:** `plugins/engineering/skills/hspec-pr-comments-review/SKILL.md:3` (frontmatter `description`)
- **Type:** SEO-style trigger-phrase list in frontmatter
- **Evidence:** The frontmatter `description` runs ~600 chars enumerating trigger phrases ("corrigir comentários", "endereçar feedback", "tratar reviews", "rodar nova rodada de review", "passar pelo PR", …) intended to game skill auto-selection.
- **Impact:** Loaded into every skill-routing pass; far longer than peer skill descriptions.
- **Recommendation:** **Remove** the trigger-phrase bait. Keep one short canonical sentence (mirroring peer skills) and rely on routing logic, not keyword stuffing.

### F-DW-08 — Hard rule 8 in hspec-ship restating Step 10

- **Location:** `plugins/engineering/skills/hspec-ship/SKILL.md:140` (hard rule 8); cross-ref Step 10 sub-step 6 at `:99-103`
- **Type:** Defensive restatement of an instruction already in the step list
- **Evidence:** Hard rule 8 says "Jira suggestion is non-blocking". Step 10 sub-step 6 already encodes the same non-blocking behavior. Pure restatement.
- **Impact:** Redundant load; suggests the same rule must be enforced twice.
- **Recommendation:** **Remove** hard rule 8. The step-list location is the operational source of truth.

### F-DW-09 — Manual-invocation tolerance section in hspec-ui-research

- **Location:** `plugins/engineering/skills/hspec-ui-research/SKILL.md:101-103`
- **Type:** Edge-case note elevated to a top-level section
- **Evidence:** Three-line section titled "Tolerância a invocação manual" covers what happens if the gate is invoked with `required=false`. Top-level section weight for footnote-level content.
- **Impact:** Disproportionate prominence given to a rarely-hit branch.
- **Recommendation:** **Relocate** the content into the surrounding gating step as a parenthetical, or **remove** if the underlying script already no-ops gracefully (which it does per `check-gates.sh`).

### F-DW-10 — State-write-failure recovery section in hspec-update-ticket

- **Location:** `plugins/engineering/skills/hspec-update-ticket/SKILL.md:104-110` (Step 3.3 "Falha de state-write após POST bem-sucedido")
- **Type:** Corner-case partial-failure recovery
- **Evidence:** Sibling to F-DW-06: long recovery branch for a post-API state-write failure that is rare and already detectable from script exit codes.
- **Impact:** Persistent load for a branch almost never executed.
- **Recommendation:** **Relocate** to a companion `FAILURE-RECOVERY.md` referenced only on the corresponding error exit.

### F-DW-11 — Cascade-disclaimer gloss in web-research

- **Location:** `plugins/engineering/skills/web-research/SKILL.md:123`
- **Type:** Restatement of a rule already enforced 5 lines earlier
- **Evidence:** The "sem cascata automatica entre CLIs externas" gloss repeats a constraint already encoded in the failure-handling pseudocode immediately above. The pseudocode is normative; the gloss is decorative.
- **Impact:** One redundant line; pattern proliferates across siblings (also surfaces in hspec-research, hspec-create-plan, hspec-grill, hspec-audit per skills-coverage.md).
- **Recommendation:** **Remove** the gloss. Where the rule needs surfacing, a single canonical statement in `CONTRACTS.md` (already an established companion) suffices.

### F-DW-12 — Legacy worktree stages in hspec-state.sh

- **Location:** `plugins/engineering/scripts/hspec-state.sh:134-147` (enum) + `:151-153` (comment labeling them "legados … permissivos para retrocompatibilidade") + `:164-167` (permissive transitions)
- **Type:** Dead code path — explicitly labeled legacy
- **Evidence:** Stages `dispatched | executor-finished-verifier-pending | verifier-passed | verifier-flagged-minor | verifier-flagged-major` are flagged in-code as legacy with permissive any-stage transitions; canonical chain is `spawned → committed → rebased → merged → removed` (`:32-35`).
- **Impact:** Maintains two parallel state vocabularies; `hspec-implement-plan/SKILL.md:242-244` still documents the legacy chain as active (cross-references F-DI-* in axis D), perpetuating drift.
- **Recommendation:** **Remove** the legacy stages and their permissive transitions from `hspec-state.sh`, then purge the matching documentation in `hspec-implement-plan/SKILL.md`. If retrocompatibility is needed for in-flight tasks, gate behind a one-shot migration, not a permanent enum.

### F-DW-13 — `pr-review` stage in commit-task.sh without consumer

- **Location:** `plugins/engineering/scripts/commit-task.sh:148` (validator) — also listed in usage `:50` and error messages `:151, :156`
- **Type:** Unused enum value
- **Evidence:** Stage `pr-review` appears in the validator and usage block, but no SKILL.md (including `hspec-pr-comments-review`, the only plausible consumer) invokes `commit-task.sh --stage=pr-review`. Per scripts-coverage.md §2 axis C: "Either the stage was added speculatively or the skill stopped using it."
- **Impact:** Dead branch in the central commit gateway; expands the surface area new contributors must learn.
- **Recommendation:** **Remove** the `pr-review` stage from the validator and surrounding strings unless a consumer is wired up in the same PR.

### F-DW-14 — `_emit_stub` and `vault_adr_path` in grill_vault.py

- **Location:** `plugins/engineering/scripts/grill_vault.py:137-147` (`_emit_stub` + docstring "Real behavior … lands in P2-T-02/03/04" at `:23-25, :141`); `:92-94` (`vault_adr_path`)
- **Type:** Dead helpers — scaffolding never wired up; one helper superseded by inline construction
- **Evidence:** Every real subcommand handler is implemented; no subparser routes to `_emit_stub`. `vault_adr_path` is defined but never called — the actual path is built inline at `_vault_adr_dir` + filename concat (`:535`).
- **Impact:** Dead code paths in a 672-line script; the "P2-T-02/03/04" comment also dates the file to abandoned milestones.
- **Recommendation:** **Remove** `_emit_stub` (and its dated docstring block) and `vault_adr_path`. Inline construction at `:535` becomes the single source.

### F-DW-15 — `--background` flag referenced by skill but absent in research-dispatch.sh

- **Location:** Skill call site `plugins/engineering/skills/hspec-ui-research/SKILL.md:36`; script argparse `plugins/engineering/scripts/research-dispatch.sh:82-123` (no `--background` branch)
- **Type:** Unused CLI flag — actually worse: a *broken* reference, not merely unused
- **Evidence:** `hspec-ui-research` passes `--background`, but the script's argument parser has no such flag and would route it to the "argumento desconhecido" abort path at `:118-120`. Either the flag was dropped from the script or never implemented.
- **Impact:** The advertised UI-research background lane is non-functional as wired.
- **Recommendation:** **Remove** the `--background` argument from the skill call (and reconcile the skill prose) — OR add the flag to the script. Per the task contract (recommendation = removal/relocation), drop the flag from the skill until the script supports it.

### F-DW-16 — `--strict` flag in research-dispatch.sh with no caller

- **Location:** `plugins/engineering/scripts/research-dispatch.sh:77, :478-480`
- **Type:** Unused CLI flag — unreachable in current call graph
- **Evidence:** `STRICT=0` flag is implemented but no surveyed consumer SKILL.md (`web-research`, `hspec-research`, `hspec-ui-research`) passes `--strict`.
- **Impact:** Dead branch in a 510-line dispatcher; complicates the fallback-vs-strict mental model.
- **Recommendation:** **Remove** the `--strict` flag and its conditional. If strict mode is desired in the future, reintroduce alongside a consumer in the same change.

### F-DW-17 — `--validate-only` flag in extract-plan.sh with no caller

- **Location:** `plugins/engineering/scripts/extract-plan.sh:155-158`
- **Type:** Unused CLI flag
- **Evidence:** Flag returns exit 0 without emitting JSON. The only known consumer (`compute-waves.sh:38-50`) invokes the script for stdout JSON, never for validation-only.
- **Impact:** Dead branch; expands extract-plan's surface area without serving any current pipeline.
- **Recommendation:** **Remove** the `--validate-only` flag.

### F-DW-18 — T-07 investigation-log comment in research-dispatch.sh

- **Location:** `plugins/engineering/scripts/research-dispatch.sh:316-324`
- **Type:** In-code investigation notes with no runtime effect
- **Evidence:** Multi-line comment block titled `T-07 — validacao empirica de sandbox/workdir (2026-05-17)` documents an investigation result inline in the dispatcher.
- **Impact:** Investigation prose lives in the runtime path of every research dispatch.
- **Recommendation:** **Relocate** to the originating task's notes (`.hspec/tasks/<that-task>/notes/`) and **remove** from the script body.
