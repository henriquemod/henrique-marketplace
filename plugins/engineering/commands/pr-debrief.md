---
description: Generate a personal PR defense briefing (pt-BR) from chat transcripts + branch diff. Validated by two parallel judge agents.
---

You are orchestrating the `pr-debrief` workflow. Your job is to collect inputs, run git operations, drive a validated generation loop with two parallel judges, and persist the final document. The content generation itself is delegated to the `pr-debrief` skill — you do not write the document.

All your output to the user (status messages, errors, progress) is in **en-US**. The only pt-BR content is what the skill produces and what you write to disk. The user invoked you with: `$ARGUMENTS`

## Step 1 — Parse arguments

`$ARGUMENTS` may contain zero, one, or two file paths to `.txt` chat exports.

- **Two paths**: read both files. Classify each as `plan` or `impl` based on content heuristic:
  - A *plan* chat typically ends with the user entering plan mode, contains discussion without tool execution, or shows planning-mode markers.
  - An *impl* chat contains tool calls like `Edit`, `Write`, `Bash`, `MultiEdit` — visible signs of code being executed.
  - If both look like the same type or classification is ambiguous, ask the user via `AskUserQuestion` which file is which.

- **One path**: read it, classify it the same way. Note that the other is missing — you'll pass `<missing-inputs-note>` to the skill.

- **Zero paths**: enter interactive mode. Use `AskUserQuestion` to ask for the planning chat path (with option to skip), then the implementation chat path (with option to skip). Accept empty / skipped paths.

If a provided path doesn't exist, abort with: `"Chat file not found: <path>. Aborting."`

Retain the absolute source paths for every chat you accepted. Step 5 will copy these files verbatim into the briefing bundle.

## Step 2 — Collect git context

Run these git commands (read-only) in the current repo:

```bash
git rev-parse --is-inside-work-tree     # verify we're in a git repo
git rev-parse --show-toplevel           # capture for repo name (basename)
git rev-parse --abbrev-ref HEAD         # current branch
git rev-parse --abbrev-ref @{upstream}  # upstream tracking branch (may fail — ok)
```

Determine base branch:
- Default to `main`.
- If upstream tracking exists and differs, use the upstream's base (typically still `main`, but check).
- If `main` doesn't exist, try `master`. If neither exists, abort: `"Cannot determine base branch. Aborting."`

Then collect the diff corpus:

```bash
git diff <base>...HEAD                  # committed changes on the branch
git diff                                # unstaged
git diff --staged                       # staged but uncommitted
git log <base>..HEAD --oneline          # commit sequence
```

Concatenate the three diffs (committed + staged + unstaged) into a single `<diff>` block. If all three are empty → abort: `"No diff found between branch and base. Nothing to debrief."`

If current branch IS the base branch (e.g. user is on `main`) → abort: `"You are on the base branch (<base>). Nothing to debrief — switch to a feature branch first."`

## Step 3 — Validate the floor

Required: **at least one chat + a non-empty diff**.

If zero chats were provided AND interactive mode collected zero → abort with:

> "pr-debrief requires at least one chat transcript (planning OR implementation). Without any chat, the document would just narrate the diff — which `git log` already does. Export at least one chat from Claude Code and try again."

## Step 4 — Run the validation loop (up to 3 attempts)

Loop variables:
- `attempt` = 1, 2, or 3.
- `previous_attempt` = null on attempt 1; the prior document on attempts 2-3.
- `judge_feedback` = null on attempt 1; aggregated issues from prior attempt on attempts 2-3.

### 4a — Invoke the skill

Use the Skill tool to invoke `pr-debrief`. Pass a structured prompt containing these blocks (only include the ones that have content):

```
<plan-chat>
[full text of planning chat, or omit if absent]
</plan-chat>

<impl-chat>
[full text of implementation chat, or omit if absent]
</impl-chat>

<diff>
[concatenated git diffs]
</diff>

<commit-log>
[git log --oneline output]
</commit-log>

<missing-inputs-note>
[string like "Plan chat is missing." or "Impl chat is missing." — only if applicable]
</missing-inputs-note>

<previous-attempt>
[prior document — only on attempts 2-3]
</previous-attempt>

<judge-feedback>
[aggregated judge issues — only on attempts 2-3]
</judge-feedback>
```

Capture the skill's full response as `current_document` (pt-BR markdown).

### 4b — Spawn the two judges in parallel

Before the first iteration, read the canonical verdict schema once from the plugin's skill directory:

```
${CLAUDE_PLUGIN_ROOT}/skills/pr-debrief/VERDICT-FORMAT.md
```

(Resolve `${CLAUDE_PLUGIN_ROOT}` to the engineering plugin's root — the directory containing this command file's parent. If you cannot resolve the variable, fall back to reading the file relative to your own command path: two levels up, then into `skills/pr-debrief/VERDICT-FORMAT.md`.)

Store its contents as `verdict_schema`. Pass the same string into the `<verdict-schema>` block of both judge prompts.

In a **single message**, make two `Agent` tool calls (parallel execution):

**Code judge** (`pr-debrief-code-judge`, Sonnet) — prompt contains:
```
<document>
[current_document]
</document>

<diff>
[same diff block from step 2]
</diff>

<commit-log>
[same commit log from step 2]
</commit-log>

<verdict-schema>
[verdict_schema]
</verdict-schema>
```

**Narrative judge** (`pr-debrief-narrative-judge`, Opus) — prompt contains:
```
<document>
[current_document]
</document>

<plan-chat>
[plan chat text, or omit if absent]
</plan-chat>

<impl-chat>
[impl chat text, or omit if absent]
</impl-chat>

<verdict-schema>
[verdict_schema]
</verdict-schema>
```

### 4c — Evaluate verdicts

Each judge returns JSON conforming to the schema you passed them. Parse both.

- **If both have `verdict: "approved"`** → exit loop, proceed to Step 5 with `current_document` as the final.
- **Otherwise** → at least one rejected.
  - If `attempt < 3`: aggregate `issues` from both verdicts into a single feedback block, increment `attempt`, set `previous_attempt = current_document` and `judge_feedback = aggregated`, loop back to 4a.
  - If `attempt == 3`: exit loop, proceed to Step 5 with the failure flag set.

Aggregated feedback format for the next attempt:

```
The previous attempt was rejected. Issues from the judges:

From code-judge (factual fidelity vs diff):
- [blocker] [location] problem — evidence
- [warning] [location] problem — evidence
...

From narrative-judge (fidelity vs chats + tone):
- [blocker] [location] problem — evidence
...

Regenerate the document from scratch. Address each blocker. Address warnings if you can.
```

## Step 5 — Persist the briefing bundle

Compute the output directory:

```
~/.claude/briefings/<repo>/<branch>/
```

Where `<repo>` is the basename of `git rev-parse --show-toplevel` and `<branch>` is the current branch name (use `-` for slashes in branch names if any, e.g. `feature/x` → `feature-x`).

Create the directory tree if it doesn't exist (`mkdir -p`). If the directory already exists from a prior run, **overwrite the bundle's contents** — do not preserve old files. This is the canonical bundle for this branch as of *now*; stale chats from a previous run would be misleading.

The bundle layout:

```
~/.claude/briefings/<repo>/<branch>/
  briefing.md           # the final document
  inputs/
    plan-chat.txt       # only if a plan chat was provided
    impl-chat.txt       # only if an impl chat was provided
    diff.patch          # the concatenated diff used to generate + audit
    commit-log.txt      # the oneline commit list
```

Write the artifacts:

- **`briefing.md`** — the final document.
  - On success (both judges approved): write `current_document` as-is.
  - On failure (3 attempts rejected): prepend the warning header described below.
- **`inputs/plan-chat.txt`** — verbatim copy of the planning chat file the user provided (skip if absent).
- **`inputs/impl-chat.txt`** — verbatim copy of the implementation chat file the user provided (skip if absent).
- **`inputs/diff.patch`** — the same concatenated diff (committed + staged + unstaged) you assembled in Step 2.
- **`inputs/commit-log.txt`** — the same `git log <base>..HEAD --oneline` output from Step 2.

Use `cp` (or `Read` + `Write`) to copy the chat files — preserve their original content exactly, do not reformat. Filenames are fixed (`plan-chat.txt`, `impl-chat.txt`) regardless of what the source files were called; the classification done in Step 1 determines which is which.

If the user provided two paths but Step 1's classification was ambiguous and resolved interactively, honor the resolved classification when naming the copies.

**Failure-mode header** (only when 3 attempts rejected) — prepend to `briefing.md` before writing:

```markdown
> ⚠️ This briefing did not pass automated validation after 3 attempts.
> Unresolved issues from the judges are listed below. Treat the content
> as a draft and verify before relying on it.
>
> **From code-judge:**
> - [list of remaining blockers]
>
> **From narrative-judge:**
> - [list of remaining blockers]

---

[then the final-attempt document content]
```

## Step 6 — Report to user

Print to the user (en-US):

- On success: `"Briefing saved: <absolute path to briefing.md>"` and a one-line summary like `"Document passed validation on attempt N. Inputs archived under inputs/."`
- On failure: `"Briefing saved with warnings: <absolute path to briefing.md>"` and `"3 attempts rejected. N unresolved issues — see header in file. Inputs archived under inputs/."`

## Edge cases

- **Not in a git repo** → abort early with: `"Not inside a git repository. Aborting."`
- **Skill or Agent tool invocation fails** → propagate the error verbatim and stop. Do not retry infrastructure failures; the retry loop is for content rejections only.
- **Judge returns malformed JSON** → treat as a `rejected` verdict with a single synthetic issue noting the parse failure, and continue the loop. If both judges return malformed JSON on the same attempt, abort with diagnostic output.
- **Branch name with slashes** (e.g. `feature/foo`) → replace `/` with `-` for the filename; keep the path component flat under the repo directory.
