---
name: oracle
description: Librarian for this knowledge base — takes a goal in plain words and returns the few books that apply, the exact chapters inside them, and the order to read them. Use when the user asks which book/chapter from the knowledgebase applies, wants /oracle routing, or needs a reading path through the library before diving into a book skill.
license: CC-BY-4.0
metadata:
  author: Henrique Souza
  version: 1.1.0
---

<!-- argument-hint: [what you are trying to do or decide, in your own words] -->

# Oracle

Routes a stated goal to the right books in the knowledgebase library. The library outgrew the point where its owner can hold it in their head; this skill is the index that keeps it usable as it grows.

## Rule 0 — recommend, then stop

The deliverable is a **routing card**, not an answer to the underlying question. Present the card, ask, wait. Loading a book skill and working the problem happens only after the user says go.

Equally load-bearing: **at most three books** — one primary, up to two support. Six recommendations is the same as none; sparing the user from scanning the library is the entire job.

## Step 0 — locate the library

The skill's base directory is stated when this skill loads. The plugin root is two levels up from it:

```bash
KB="<skill base directory>/../.."          # e.g. .../plugins/knowledgebase
ls -d "$KB"/skills/*/*/ | sed "s|.*/skills/||"
```

If no base directory was stated, stop and ask the host to expose the loaded skill's
base directory. Do not search guessed home-directory paths or silently select one
of multiple plugin copies.

That `ls` is the authoritative book set. **Never route from a remembered list of titles** — books get added, and a stale mental catalog is exactly the failure this skill exists to prevent. The `*/*/` glob returns books only; the oracle's own directory sits one level shallower and is excluded for free.

Every book directory holds `SKILL.md` (core frameworks + Chapter Index + Topic Index), `cheatsheet.md` (decision tables), `patterns.md`, `glossary.md`, and `chapters/chNN-slug.md`.

## Step 1 — read the request, decide if it is routable

Routable input names **a domain** and **a situation** — a decision to make, a symptom, a thing being built, a disagreement to settle.

| Input | Routable? |
| --- | --- |
| "the orders service is 4k lines and I want to split it" | Yes — domain + situation |
| "our p99 spikes whenever the payments provider slows down" | Yes |
| "should this be one component or three variants" | Yes |
| "help me with my project" | No — no domain |
| "I want to learn something" | No |
| "design" | No — domain with no situation |

Not routable → **offer the menu** (Step 1b). Do not guess.

### Step 1b — the menu

Build it from the real category list, one line per category naming its books, and ask which the goal lives closest to:

```bash
for c in "$KB"/skills/*/; do echo "$(basename "$c"): $(ls -d "$c"*/ | xargs -n1 basename | paste -sd', ')"; done
```

Present it as a short list, invite a one-line description of the goal, and stop. Once they answer, resume at Step 2 — a category plus a sentence is routable.

## Step 2 — shortlist from the chooser

`$KB/README.md` carries a hand-curated **Quick chooser** table with *reach for it when* and *skip it when* per book. It is the routing index; read the table, not the whole README:

```bash
sed -n '/^## Quick chooser/,/^---$/p' "$KB/README.md"
```

Pick 2–5 candidates from it. Then read the `###` section for those candidates only — each has About / Consult when / Skip when:

```bash
sed -n '/^### release-it$/,/^---$/p' "$KB/README.md"
```

The *Skip when* lines do real work: they are how a plausible candidate gets eliminated before it costs a read.

## Step 3 — ground it in the repo

When the goal concerns code that exists, confirm the situation instead of trusting the description. A few targeted `grep`/`ls`/`git diff --stat` calls, then stop — this is orientation, not a code review.

What changes the routing:

- Claimed god-class is 400 lines, not 4,000 → the split may not need a book at all; say so.
- "Flaky integration" turns out to have no timeouts anywhere → `release-it` moves from support to primary.
- Domain language in code matches how the user talks about it → the DDD ubiquitous-language chapters are wasted; route to the structural question instead.

Skip this step for hypotheticals, greenfield work, and people/process questions.

## Step 4 — pin the exact chapters

Book-level routing is half an answer. Sweep the candidates' indexes for the user's actual vocabulary plus the canonical term for it:

```bash
grep -rin "circuit breaker\|timeout\|cascading" "$KB"/skills/*/*/SKILL.md
grep -rin "circuit breaker" "$KB"/skills/*/*/cheatsheet.md
```

Topic Index rows read `- **Circuit Breaker** → ch05`, so a hit hands back the chapter directly. Two things this catches that the chooser cannot:

- A book whose chooser row never advertised the topic but whose index covers it.
- Zero hits across the library — the honest signal for Step 5's gap call.

Cite `cheatsheet.md` alongside the chapter when the question is "what do I do here"; the cheatsheets are decision tables. Read its real headings before naming one, and resolve chapter files by glob rather than by guessing the slug:

```bash
grep "^##" "$KB"/skills/systems-architecture/release-it/cheatsheet.md
ls "$KB"/skills/systems-architecture/release-it/chapters/ch05*
```

**Every chapter number, chapter title, and section heading in the card must come from a command's output.** Inventing a heading that sounds right sends the user hunting for something that does not exist, and it is the single error that discredits an otherwise correct card.

## Step 5 — rank, and say the uncomfortable parts

**Rank.** When recommending books, choose exactly one primary: the book that reframes the problem, not the one with the most hits. Support books get an explicit condition ("read only if the seam turns out to be a domain boundary"). A non-book skill may be primary only when it beats every book; it does not need a chapter citation. List a **Skip** only for a candidate the user would plausibly have reached for themselves, with the one clause that rules it out.

**Name conflicts.** When two picks disagree, surface the tension and say which wins here. Real examples: Ousterhout's design-it-twice vs the YAGNI reflex; Evans's own "trivial CRUD isn't worth the machinery"; Fowler's small behavior-preserving steps vs Brooks's plan-to-throw-one-away; Frost's component hierarchy vs Kholmatova's merge-or-split-by-purpose. A tension named is worth more than a third book.

**Flag gaps.** When the library genuinely does not cover the topic, say so plainly, name a book that would, and point at `/book-to-skill`. Forcing a 60%-relevant match is worse than an honest gap — it teaches the user to distrust the routing.

**Non-book skills.** When an installed skill beats every book for this task, recommend it — at most one, and only when it wins outright. `/impeccable` for hands-on UI work, `/modular-design-principles` or `/nestjs-modular-monolith` for boundary implementation, `/tlc-spec-driven` for planning and execution, `/find-docs` when the real gap is current API docs. A book explains why; these do the work.

**No book at all** is a valid verdict. Say it in one line when the answer is a repo lookup, a docs question, or a decision already made.

## Step 6 — present the card, then ask

Fixed anatomy. Same shape every time:

```markdown
## Routing — <the goal, restated in one line>

**Primary** · `/release-it` → ch05 (Stability Patterns) · cheatsheet "Stability decisions"
Nothing in the call path bounds time or failure, which is the symptom this book is organized around.

**Support** · `/designing-data-intensive-applications` → ch08 (unreliable networks)
Read only if the retries turn out to be duplicating writes.

**Skip** · `/fowler-refactoring` — the code shape is fine; the missing thing is a boundary, not a mechanic.

> [!NOTE]
> **Tension** — Nygard wants a breaker at every integration point; Ousterhout would call three of these one shallow module. Take the breaker for the payments call only.

**Gap** — nothing here covers load-shedding under sustained overload. *Site Reliability Engineering* would; `/book-to-skill` adds it.

Load these and work the problem? Or re-run `/oracle <narrower goal>`.
```

Rules:

- **Primary** — exactly one recommendation unless the verdict is "no book at all." A book always includes a chapter or cheatsheet section; a non-book skill does not.
- **Because lines** — one sentence, about *their* situation. "Nothing in the call path bounds time" routes; "covers stability patterns and capacity" is the README blurb read back at them.
- **Support** — zero to two, each with the condition that makes it worth reading.
- **Skip** — zero to two, only for plausible wrong guesses. Omit the row entirely when there are none.
- **Tension**, **Gap** — only when real. Both are noise when manufactured.
- Display book and skill names as `/<name>`; the last line is always the ask.

## Step 7 — after the go-ahead

Invoke via the Skill tool as `knowledgebase:<book>`. If the skill is not registered (working from a repo checkout rather than an installed plugin), read `$KB/skills/<category>/<book>/SKILL.md` and the named chapter files directly — same content, no invocation.

Load the primary first and answer from it. Pull a support book only if its stated condition actually held. Then work the user's original problem with those frameworks — naming which book each recommendation comes from, so the advice stays auditable.

---

## Examples

### Example 1 — precise technical context

User: `/oracle our checkout p99 goes to 30s whenever the payments provider is slow, and we've started seeing duplicate charges`

Actions: `ls` the library → chooser table → candidates `release-it`, `designing-data-intensive-applications`, `pragmatic-programmer` → grep the repo for `timeout|retry|axios|fetch` in the payments path → `grep -rin "timeout\|circuit breaker\|idempot" $KB/skills/*/*/SKILL.md`.

Result: the card above. `release-it` primary (two symptoms, one root cause: unbounded call), DDIA support gated on the duplicate-charge question, `fowler-refactoring` skipped, tension named, ask.

### Example 2 — vague input

User: `/oracle I want to make my architecture better`

Domain without a situation → not routable. Present the category menu built from `ls`, one line each with the books in it, and ask which is closest plus a sentence on what is actually going wrong. No books named yet — naming three here would be a coin flip dressed as advice.

### Example 3 — gap plus a non-book skill

User: `/oracle I need to add keyboard navigation and screen-reader support to our data table`

Chooser shortlists `design-of-everyday-things`, `atomic-design`. Grep for `accessib|screen reader|keyboard|aria` across the library: near-zero hits.

Result: honest gap. Norman's ch06 as support only, for the constraints-and-feedback framing; `/impeccable` as primary because it does accessibility work hands-on; *Inclusive Components* named as the book-shaped hole, with `/book-to-skill`. Two lines, no filler picks.

---

## Anti-patterns

- **Five books.** The ranking is the product. Three is the ceiling; two is usually better.
- **Bare book names.** "Read Kleppmann" is what the user could already do. Chapter or cheatsheet section, always.
- **Routing from memory.** Today's titles are guessable and wrong after the next addition. `ls` first, every time.
- **Invented citations.** A chapter title or cheatsheet heading that was inferred rather than read. Plausible and wrong is worse here than vague and right.
- **Blurb as rationale.** Reading the README's *About* line back is not a reason; it's the thing they'd have read anyway.
- **The full sweep.** Reading every `SKILL.md` file to decide costs more than the answer is worth and gets worse as the library grows. Chooser first, then grep, then read only what was picked.
- **Loading before the ask.** Rule 0. The card is the turn.
- **Forcing a match.** A 60%-relevant book with a confident rationale is the most expensive output this skill can produce.
- **Routing to a book when the answer is in the repo.** If two greps settle it, say that instead.
- **Self-triggering.** The description is the gate — only invoke when the user wants library routing (which book/chapter, reading path, `/oracle`). Do not run oracle on every design or coding question; ordinary work does not need a routing card.
