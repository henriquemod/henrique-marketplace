---
name: comment-audit
description: Sweeps a whole repository for comment debt and returns a ranked worklist — commented-out code, attribution and banner noise, TODOs with no ticket, comments referencing specs and task IDs that no longer exist, and change narration left behind by past agents. Use when the user says "audit the comments", "how bad are the comments in this repo", "find the comment debt", "clean up old comments", "find dead spec references", or invokes /comment-audit. One-shot report over the repository, not the diff; applies no fixes.
license: CC-BY-4.0
metadata:
  author: Henrique Souza
  version: 1.0.0
---

<!-- argument-hint: [optional: path to limit the sweep — defaults to the repo root] -->

# Comment Audit

Repo-wide sweep for comment debt, judged against [`../../standards/comment-standard.md`](../../standards/comment-standard.md). `/comment-review` judges a diff; this judges everything that is already merged.

## Rule 0 — report only, and rank it

The deliverable is a ranked worklist. Change nothing. A repo-wide comment cleanup is a large, review-hostile diff, and the user decides which classes are worth one.

Rank by **cost to a future reader**, not by count. A hundred banner comments are cosmetic; three comments pointing at a spec that no longer exists will actively mislead the next person — or the next agent — into believing there is context they cannot find.

## Step 1 — scope the sweep

```bash
git ls-files | wc -l
```

Restrict to source files. Exclude prose (`*.md`, `*.mdx`, `*.markdown` — specs, READMEs, plans), vendored, generated, and dependency trees — `vendor/`, `node_modules/`, `dist/`, `build/`, `*.min.*`, lockfiles, migrations that are generated, and anything with a `DO NOT EDIT` marker. Markdown headings, lists, and HTML comments are not code comments; grepping them as debt is a false positive. Say in the report what you excluded.

If a path argument was given, sweep only that.

## Step 2 — grep the mechanical classes

These classes are detectable. Run them; count hits per class and per file.

```bash
# Pathspecs: skip prose. Reuse on every grep below.
EXCL=":(exclude)*.md :(exclude)*.mdx :(exclude)*.markdown"

# dangling spec references — the highest-cost class
git grep -nIiE '(^|[[:space:]])(//|#|\*|--)[[:space:]]*.*((task|phase|step|stage|req|ac)[[:space:]_-]?[0-9]+(\.[0-9]+)?|per the (plan|spec|design)|as requested|see the spec|plan\.md|spec\.md)' -- . $EXCL

# change narration — belongs in the commit message
git grep -nIiE '^[[:space:]]*(//|#|\*|--)[[:space:]]*(changed|updated|now |previously|used to|was |renamed|refactored|moved|removed|added) ' -- . $EXCL

# TODO/FIXME with no ticket and no link
git grep -nIE '(TODO|FIXME|HACK|XXX)' -- . $EXCL | grep -viE '[A-Z]{2,}-[0-9]+|#[0-9]+|https?://'

# commented-out code
git grep -nIE '^[[:space:]]*(//|#|--)[[:space:]]*(if|for|while|return|function|def |class |const |let |var |public |private |echo |print|\$[a-zA-Z_]+[[:space:]]*=|[a-zA-Z_]+\()' -- . $EXCL

# attribution
git grep -nIiE '@author|@date|@version|^[[:space:]]*(//|#|\*)[[:space:]]*(added|created|modified|written|generated) by' -- . $EXCL

# banners and dividers
git grep -nIE '^[[:space:]]*(//|#|\*|--)[[:space:]]*[=*#~_-]{6,}' -- . $EXCL

# redundant docblock tags — a type restated in prose
git grep -nIE '@param[[:space:]]+(string|int|integer|bool|boolean|float|array|number|object|void)[[:space:]]+\$?[a-zA-Z_]+[[:space:]]*$' -- . $EXCL
```

Adjust the comment markers to the languages actually present. Report counts, not hit dumps.

## Step 3 — sample the class grep cannot find

**Obvious** comments — the ones that restate the code — are the largest class in every codebase (30.8% of comments in the largest labelled study) and no regex finds them. Do not pretend otherwise.

Sample instead: take the 5–10 files with the highest comment-to-code ratio, read them, and judge with the earning test.

```bash
git ls-files '*.php' '*.ts' '*.py' | while IFS= read -r f; do
  c=$(grep -cE '^[[:space:]]*(//|#|\*|--)' "$f" 2>/dev/null)
  t=$(wc -l < "$f")
  [ "$t" -gt 40 ] && [ "$c" -gt 0 ] && echo "$((c * 100 / t))% $c/$t $f"
done | sort -rn | head -15
```

Report the sampled rate as an estimate, labelled as an estimate, with the sample size. An honest "≈30% of comments in the 8 files sampled fail the earning test" is worth more than a precise count of the classes that happen to be greppable.

## Step 4 — the report

Fixed shape:

```markdown
## Comment audit — <repo>, <N> source files (<what was excluded>)

| Class | Hits | Cost | Worst files |
| --- | --- | --- | --- |
| dangling spec reference | 14 | misleads | app/Payments/*.php (9) |
| change narration | 61 | noise | resources/js/checkout/ (22) |
| untracked TODO | 38 | permanent debt | spread |
| commented-out code | 27 | rot | app/Legacy/ (19) |
| banner / attribution | 112 | cosmetic | spread |
| obvious (sampled) | ≈30% of 8 files read | reading tax | — |

**Worklist, highest cost first**

1. **14 dangling spec references** — `app/Payments/GatewayClient.php:88` cites "Task 3.2", `:104` cites "Phase 2". The spec never merged; a reader goes looking for context that does not exist. Delete, or restate the constraint inline. One file, ~20 minutes.
2. **27 commented-out blocks** — `app/Legacy/OrderSync.php` is 40% dead code in comment form. Delete; git has it.
3. **38 untracked TODOs** — a file's first untracked TODO is removed less than 5% of the time. Triage into Jira or delete.
4. …

**Estimated total: -<N> comment lines.**
```

Then ask which classes to act on. Nothing gets edited before that answer.

## Step 5 — if the user says go

One class per commit. Never mix classes, and never mix a comment cleanup with a behavior change — a reviewer cannot skim a 400-line diff that does both. Suggested order: dangling references, then commented-out code, then narration, then noise. Leave the sampled "obvious" class for last; it is the one that needs judgment per line rather than a sweep.

## Never touch

Same exclusion list as the standard: lint and type pragmas, license headers, generated-file markers, parser-read directives and annotations, published docblocks, `ponytail:` markers. In a repo-wide sweep these are exactly what a careless regex catches, so verify before deleting anything that matched a bulk grep.

## Anti-patterns

- **Dumping grep output.** A thousand hit lines is not an audit. Counts, worst files, ranked worklist.
- **Ranking by count.** Banners always win on count and matter least.
- **Claiming a precise number for "obvious".** It is a sample. Label it as one.
- **Fixing while auditing.** Rule 0. The report is the turn.
- **One giant cleanup commit.** Unreviewable, and it buries any real change made alongside it.
- **Trusting a bulk grep.** Every deletion gets eyes on the actual line first.
