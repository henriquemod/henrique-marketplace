# Archive commit protocol (B.1–B.6)

This is commit point #2 of two. The sequence is intentionally ordered so the rename + state-clear is staged BEFORE the commit, and the commit is invoked AFTER `active_task` has been cleared — which is why an EXPLICIT `--slug` flag is required on ``hspec commit run``.

**B.1 — Capture SLUG.** Before any tree or state mutation, capture the slug from `.hspec/state.json` into a shell variable:

```
SLUG=$(jq -r .active_task .hspec/state.json)
```

**B.2 — Author archive body at the pre-archive path.** Write `.hspec/tasks/${SLUG}/.commit-bodies/archive.md` using 0-3 prose bullets:

```
- Moved the completed task from `.hspec/tasks/${SLUG}/` to `.hspec/tasks/archived/${SLUG}/`.
- Cleared `active_task` in `.hspec/state.json` so a fresh intake can start cleanly.
- Preserved the audit handoff by chaining this archive to commit <AUDIT_SHA>.
```

**B.3 — Perform the rename inline and clear active_task.** Equivalent to what `archive-task.sh` does (and per phase 01 decision #6, `archive-task.sh` does NOT commit), so the SKILL.md performs these mutations directly:

```
git mv .hspec/tasks/${SLUG} .hspec/tasks/archived/${SLUG}
# edit .hspec/state.json to set active_task to null:
jq '.active_task = null' .hspec/state.json > .hspec/state.json.tmp && mv .hspec/state.json.tmp .hspec/state.json
git add .hspec/state.json
# absorve a dirt herdada do hspec-ship (D2/D3 da task `2026-05-17-evitar-state-json-sujo-apos-transicao-em-hspec-au`):
# ship roda `set-ship-fields` + `transition --to shipped` SEM commit terminal próprio, então o per-task state.json
# chega ao archive com mutações unstaged. `git mv` preserva essas modificações como dirt no novo path; o `git add`
# explícito abaixo é o que garante que o archive commit absorva tudo e o ``hspec tree assert-clean`` final passe.
git add .hspec/tasks/archived/${SLUG}/state.json
git add .hspec/tasks/archived/${SLUG}/.commit-bodies/archive.md
```

Do NOT invoke `archive-task.sh` separately if it would duplicate this work. The point is that the `git mv` + root `state.json` edit + per-task `state.json` stage são todos STAGED no working tree antes do commit do archive. Não usar `git add -A` (arrasta lixo não relacionado).

**B.4 — Body file path has moved.** After B.3, the archive body now lives at `.hspec/tasks/archived/${SLUG}/.commit-bodies/archive.md` (it moved with the rename). `active_task` in `.hspec/state.json` is now empty.

**B.5 — Commit via ``hspec commit run`` with EXPLICIT `--slug`.** Because `active_task` is no longer set, ``hspec commit run``'s normal slug resolution from state.json will fail. The slug MUST be passed explicitly via the `--slug` flag, which bypasses the `active_task` lookup:

```
hspec commit run --stage=archive --subject="chore(<scope>): archive task" --body-file=.hspec/tasks/archived/${SLUG}/.commit-bodies/archive.md --slug=${SLUG}
```

Note: the subject MUST NOT contain `${SLUG}` — the validator's leak guard (`hspec_validate_subject`) rejects subjects that include the active slug substring. Use a slug-free Conventional Commits header (e.g., `chore(<task-scope>): archive task`).

If ``hspec commit run`` rejects `--slug` (older checkout without the flag), **ESCALATE to the user immediately**. Do NOT silently fall back to `git commit`.

**B.6 — Final clean-tree assertion.** Invoke `hspec tree assert-clean` as the truly-final step of the entire hspec lifecycle. Output: "Task arquivada. `.hspec/tasks/archived/${SLUG}/` contém todos os artefatos. Você pode iniciar uma nova task com `/engineering:hspec-new-task`."
