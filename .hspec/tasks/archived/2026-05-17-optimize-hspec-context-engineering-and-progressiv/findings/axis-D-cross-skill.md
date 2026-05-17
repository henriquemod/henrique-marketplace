### F-XS-01 — Worktree stage chain: canonical script vs legacy skill documentation

- **Sites:**
  - `plugins/engineering/scripts/hspec-state.sh:32-39` (canonical chain `spawned → committed → rebased → merged → removed`)
  - `plugins/engineering/scripts/hspec-state.sh:134-147` (`WORKTREE_STAGES` enum, including legacy permissive members)
  - `plugins/engineering/scripts/hspec-state.sh:151-153` (comment marking the permissive set "legados ... retrocompatibilidade")
  - `plugins/engineering/skills/hspec-implement-plan/SKILL.md:232-245` and `:301-311` (documents `dispatched → executor-finished-verifier-pending → verifier-passed/flagged-* → committed → merged` as the active chain)
- **Evidence:** scripts-coverage notes flag (#1 §Flags D) — the script keeps the legacy stages live only for retrocompatibility, but hspec-implement-plan SKILL.md still presents them as the canonical sequence; the two chains are mutually incompatible for a fresh task. skills-coverage §4 (hspec-implement-plan) confirms 576-line SKILL re-states stage semantics.
- **Why it matters:** Implementers reading the SKILL produce state writes the script considers legacy. Maintainers updating the FSM must guess which doc is authoritative; gate-checking against a "verifier-passed" stage that the script no longer treats as canonical will silently keep tasks on a deprecated path. Worktree-lane debugging starts from a contradictory map.
- **Suggested category:** D — cross-skill inconsistency (stage chain discrepancy, exactly the case T-02 surfaced).
- **Recommendation:** Source of truth = `plugins/engineering/scripts/hspec-state.sh:32-39` (canonical chain) plus the `WORKTREE_STAGES` table at `:134-147`. Rewrite `plugins/engineering/skills/hspec-implement-plan/SKILL.md:232-245` and `:301-311` to point at the script (or a generated `STATE.md` reference) and to drop the legacy chain from the operating instructions; if any legacy stage must remain, mark it explicitly as "legacy / read-only" in the SKILL too. Optionally delete the permissive legacy entries from `hspec-state.sh:134-170` once no in-flight task depends on them.

### F-XS-02 — Commit-task.sh path drift in hspec-update-ticket

- **Sites:**
  - `plugins/engineering/skills/hspec-update-ticket/SKILL.md:236` and `:249` (references `plugins/engineering/scripts/lib/commit-task.sh` and `plugins/engineering/scripts/lib/assert-clean-tree.sh`)
  - Every other stage skill (e.g. `plugins/engineering/skills/hspec-grill/SKILL.md:61-109`, `plugins/engineering/skills/hspec-audit/SKILL.md:139-148`, `plugins/engineering/skills/hspec-create-plan/SKILL.md:235-313`, `plugins/engineering/skills/hspec-implement-plan/SKILL.md:321-368`) references the scripts without the `lib/` segment
  - Actual script lives at `plugins/engineering/scripts/commit-task.sh` (skills-coverage §12 D, scripts-coverage §2)
- **Evidence:** skills-coverage §12 (hspec-update-ticket) flag D explicitly catches the `lib/` injection; scripts-coverage §2 documents the real location `plugins/engineering/scripts/commit-task.sh`. Six other skills cite the correct path.
- **Why it matters:** Following hspec-update-ticket's instructions yields a `No such file or directory` failure at the terminal commit step — the highest-stakes operation of the skill. The wrong path is in two consecutive lines, so even copy-paste cannot self-correct without grep.
- **Suggested category:** D — cross-skill inconsistency (broken cross-reference between SKILL.md and script).
- **Recommendation:** Source of truth = `plugins/engineering/scripts/commit-task.sh` (real filesystem path, confirmed at scripts-coverage §2). Fix `plugins/engineering/skills/hspec-update-ticket/SKILL.md:236` and `:249` to drop the `lib/` segment for both `commit-task.sh` and `assert-clean-tree.sh`.

### F-XS-03 — `hspec-nuke` and `hspec-open-ticket` bypass `commit-task.sh` with legacy `[hspec/<slug>]` subject prefix

- **Sites:**
  - `plugins/engineering/skills/hspec-nuke/SKILL.md:35-44` (raw `git commit -m "$(cat <<'EOF' …)"`, subject `[hspec/<slug>] nuke`)
  - `plugins/engineering/skills/hspec-open-ticket/SKILL.md:117-122` (same pattern, subject `[hspec/<NEW>] rename folder …`)
  - `plugins/engineering/scripts/commit-task.sh:1-65` defines the Conventional-Commits contract and `usage()` block; the script was rewritten specifically to abolish the `[hspec/<slug>]` prefix
  - "Never run `git commit` directly" hard rule is restated in 8 of 14 skills (e.g. `plugins/engineering/skills/hspec-update-ticket/SKILL.md:263`, `plugins/engineering/skills/hspec-grill/SKILL.md:61-109`)
- **Evidence:** skills-coverage §6 (hspec-nuke) flag D and §7 (hspec-open-ticket) flag D explicitly call out both the raw `git commit` usage and the legacy subject literal. scripts-coverage §2 documents that `commit-task.sh` is the single sanctioned entry point and forbids `--amend|--no-verify|--no-gpg-sign|-c`.
- **Why it matters:** Two skills publicly opt out of the protocol every other stage skill enforces. Conventional-Commits validation, dirty-tree post-warning, and the `.commit-bodies/<stage>.md` default-body channel (scripts-coverage §2 D) are silently disabled. The "exception" is never justified in either SKILL.md, so a maintainer copying the pattern into a new skill propagates the legacy prefix and bypasses CI-relevant guards.
- **Suggested category:** D — cross-skill inconsistency (gate-ordering contradiction between skills and the script that enforces the global contract).
- **Recommendation:** Source of truth = `plugins/engineering/scripts/commit-task.sh:1-65` plus the global "never run `git commit` directly" rule. Rewrite `plugins/engineering/skills/hspec-nuke/SKILL.md:35-44` and `plugins/engineering/skills/hspec-open-ticket/SKILL.md:117-122` to invoke `commit-task.sh` with a `nuke` / `open-ticket` stage (adding those stages to the validator at `commit-task.sh:50,148,151,156` if they do not yet exist) and to drop the `[hspec/<slug>]` subject literal. If a documented exception is required, state it explicitly in both SKILLs AND in `commit-task.sh`'s header so the bypass is visible from either direction.

### F-XS-04 — Two `*-research` siblings disagree on gating contract and persistence schema

- **Sites:**
  - `plugins/engineering/skills/hspec-research/SKILL.md:24-28` (asserts task status `grilled`)
  - `plugins/engineering/skills/hspec-ui-research/SKILL.md:29-30` (explicitly asserts no status)
  - `plugins/engineering/skills/hspec-research/SKILL.md:106-114` (defines a 6-field `state.json.research` block including `status/ran_at/backend/skipped_reason`)
  - `plugins/engineering/skills/hspec-ui-research/SKILL.md` (only references `ui.required` boolean; no parallel persistence block)
  - `plugins/engineering/scripts/hspec-state.sh:54-69` (`ui` declared as flat top-level block while `research` declared nested with `status/ran_at/backend/...`)
  - `plugins/engineering/scripts/check-gates.sh:42-54, :150` (reads `.${g}.required` uniformly across both gates)
- **Evidence:** skills-coverage §9 (hspec-research) flag D and §11 (hspec-ui-research) flag D both surface the divergence. scripts-coverage §3 (check-gates.sh) flag D confirms the schema asymmetry lives only in `hspec-state.sh` comments; the gate-reader assumes parity. scripts-coverage §1 (hspec-state.sh) confirms `hspec-state.sh` is the schema oracle.
- **Why it matters:** Same product, two contradictory contracts. A maintainer enabling UI research has no SKILL-level schema to write into state.json, so worktree-stage hooks and downstream gate checks pick up an underspecified blob. `check-gates.sh` happens to work today because it only reads `.required`, but any future check that reads `.status` or `.backend` will fire only against `research`. Decisions about "what counts as gated" are made in three places with three different shapes.
- **Suggested category:** D — cross-skill inconsistency (schema drift between producers and consumers, plus contradictory gating preconditions).
- **Recommendation:** Source of truth = `plugins/engineering/scripts/hspec-state.sh:54-69` (the FSM owns state.json schema) and `plugins/engineering/scripts/check-gates.sh:42-54` (the gate read contract). First, harmonize the `ui` block in `hspec-state.sh` to mirror the `research` block (`status/ran_at/backend/skipped_reason/required`). Then update `plugins/engineering/skills/hspec-ui-research/SKILL.md` to (a) assert the same `grilled` precondition that `hspec-research/SKILL.md:24-28` enforces, or document in the SKILL why it deliberately diverges, and (b) carry the same 6-field persistence block that `hspec-research/SKILL.md:106-114` carries. Both research SKILLs should then point at `hspec-state.sh` as the canonical schema, not re-declare it.

### F-XS-05 — PLAN.md producer/consumer schema and id-width drift

- **Sites:**
  - `plugins/engineering/scripts/extract-plan.sh:73` (`_REQUIRED_CHILDREN` tuple = `<name>, <description>, <files_to_touch>, <depends_on>, <verification_criteria>`)
  - `plugins/engineering/scripts/extract-plan.sh:71` (task id regex `^T-\d{2,}$`, accepts `T-99` and `T-100+`)
  - `plugins/engineering/skills/hspec-create-plan/SKILL.md` (planning orchestrator; templates the PLAN.md authored by the LLM — skills-coverage §2)
  - `plugins/engineering/skills/hspec-create-plan/PLAN-FORMAT.md` (companion format file, 184 lines)
  - `plugins/engineering/scripts/commit-task.sh:8` (`--plan-task T-XX` usage, "XX" implying exactly 2 digits)
- **Evidence:** scripts-coverage §8 (extract-plan.sh) flag A (required-tag list mirrored only in skill template, no compile-time check) and flag D (id regex accepts T-100 but commit-task.sh documents only 2-digit form). skills-coverage §2 documents hspec-create-plan as the PLAN.md producer.
- **Why it matters:** Two coupled drifts. (i) Adding or renaming a required `<task>` child requires editing both the parser AND the SKILL template with no automated check; the only signal is a runtime exit-code 8 from `extract-plan.sh:97`. (ii) A plan that legitimately scales past T-99 parses fine in `extract-plan.sh` but its commits cannot follow the documented `--plan-task T-XX` notation in `commit-task.sh:8`, breaking traceability between PLAN.md and the git log.
- **Suggested category:** D — cross-skill inconsistency (schema drift between PLAN.md producer hspec-create-plan and the consumer `extract-plan.sh`; secondary drift between `extract-plan.sh` regex and `commit-task.sh` flag documentation).
- **Recommendation:** Source of truth = `plugins/engineering/scripts/extract-plan.sh:71-73` (the parser is the executable contract). Update `plugins/engineering/skills/hspec-create-plan/PLAN-FORMAT.md` and any PLAN.md template inside `plugins/engineering/skills/hspec-create-plan/SKILL.md` to (a) cite the `_REQUIRED_CHILDREN` tuple by name with a "must match `extract-plan.sh:73`" pointer, and (b) document the id width as `T-\d{2,}` to match `extract-plan.sh:71`. Separately, update `plugins/engineering/scripts/commit-task.sh:8` to replace `T-XX` with `T-NN+` (or whatever notation matches the regex) so the two scripts agree on id width.

### F-XS-06 — `decisions.json` producer/consumer drift: helper duplication and frozen-phase guard

- **Sites:**
  - `plugins/engineering/scripts/add-decision.sh:49-57` (rolls its own `find_hspec_root`)
  - `plugins/engineering/scripts/hspec-state.sh:88-89`, plus `commit-task.sh`, `check-gates.sh`, `research-dispatch.sh` (source `lib/hspec_common.sh` for `find_hspec_root`)
  - `plugins/engineering/scripts/add-decision.sh:85-94` (phase inference table; `auditing|audited` are guarded with exit 8)
  - `plugins/engineering/scripts/grill_vault.py:552` (`ADR_SECTIONS = ("Status", "Context", "Decision", "Consequences")`)
  - `plugins/engineering/skills/hspec-grill/SKILL.md:198-222` (invokes `grill_vault.py --section <name>` without re-stating the enum)
  - `plugins/engineering/scripts/grill_vault.py:127` (env var `SPEC_OBSIDIAN_VAULT`) vs `grill_vault.py:10-14` docstring claiming `HSPEC_VAULT_ROOT`
- **Evidence:** scripts-coverage §6 (add-decision.sh) flag A (duplicated `find_hspec_root`) and flag C (redundant frozen-phase branches); §4 (grill_vault.py) flag A (ADR enum mirrored implicitly in `hspec-grill/SKILL.md`) and flag D (docstring lies about the env var name). skills-coverage §3 confirms hspec-grill as the decisions.json producer.
- **Why it matters:** `decisions.json` and ADR vault writes are the most schema-fragile artifacts in the system because they are produced by an LLM (hspec-grill) following a SKILL and consumed by two scripts that each carry their own private schema. The duplicated `find_hspec_root` in `add-decision.sh` means a future fix to root detection in `lib/hspec_common.sh` silently skips this script. The `grill_vault.py` docstring naming a non-existent env var means any operator copying the doc-comment phrasing sets the wrong variable and writes to `~`, not the vault. The ADR section enum is enforced only at runtime via `grill_vault.py:552`.
- **Suggested category:** D — cross-skill inconsistency (schema drift between decisions.json / ADR producers and consumers, plus broken cross-reference inside `grill_vault.py` itself).
- **Recommendation:** Source of truth for root detection = `plugins/engineering/scripts/lib/hspec_common.sh::find_hspec_root` (already shared by four scripts). Replace the inline duplicate at `plugins/engineering/scripts/add-decision.sh:49-57` with a `source` of `lib/hspec_common.sh`. Source of truth for the ADR section enum = `plugins/engineering/scripts/grill_vault.py:552`; update `plugins/engineering/skills/hspec-grill/SKILL.md:198-222` to cite the enum by name with a file:line pointer instead of leaving it implicit. Source of truth for the vault env var name = the actual code `plugins/engineering/scripts/grill_vault.py:127` (`SPEC_OBSIDIAN_VAULT`); fix the docstring at `grill_vault.py:10-14` to match the code (do NOT rename the variable to match the docstring without a coordinated migration). Optionally collapse the `auditing|audited` branches at `add-decision.sh:85-94` into a single "decisions frozen past `implemented`" guard.

### F-XS-07 — Conventional-commit type whitelist diverges between commit-emitting skills

- **Sites:**
  - `plugins/engineering/skills/hspec-implement-plan/SKILL.md:345` (whitelist `feat|fix|refactor|test|docs|chore|perf`)
  - `plugins/engineering/skills/hspec-pr-comments-review/SKILL.md:172` (whitelist `fix|refactor|chore|perf` for fix commits) and `:243` (allows `docs` for the round-NN.md commit)
  - `plugins/engineering/scripts/commit-task.sh:43-65` (usage block validating Conventional Commits header; no explicit type whitelist surfaced)
  - Stage list `new-task|grill|create-plan|plan|implement-plan|implement|audit|debrief|archive|update-ticket|pr-review` at `commit-task.sh:50, :148, :151, :156` is the only registry the script ships
- **Evidence:** skills-coverage §8 (hspec-pr-comments-review) flag D explicitly contrasts the two whitelists. scripts-coverage §2 (commit-task.sh) confirms the script enforces Conventional-Commits but does not publish a canonical type set — the type whitelist lives only in SKILL.md prose.
- **Why it matters:** A new skill author copying the pattern has no single registry to consult; the choice of allowed types depends on which sibling skill they happen to read first. CI rules built on top of `commit-task.sh` cannot enforce per-stage type rules because the rules are not encoded in the script. Pr-review commits that legitimately want `feat` or `test` (e.g. adding a regression test asked for by a reviewer) are silently outside the documented whitelist.
- **Suggested category:** D — cross-skill inconsistency (no shared registry of allowed Conventional-Commits types per stage).
- **Recommendation:** Source of truth should become `plugins/engineering/scripts/commit-task.sh` (the script that already gates commits). Add an explicit `--stage <name>` → allowed-types mapping in `commit-task.sh` (alongside the existing stage validator at `commit-task.sh:50,148`), then update `plugins/engineering/skills/hspec-implement-plan/SKILL.md:345` and `plugins/engineering/skills/hspec-pr-comments-review/SKILL.md:172, :243` to cite that table by name instead of re-stating their own. Until the script encodes the table, designate `commit-task.sh` as the planned home and add a TODO comment there referencing both call sites so future drift is visible from the script side.

### F-XS-08 — Post-transition commit behavior diverges across stage skills

- **Sites:**
  - `plugins/engineering/skills/hspec-implement-plan/SKILL.md:490-495` (transitions to `implemented` BEFORE the terminal commit)
  - `plugins/engineering/skills/hspec-audit/SKILL.md:126-133` (transitions to `audited` BEFORE the audit commit)
  - `plugins/engineering/skills/hspec-ship/SKILL.md:105-107` ("Gap consciente: ship não comita" — explicitly leaves a dirty tree for hspec-audit Step 5 / B.3 to absorb)
  - `plugins/engineering/scripts/hspec-state.sh:97-112` (`legal_transitions` table — single source of FSM truth, but says nothing about whether the transition should be followed by a commit)
  - `plugins/engineering/scripts/hspec-state.sh:276-285` (`emit_next_step_hint`, the LLM-facing "Next step: rode /clear …" prompt template)
- **Evidence:** skills-coverage §4 (hspec-implement-plan) flag D and §10 (hspec-ship) flag D both surface the divergence. Three sibling skills implement three different post-transition disciplines: commit-after-transition (implement-plan, audit) vs deliberate-no-commit (ship). scripts-coverage §1 confirms `hspec-state.sh` owns the transition contract but not the commit contract.
- **Why it matters:** Operators chaining skills via the next-step hint can land in a state where `state.json` says `shipped` but the working tree is dirty; the next skill (hspec-audit Step 5) must absorb that dirt, which is fine when it runs but breaks if a third skill (or `assert-clean-tree.sh`) runs first. The "gap consciente" is intentional, but it is documented only in `hspec-ship/SKILL.md:105-107` — the FSM script that drives the chain has no comment marking ship as the no-commit exception.
- **Suggested category:** D — cross-skill inconsistency (gate-ordering contradiction between sibling skills, partially enforced and partially undocumented at the script level).
- **Recommendation:** Source of truth = `plugins/engineering/scripts/hspec-state.sh:97-112` (legal_transitions) extended with a parallel `post_transition_commit_required` boolean column, so the FSM script encodes which transitions must be followed by a `commit-task.sh` call and which deliberately leave the tree dirty. Once that table exists in `hspec-state.sh`, simplify `plugins/engineering/skills/hspec-implement-plan/SKILL.md:490-495`, `plugins/engineering/skills/hspec-audit/SKILL.md:126-133`, and `plugins/engineering/skills/hspec-ship/SKILL.md:105-107` to cite the script's table instead of each restating its own rule. The "gap consciente" then lives as a single comment next to the `shipped` row in the script.
