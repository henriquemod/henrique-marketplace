# Legacy sequential-on-main lane

### Step 2.5 — Legacy sequential-on-main lane

Reached when `use_worktrees=false`, when the user picked the non-worktree
answer in Q1, when a wave was downgraded by overlap, or for a specific
task that touches a submodule. Behavior is identical to the pre-worktree
skill: dispatch in-process, verifier inline, then the **orchestrator**
performs the per-task commit procedure from Step 2.4 (steps a–e: body
file, subject form, type selection, ``hspec commit run` --stage implement-plan ...`,
``hspec tree assert-clean``) directly on the main hspec branch — no worktree.
Não há merge nesta lane porque a task já está no branch alvo; o `git merge --no-ff`
descrito em Step 2.4 só se aplica à lane com worktree. The wave recap lives in
`IMPLEMENTATION.md`, not in any commit body H2.
