# The skill description budget

Why long `description:` fields silently break skill triggering, and what to do about it.

## The short version

A skill's `description` is not free text. Every description in every installed skill is concatenated into a **skill listing** that sits in the system prompt on *every turn*. That listing has a hard character budget. When it overflows, Claude Code does not warn the model — it **deletes descriptions**, starting with the skills you invoke least, leaving only the name.

A skill with no description in the listing has nothing to match a request against. It stops triggering. Because it stops triggering, it stays at the bottom of the priority list, so its description never comes back.

Long descriptions do not make a skill trigger more reliably. Past the budget, they make *other* skills stop triggering, and eventually the fat skill itself.

## How the listing actually works

Verified against Claude Code v2.1.227.

### The budget formula

```
budget_chars = context_window × 4 × skillListingBudgetFraction
```

Defaults in the shipped binary: `skillListingBudgetFraction = 0.01`, bytes-per-token `= 4`, context-window fallback `= 200000`.

| Context window | @ 1% (default) | @ 2% | @ 3% |
| --- | --- | --- | --- |
| 200k | 8,000 chars | 16,000 | 24,000 |
| 1M | 40,000 chars | 80,000 | 120,000 |

`SLASH_COMMAND_TOOL_CHAR_BUDGET` overrides the whole calculation with a fixed character count.

### The per-entry cap

Each entry's `description` + `when_to_use` is truncated at **1,536 characters** regardless of budget (`skillListingMaxDescChars`). Anything past that is cut with an ellipsis, so the tail of a very long description may never be seen even when the listing fits.

### What gets evicted, and in what order

1. Entries already marked `name-only` via `skillOverrides` cost only their name.
2. **Bundled built-in skills are exempt** — their full descriptions are charged against the budget first and are never truncated. On a typical install they consume ~6,000 chars before any of your skills are considered.
3. Everything left is sorted by a priority function driven by **how recently and often you invoke it**, then descriptions are kept greedily until the budget runs out.
4. The remainder is listed as bare `- skill-name`.

The listing always contains every skill *name*. Only descriptions are sacrificed.

### The failure is silent to the model

The model receives a listing where some entries have descriptions and some do not. It has no signal that anything was removed. From its side, a stripped skill simply looks like a skill with nothing to say about when to use it — so it doesn't use it.

Claude Code writes a warning to the debug log, not to the transcript:

```
Skill listing over budget: N skills, X chars > Y budget — descriptions will be
truncated. Run /skills to disable some, or raise skillListingBudgetFraction in settings.
```

## Evidence from this marketplace

39 listed skills across the six plugins, **18,704 chars** of descriptions. Averages by plugin, as measured before the trim described in [Solutions](#solutions):

| Plugin | Skills | Chars | Avg |
| --- | --- | --- | --- |
| tlc | 11 | 6,763 | 614 |
| knowledgebase | 20 | 6,585 | 329 |
| engineer | 3 | 2,409 | **803** |
| utils | 2 | 1,646 | **823** |
| px-torre-core | 1 | 842 | **842** |
| comment-guardrails | 2 | 459 | **229** |

`comment-guardrails` is the control case: it routes two skills correctly in a quarter of the space `engineer` uses for three.

On a real install these plugins compete with personal skills and other marketplaces. Measured on one machine: 89 listed skills wanting 42,568 chars against a 40,000 budget. Result — **37 of 89 skills listed name-only**, including all three `engineer` skills, both `comment-guardrails`, all 20 `knowledgebase` books, and `px-torre-core`. The skills that kept their descriptions were the ones invoked most often, which is exactly the wrong outcome for standards skills that are supposed to fire on their own.

## Anatomy of a fat description

Where the characters actually go:

| Skill | Total | Quoted trigger phrases | Trailing `Do NOT use` | Remainder |
| --- | --- | --- | --- | --- |
| `engineer:test-principles` | 906 | 9 phrases, 193 (21%) | 101 (11%) | 612 |
| `engineer:pr-review-principles` | 807 | 8 phrases, 204 (25%) | 96 (11%) | 507 |
| `utils:jira-communication` | 838 | 4 phrases, 91 (10%) | 178 (21%) | 569 |

Two patterns dominate, and both are self-defeating.

### 1. Exhaustive bilingual trigger-phrase lists

`pr-review-principles` spends 204 chars quoting eight phrasings in Portuguese and English. The intent was to make matching more reliable. The effect is to push the listing over budget, at which point the entire description — including all eight phrases — is deleted.

Semantic matching does not need the phrase enumerated. It needs the *concept* named once. Three representative phrasings beat eight exhaustive ones, and cost a third as much.

### 2. Behavioural rules in the description

This is the bigger and less obvious waste. From `pr-review-principles`:

> "Silently ignores CODEOWNERS checks, CI status, coverage and dependency bots and anything else not arguing with a line of the diff. Answers and resolves before pushing, because a review bot ignores whatever lands after the push."

That is ~280 chars of behaviour specification — genuinely important rules that the skill must follow *once it is running*. It is paid for on every single turn, including the overwhelming majority of turns where the skill never fires.

> **The description's only job is routing. Anything describing how the skill behaves belongs in the body.**

A description that explains behaviour is paying always-resident cost for information that is only needed after invocation. That is precisely the cost progressive disclosure exists to avoid.

## What progressive disclosure does and does not cover

Measured across this marketplace's 41 skills:

| Level | Content | Size | Cost |
| --- | --- | --- | --- |
| **L1** | `description` frontmatter (39 listed) | 18,704 chars (~4,700 tok) | **always resident, every turn** |
| **L2** | `SKILL.md` body | 452,876 chars (~113k tok) | only when the skill is invoked |
| **L3** | `references/`, `scripts/` | 3,726,515 chars | only when the body points at them |

L1 is **0.45%** of all skill content, and this is the pre-trim measurement — see [What this marketplace now costs](#what-this-marketplace-now-costs) for where L1 landed. The disclosure mechanism is working as designed — 99.5% of that 4.2MB never enters context.

This is the key correction to the intuition that "the skills are eating my context": they are not. The bodies and references cost nothing at rest. The always-resident layer is only L1, and L1 is entirely descriptions. So every optimisation that matters here is an optimisation of description text.

### Where L2 disclosure *is* breaking down

Separate problem, worth tracking. Four skills carry large monolithic bodies with little or nothing pushed out to `references/`:

| Skill | Body | Refs |
| --- | --- | --- |
| `px-torre-core:inertia-parity-fix` | 36,736 chars (~9,200 tok) | 30,241 |
| `tlc:pr-review` | 22,000 | 0 |
| `engineer:pr-review-principles` | 12,466 | 0 |
| `knowledgebase:oracle` | 12,073 | 0 |

These cost nothing at rest but hit hard on every invocation. A body should read as a router — the procedure and its decision points — with detail, tables and examples in `references/` loaded only when a step needs them.

The clearest case was not the biggest one. `utils:gh-communication` kept its whole review-posting path — labels, alert mapping, comment anatomy, the batched API payload, worked examples — inline in the body, behind a route table whose other five rows all pointed at `references/`. Writing a PR description paid 10,000 chars for review-comment mechanics it never read. Moving that one path out cut the body 80% without changing a single rule.

## Solutions

Ranked by leverage. They compose; none of them conflict.

### 1. Raise the budget (immediate, no content changes)

```json
{ "skillListingBudgetFraction": 0.02 }
```

In `~/.claude/settings.json`. Doubles the allowance. On a 1M-context model that is 80,000 chars — comfortable for a 40k demand. On a 200k model it is only 16,000, so this alone will not save a large install.

Cost: the listing is resident on every turn, so raising the fraction is a real per-turn context cost. It is a ceiling raise, not a fix — pair it with trimming.

Requires a restart.

### 2. Trim descriptions to routing-only (the actual fix)

Target **≤ 300 chars**. The shape that works:

```
<what it is, one clause> + <when to use it, 2–3 representative phrasings> + <one short not-for clause>
```

Worked example — `engineer:pr-review-principles`, 807 → 237 chars:

**Before (807):**

> The standard for triaging and answering the review left on a pull request you opened — human reviewers and code-review bots (CodeRabbit, Releezy, Copilot, Sourcery) alike. Use whenever asked to deal with review feedback ("analisa os comentários do PR", "responde a revisão", "resolve as threads", "responder o CodeRabbit", "o que o revisor pediu", "triage the review", "answer the reviewer", "check the unresolved comments"), or when a session with an open PR receives new feedback. Silently ignores CODEOWNERS checks, CI status, coverage and dependency bots and anything else not arguing with a line of the diff. Answers and resolves before pushing, because a review bot ignores whatever lands after the push. Do NOT use for reviewing someone else's PR, or for opening one — that is engineer pr-principles.

**After (232):**

> Triage and answer the review on a PR you opened, from humans or bots (CodeRabbit, Releezy, Copilot, Sourcery). Use when asked to answer, triage or resolve review comments. Not for reviewing someone else's PR — that is pr-principles.

Nothing was lost. The CODEOWNERS/CI filtering rule and the answer-before-push rule moved into the body, where they are read at the moment they apply. The eight quoted phrases collapsed to the three verbs that carry the concept.

Applied across `engineer`, `utils` and `px-torre-core`: those 6 skills went from 4,897 chars to 1,730 — a **3,167-char** saving, every turn.

Do **not** do this to `tlc` — those skills are vendored from upstream with checksums pinned in `vendored.json`. Edit them and the next sync conflicts.

### 3. Let a hook carry the triggering, not the description

For skills that *must* fire on a recognisable class of request, description matching is the wrong mechanism — it is probabilistic and, as shown above, can be silently disabled. A `UserPromptSubmit` hook is deterministic: it inspects the prompt and names the exact skill.

`plugins/engineer/hooks/prompt-router.sh` does this for PR review triage, PR opening, and Jira communication.

The consequence for this document: **once a hook names a skill, that skill's trigger-phrase list is dead weight.** The four skills the router covers can drop their phrase enumerations entirely with zero loss in triggering, because the hook no longer depends on a keyword match winning.

This is the only solution that makes triggering *more* reliable while making the listing *smaller*.

### 4. Hide reference-only skills from the listing

```yaml
disable-model-invocation: true
```

Removes the skill from the listing completely — name and description — while keeping `/skill-name` working. Correct for material a human reaches for deliberately rather than something Claude should auto-apply.

`knowledgebase`'s 20 books were the candidate, and the flag is now set on all 20: 6,585 chars of reference material already routed by `/oracle`, now costing the listing nothing. Precedent was already in the repo — `knowledgebase:oracle` and `tlc:pr-review` both set this.

Tradeoff accepted knowingly: Claude can no longer pull in `refactoring-ui` on its own when a UI discussion would benefit. `/oracle` and `/<book-name>` still work, and unhiding is a one-line revert per book. If that autonomy matters more than the budget, leave them listed and trim their text instead — the same template boilerplate ("Knowledge base from…", "studying the book; or referencing its concepts") is worth about 1,100 chars across the 20.

### 5. Remove duplicate skills

A skill installed both personally (`~/.claude/skills/`) and via a plugin is listed twice and charged twice. Twelve personal skills duplicating `tlc` cost 6,504 chars on one machine for zero added capability.

Check for overlap by name between `~/.claude/skills/` and every enabled plugin.

### 6. `skillOverrides` for skills you cannot edit

```json
{ "skillOverrides": { "legacy-context": "name-only", "deploy": "off" } }
```

States: `on` · `name-only` · `user-invocable-only` · `off`. `/skills` writes it for you — `Space` cycles, `Enter` saves.

**Limitation that matters here: plugin skills are not affected by `skillOverrides`.** It only works on personal and project skills. For plugin skills the levers are `disable-model-invocation`, trimming, or uninstalling the plugin.

### 7. Scope by path where it applies

```yaml
paths: ["app/Nova/**", "resources/js/**"]
```

The skill is auto-loaded only when the work touches matching files. Narrows *when* a skill is eligible; it does not reduce its listing cost, so treat it as a precision tool rather than a budget one.

## What does not work

- **`when_to_use:`** — appended to `description` and counted against the same 1,536-char cap and the same budget. Moving trigger phrases there relocates the cost, it does not remove it.
- **Relying on the name alone** — a stripped entry still shows `- engineer:pr-review-principles`. In practice a bare name does not reliably win invocation mid-session against tools the model already has in hand.
- **Writing longer descriptions to fix weak triggering** — the failure mode this whole document describes. Past the budget it is strictly counterproductive.

## House rule

| Rule | Value |
| --- | --- |
| Description length | ≤ 300 chars |
| Hard ceiling per entry | 1,536 chars (`skillListingMaxDescChars`) |
| Trigger phrasings | 2–3 representative, not exhaustive; one language unless the other genuinely differs in vocabulary |
| Behavioural rules | body, never the description |
| `Do NOT use` clause | one short clause naming the sibling skill, or omit |
| Reference-only skills | `disable-model-invocation: true` |
| Must-always-fire skills | hook-routed; drop the phrase list |

At ≤300 chars, 39 skills cost 11,700 chars — inside a 1M-context default budget with room for a personal-skills collection alongside.

## What this marketplace now costs

Solutions 2 and 4 are applied. `tlc` is untouched — vendored, checksum-pinned.

| | Before | After |
| --- | --- | --- |
| Listed skills | 39 | 19 |
| **L1, always resident** | **18,704 chars** | **8,954 chars** |
| L1 excluding `tlc` | 11,941 | 2,189 |
| Worst single description | 906 | 295 |
| Over the 300-char house rule | 6 | 0 |

`tlc`'s 6,765 chars are now 76% of what remains. Every description this repo owns is inside the house rule.

The L2 pass moved detail into `references/` in five skills, so a body loads as a router and a run reads only the reference its step needs:

| Skill | Body before | After | Moved out |
| --- | --- | --- | --- |
| `utils:gh-communication` | 12,612 | 2,552 | `review-comments.md` |
| `px-torre-core:inertia-parity-fix` | 38,431 | 21,160 | `decisao-e-escopo.md`, `jira-report.md`, `exemplos-e-antipadroes.md` |
| `utils:jira-communication` | 10,437 | 5,306 | `tickets.md`, `comments.md` |
| `engineer:test-principles` | 16,178 | 13,099 | `review-mode.md`, `troubleshooting.md` |
| `engineer:pr-review-principles` | 12,976 | 8,357 | `examples-and-antipatterns.md` (worked rounds, reply wording, sources) |

`engineer:pr-principles` was left alone deliberately: at 10,919 chars it is one linear sequence — preflight, title, branch, body, open, report — with no section a run can skip. Splitting it would add a file read without removing a read.

## How to check

```
/doctor     # estimated listing cost and its biggest contributors
/context    # Skills row, after the budget is applied — what the model actually receives
/skills     # per-skill visibility; Space cycles state, Enter saves to settings.local.json
```

Re-measure this marketplace's L1 cost at any time:

```bash
python3 - <<'PY'
import pathlib, re
repo = pathlib.Path('plugins')
def desc(f):
    t = f.read_text(errors='replace')
    m = re.match(r'^---\r?\n(.*?)\r?\n---\r?\n', t, re.S)
    if not m: return '', False
    fm = m.group(1)
    hidden = bool(re.search(r'disable-model-invocation:\s*(true|yes|on|1)', fm, re.I))
    for l in fm.split('\n'):
        if l.startswith('description:'):
            return l[12:].strip().strip('"\''), hidden
    return '', hidden
rows = []
for f in repo.rglob('SKILL.md'):
    d, h = desc(f)
    if not h: rows.append((f.parent.name, len(d)))
rows.sort(key=lambda r: -r[1])
for n, c in rows:
    print(f'{c:5}  {n}{"   <-- over 300" if c > 300 else ""}')
print(f'\n{len(rows)} listed skills, {sum(c for _, c in rows):,} chars')
PY
```

## Sources

- [Claude Code — skills](https://code.claude.com/docs/en/skills): frontmatter reference, the 1,536-char cap, `skillOverrides`, and the "Skill descriptions are cut short" section
- [Claude Code — settings](https://code.claude.com/docs/en/settings): `skillListingBudgetFraction`, `skillListingMaxDescChars`
- [Claude Code — hooks](https://code.claude.com/docs/en/hooks): `UserPromptSubmit` and `additionalContext`
- Budget formula, eviction order and the bundled-skill exemption verified against the v2.1.227 binary
