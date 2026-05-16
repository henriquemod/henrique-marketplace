# Integration Walkthrough — Commit Wiring Smoketest

Purpose: a manual, end-to-end dry-run that exercises every hspec skill which produces commits, so a human reviewer (or a future harness) can confirm the new conventional-commit wiring is in place.

This document is a CHECKLIST. It is NOT a self-executing script. Walk through each step on a throwaway worktree, then run the mechanical assertions at the bottom.

Suggested throwaway task slug: `9999-12-31-commit-wiring-smoketest`

> Convention: `<slug>` below always refers to that throwaway slug (or the directory-prefixed variant `9999-12-31-commit-wiring-smoketest` for the on-disk path under `.hspec/tasks/`).

---

## Pre-flight

- [ ] Working tree is clean: `git status --porcelain` returns empty.
- [ ] No active task: `.hspec/state.json` has `active_task` empty/null.
- [ ] You are on a throwaway branch (e.g. `smoketest/commit-wiring`).

---

## Step 1 — `hspec-new-task`

Run the `hspec-new-task` skill with the suggested slug.

Expect after the skill completes:

- [ ] `.hspec/tasks/<slug>/TASK.md` exists and is non-empty.
- [ ] `.hspec/state.json` `active_task` points at `<slug>` and `status` is `initialized`.
- [ ] Exactly ONE new commit on HEAD.
- [ ] Commit subject matches: `chore(9999-12-31-commit-wiring-smoketest): scaffold task ...`
- [ ] Commit body contains trailer `Spec-Task: 9999-12-31-commit-wiring-smoketest`.
- [ ] Commit body contains trailer `Spec-Stage: new-task`.
- [ ] `git status --porcelain` returns empty (clean tree).

---

## Step 2 — `hspec-grill`

Run the `hspec-grill` skill against the active task.

Expect after the skill completes:

- [ ] `.hspec/tasks/<slug>/FINDINGS.md` exists and is non-empty.
- [ ] `.hspec/tasks/<slug>/decisions.json` exists (atomic decision log).
- [ ] (Optional) `.hspec/tasks/<slug>/ROADMAP.md` may exist if grill produced multi-phase shape.
- [ ] Exactly ONE new commit on HEAD.
- [ ] Commit subject matches: `docs(9999-12-31-commit-wiring-smoketest): grill`
- [ ] Commit body contains trailer `Spec-Task: 9999-12-31-commit-wiring-smoketest`.
- [ ] Commit body contains trailer `Spec-Stage: grill`.
- [ ] `.hspec/tasks/<slug>/.commit-bodies/grill.md` exists and is non-empty.
- [ ] `git status --porcelain` returns empty.

---

## Step 3 — `hspec-create-plan`

Run the `hspec-create-plan` skill against the active task.

Expect after the skill completes:

- [ ] `.hspec/tasks/<slug>/plan.md` exists (single-phase) OR `.hspec/tasks/<slug>/phases/NN-<phase>/plan.md` exists (multi-phase).
- [ ] Exactly ONE new commit on HEAD.
- [ ] Commit subject matches: `docs(9999-12-31-commit-wiring-smoketest): plan`
- [ ] Commit body contains trailer `Spec-Task: 9999-12-31-commit-wiring-smoketest`.
- [ ] Commit body contains trailer `Spec-Stage: create-plan`.
- [ ] `.hspec/tasks/<slug>/.commit-bodies/plan.md` exists (single-phase) OR `.hspec/tasks/<slug>/.commit-bodies/plan-phase-NN.md` exists (multi-phase), and is non-empty.
- [ ] `git status --porcelain` returns empty.

Note: the plan you author here MUST contain at least one wave with **two or more** plan tasks, so Step 4 exercises the per-task commit + final-wave-summary path.

---

## Step 4 — `hspec-implement-plan` (wave with ≥ 2 tasks)

Run the `hspec-implement-plan` skill. Target a wave that has at least two plan tasks (call them `T-01` and `T-02`; if more, last is `T-NN`).

For EACH plan task in the wave, expect:

- [ ] Exactly ONE new commit dedicated to that plan task.
- [ ] Commit subject matches the regex: `^(feat|fix|refactor|test|perf)\(9999-12-31-commit-wiring-smoketest\): .+`
- [ ] Commit body contains trailer `Spec-Task: 9999-12-31-commit-wiring-smoketest`.
- [ ] Commit body contains trailer `Spec-Plan-Task: T-XX` (matching the plan task id).
- [ ] `.hspec/tasks/<slug>/.commit-bodies/T-XX.md` exists and is non-empty for that task.
- [ ] `git status --porcelain` returns empty AFTER EACH per-task commit (clean tree between tasks).

Wave summary expectation (critical — this is the new behavior):

- [ ] The **last** per-task commit in the wave (e.g. `T-02` if two tasks, `T-NN` if more) has its `.commit-bodies/T-XX.md` containing a `Wave summary` section appended.
- [ ] **NO separate wave-summary commit** exists. There is no `chore(...): wave summary` / `docs(...): wave-summary` / standalone wave-summary commit on the log. The wave summary lives ONLY inside the last per-task commit body.

---

## Step 5 — `hspec-audit`

Run the `hspec-audit` skill against the implemented task.

Expect after the skill completes:

- [ ] `.hspec/tasks/<slug>/AUDIT.md` exists and is non-empty.
- [ ] FIRST new commit (audit doc):
  - [ ] Subject matches: `docs(9999-12-31-commit-wiring-smoketest): audit`
  - [ ] Trailer `Spec-Task: 9999-12-31-commit-wiring-smoketest`
  - [ ] Trailer `Spec-Stage: audit`
  - [ ] `git status --porcelain` empty after this commit.
- [ ] SECOND new commit (archive):
  - [ ] Subject matches: `chore(9999-12-31-commit-wiring-smoketest): archive`
  - [ ] Trailer `Spec-Task: 9999-12-31-commit-wiring-smoketest`
  - [ ] Trailer `Spec-Stage: archive`
  - [ ] The archive commit was authored with the slug captured into a shell variable BEFORE the archive `mv` ran (see plan task T-05) — this is what allows the scope `(<slug>)` to remain correct even though the directory has already moved under `.hspec/tasks/archived/` by commit time.
- [ ] `.hspec/tasks/archived/9999-12-31-commit-wiring-smoketest/` exists on disk.
- [ ] `.hspec/state.json` `active_task` is empty/null again.
- [ ] `git status --porcelain` returns empty.

---

## Mechanical assertions (run verbatim — these are what a reviewer / verifier checks)

Let `K` = total number of walkthrough commits authored across Steps 1–5 (new-task=1, grill=1, create-plan=1, implement-plan=N per-task commits where N ≥ 2, audit=1, archive=1 → K = 5 + N).

Restrict every `git log` invocation below to those K commits (e.g. `git log -n K` from the tip of the smoketest branch, or `git log <pre-smoketest-sha>..HEAD`).

1. **No mis-scoped or non-conventional subjects on the smoketest scope.**
   `git log` with `--format=%s` limited to the K walkthrough commits, filtered to **exclude** lines matching `feat|fix|chore|docs|refactor|test|perf|build|ci|style|revert` followed by `(9999-12-31-commit-wiring-smoketest):` must return **NO lines**.

   ```
   git log -n K --format=%s | grep -Ev '^(feat|fix|chore|docs|refactor|test|perf|build|ci|style|revert)\(9999-12-31-commit-wiring-smoketest\):'
   # expect: zero lines
   ```

2. **Every walkthrough commit carries the Spec-Task trailer.**
   `git log` with `--format=%B` — count of lines starting with `Spec-Task:` must equal **K**.

   ```
   git log -n K --format=%B | grep -c '^Spec-Task:'
   # expect: K
   ```

3. **No legacy `[hspec/<slug>]` prefix anywhere.**
   `git log` with `--format=%s` filtered to **exclude** space-then-bracket-hspec-slash must equal all K (i.e. zero commits carry the legacy prefix).

   ```
   git log -n K --format=%s | grep -v ' \[hspec/' | wc -l
   # expect: K
   ```

4. **Clean tree between every step.** After each of Steps 1, 2, 3, each per-task commit in Step 4, and each of the two commits in Step 5:

   ```
   git status --porcelain
   # expect: empty output
   ```

---

## Reviewer cheat sheet

- Stages exercised: `hspec-new-task`, `hspec-grill`, `hspec-create-plan`, `hspec-implement-plan`, `hspec-audit` (audit + archive).
- Conventional-commit types observed across the walkthrough: `chore`, `docs`, plus one of `feat|fix|refactor|test|perf` per plan task in Step 4.
- The wave summary lives in the body of the **last** per-task commit (`Wave summary` section). **NO separate wave-summary commit** exists.
- Every commit body contains `Spec-Task: <slug>` and a stage- or plan-task-specific trailer (`Spec-Stage:` or `Spec-Plan-Task:`).
- Every commit-body source lives under `.hspec/tasks/<slug>/.commit-bodies/` (or `.hspec/tasks/archived/<slug>/.commit-bodies/` after Step 5).

---

## Out-of-scope skills (audited)

T-08 audit of the three skills explicitly excluded from phase-02 wiring. Criterion per T-08: does the skill mutate the working tree in a way that would leave it **dirty at the end**?

- **hspec-nuke**: mutates the tree (`git rm -rf .hspec/tasks/<slug>/` + atomic rewrite of `.hspec/state.json`), but lands its own **single dedicated commit** with subject `[hspec/<slug>] nuke` before exiting. Working tree ends clean. By the literal T-08 criterion: **no tree mutation left dirty, no commit wiring needed.**
- **hspec-ship**: does not mutate tracked source files. It may write `.hspec/tasks/<slug>/.ship-preview.md` (throwaway, explicitly not committed) and updates `.hspec/tasks/<slug>/state.json` (via `hspec-state.sh set-ship-fields` / `transition`). State writes are not commit operations of this skill — `gh pr create` is the side effect. Working tree may carry the `.ship-preview.md` artifact, but it's classified as throwaway by the SKILL.md. **No commit wiring needed.**
- **hspec-open-ticket**: mutates the tree (`git mv` of the task folder + atomic rewrite of `.hspec/state.json` + write of task `state.json` `jira` block), but lands its own **single dedicated commit** with subject `[hspec/<NEW>] rename folder to ticket key` before exiting. Working tree ends clean. **No tree mutation left dirty, no commit wiring needed.**

### Scope gaps to escalate

All three skills generate commits (or in ship's case, a PR) whose subjects use the legacy `[hspec/<slug>] <verb>` format and bypass the conventional-commits standard this milestone is establishing. The literal T-08 criterion ("dirty tree at the end") is satisfied — they self-commit — but the **subject-format gap** is real:

- `hspec-nuke` → commit subject `[hspec/<slug>] nuke` (not conventional-commits).
- `hspec-open-ticket` → commit subject `[hspec/<NEW>] rename folder to ticket key` (not conventional-commits).
- `hspec-ship` → does not commit, but the PR title flow (`build-pr-title.sh`) and any future body-edit path are adjacent and should be audited for consistency.

**Recommendation:** open a follow-up task (post-phase-02) to align these three self-contained commit/PR subjects with the conventional-commits standard, or to explicitly decide they remain exempt with rationale recorded. Do NOT widen phase-02 scope to wire them now — per T-08 notes, that anti-pattern is exactly what this audit guards against.
