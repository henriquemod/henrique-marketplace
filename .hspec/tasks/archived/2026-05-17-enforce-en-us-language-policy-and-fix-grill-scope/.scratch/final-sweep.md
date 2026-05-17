# Final consistency sweep

Read-only verification gate run after T-02..T-08 completed. All seven invariants hold.

## Invariants

- [x] **1. Every enumerated `SKILL.md` / `*-FORMAT.md` has exactly one pointer line.**
  22 target files in `.scratch/policy-pointer-targets.txt`; 22 files match `grep -rl 'LANGUAGE-POLICY.md' plugins/engineering/skills/`. No duplicates.

- [x] **2. No skill prose contradicts decision #3 (en-US stderr).**
  - `grep -rn -i 'propagate.*stderr.*as-is' plugins/engineering/skills/` → empty
  - `grep -rn -i 'stderr.*pt-BR' plugins/engineering/skills/` → empty
  - `grep -rn -i 'pt-BR.*stderr' plugins/engineering/skills/` → empty
  - `grep -rn -i 'canonical pt-BR error' plugins/engineering/skills/` → empty

- [x] **3. `LANGUAGE-POLICY.md` exists at `plugins/engineering/LANGUAGE-POLICY.md` and its Matrix transcribes decision #8 faithfully.**
  Spot-checked rows: SKILL.md → en-US, scripts → en-US, DEBRIEFING.md → pt-BR, AskUserQuestion prompt text → pt-BR. All match decision #8.

- [x] **4. `hspec-grill/FINDINGS-FORMAT.md` has the `Scope (resolved)` section.**
  Section present between narrative-thread and out-of-scope, with `**In:**` / `**Out:**` sub-headings and the pointer cross-reference.

- [x] **5. `hspec-grill/SKILL.md` instructs the two `TASK.md` Edits and cites decisions #6 and #7.**
  Step 2 of the closing checklist (`## When to conclude`) lists both literal replacements; the citation reads "Per decisions #6 and #7"; the phrase "two literal Edits" appears verbatim.

- [x] **6. `hspec-new-task/SKILL.md`'s template placeholder matches the grill's source string byte-for-byte.**
  Both files contain the literal substring `- *A definir durante o grill.*`.

- [x] **7. No new script was added, no validator inserted into `commit-task.sh` / `assert-clean-tree.sh`.**
  `git diff --stat <first>..<last> -- plugins/engineering/scripts/` is empty.

## Notes

- T-01 enumeration returned 22 files; T-04's grill-time `files_to_touch` list was a best-estimate of ~18 and was extended at execution time per the task note. Authoritative list lives at `.scratch/policy-pointer-targets.txt`.
- Four files (`hspec-nuke/SKILL.md`, `hspec-open-ticket/SKILL.md`, `hspec-research/SKILL.md`, `web-research/SKILL.md`) use frontmatter-only headers with no top-level H1; pointer was placed immediately after the frontmatter close.
