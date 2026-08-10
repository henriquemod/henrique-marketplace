# Chapter 9: Code Review

## Core Idea
Code review at Google is a mandated precommit process whose primary value isn't catching bugs — it's ensuring comprehension, consistency, team ownership, and knowledge sharing at scale, kept viable by small changes, single reviewers, fast feedback, and heavy automation.

## Frameworks Introduced
- **The three approval "bits"**: every change needs (1) an LGTM from any engineer for correctness and comprehension, (2) approval from an owner of the directory, (3) approval from someone with language readability.
  - When to use: designing any review process meant to scale — separate what one gatekeeper conflates.
  - How: bits combine in any way; one person often holds all three (fast path), and authors can self-satisfy ownership/readability, needing only a peer LGTM. Multi-approver reviews usually run two-step: peer LGTM for correctness first, then owner/readability approval focused on maintainability ("Will this be hard to maintain? Does it add to my technical debt?").
  - Why it works / failure mode: separating roles gives flexibility and lets each reviewer focus; conflating them into a small gatekeeper caste bottlenecks the org.
- **The six benefits of code review**: checks correctness; ensures comprehension; enforces consistency; psychologically promotes team ownership; enables knowledge sharing; provides a historical record.
  - When to use: when justifying (or right-sizing) the cost review imposes on velocity.
  - How: note that correctness is *not* the primary benefit at Google — comprehension over time and scale is; static analysis increasingly covers correctness anyway.
- **OWNERS files (distributed ownership)**: per-directory files listing engineers with stewardship (approval rights + responsibility) over that subtree, hierarchically additive up the directory tree.
  - When to use: when a team grows past "everyone can touch everything."
  - How: keep lists small and focused; grant ownership on knowledge, not as an initiation rite; departing members yield ownership promptly. Root-OWNERS members double as global approvers for large-scale changes, and the files serve as findable documentation of responsibility.
  - Why it works / failure mode: no central registration authority — a new OWNERS file suffices; it has scaled to tens of thousands of engineers on billions of lines. Naming regret: "stewards" would have been a better word than "owners."
- **Best practices for a nimble process**: be polite and professional; write small changes (~200 lines); write good change descriptions; keep reviewers to a minimum (usually exactly one); automate where possible.
  - When to use: whenever review is generating friction — the problem is usually the implementation, not review itself.
  - How: respond within 24 working hours (or say you've seen it); don't drip-feed piecemeal comments; treat every reviewer comment as a TODO to address (not necessarily accept); use "PTAL" to civilly propose alternatives; first description line is prime real estate; presubmits run tests/linters/formatters before a reviewer ever sees the change.
- **Four types of code review**: greenfield reviews; behavioral changes/improvements/optimizations; bug fixes and rollbacks; refactorings and large-scale changes.
  - When to use: to calibrate what each review must focus on.
  - How: greenfield = verify API matches the already-approved design, full test coverage, OWNERS, comments (never re-litigate design in review); behavioral = test revisions required, benchmarks for optimizations, celebrate deletions; bug fix = fix only the named bug plus a test that catches it; LSC = review only what's specific to your code, never veto the tool, and don't expand scope on the human running hundreds of changes.

## Key Concepts
- **LGTM ("looks good to me")**: the permission bit meaning the code does what it claims and is understandable; only one is required by default.
- **Precommit review**: review that happens before code lands in the codebase.
- **Code is a liability**: like airplane fuel, code has weight; "If you're writing it from scratch, you're doing it wrong!" — reuse and dedupe first.
- **Readability (approval)**: certification that code follows a language's agreed style/best practices, granted only to engineers who completed the readability process.
- **Ownership**: stewardship of a codebase section in the company's interest — approval rights plus responsibility to understand the code or know who does.
- **Presubmit**: automated checks run when a change is sent for review, rejecting broken changes before a human sees them.
- **Rollback**: a change that reverts a prior change to a known state — created in seconds but still reviewed; demands all changes be small and atomic.
- **Shift left**: catching defects at the earliest possible stage, where fixing is cheapest; review is one layer of defense-in-depth, not a panacea.

## Mental Models
- Defer to the author on approach (propose alternatives only for comprehension or functionality gains), but treat comprehension questions with "the customer is always right" — every confused reviewer predicts many confused future readers.
- Approve changes that *improve* the codebase rather than waiting for consensus on a "perfect" solution — perfect is the enemy of shipped.
- Let the process be the "bad cop" so the reviewer stays the "good cop": mandated critique depersonalizes criticism ("you are not your code").
- Think of each review as writing history: the description and comments are the record future code archeologists (and Code Search) will rely on.
- The most important LGTM is the first one; each additional reviewer adds sharply diminishing value at real cost.

## Anti-patterns
- **Re-litigating design decisions in code review**: design was settled in design/API review; review is too late and the wrong venue.
- **Massive changes**: hard to review, delay everything behind them, hard to bisect for bugs, dangerous to roll back; reviewers may rightly reject them as too large.
- **Reviewer pile-on / seeking unanimous consent**: cost of extra reviewers quickly outweighs their insight; if multiple reviewers, give each a distinct focus.
- **Piecemeal feedback**: nothing annoys an author more than fixing round one and then receiving unrelated round-two nits.
- **Scope-creep on bug fixes**: bundling other issues bloats the review and breaks regression testing and rollback.
- **Vetoing or nitpicking LSC tooling in individual reviews**: the process was already reviewed; per-team vetoes would make org-wide change impossible — escalate tool concerns out of band.
- **"Bug fix" as a change description**: useless to reviewers and future archeologists; the first line is the summary everyone will see forever.

## Worked Example
The chapter walks the canonical Google review flow end to end: an author snapshots a change into Critique, producing a diff; automated presubmits and self-review run first (rejecting problems before any human is emailed); the author mails the change to a reviewer; the reviewer comments on the diff (some comments requiring resolution, some FYI); author and reviewer iterate over snapshots until LGTM. Then the flexibility of the three bits shows: a tech lead who owns the project and holds language readability ships with just one peer LGTM, while an intern submits the identical change to the same directory by adding approval from an owner with readability — same process, permissions composed differently. The numbers that make it scale: changes target ~200 lines (35% touch a single file), nearly all reviews have exactly one reviewer, and initial feedback is expected within a day.

## Key Takeaways
1. Split review authority into correctness/comprehension (LGTM), ownership, and readability bits — flexibility comes from composing them, speed from one person often holding all three.
2. Keep changes near 200 lines and atomic; small changes get reviewed in a day, bisect cleanly, and roll back safely.
3. One reviewer is the default; add more only with distinct focuses — the first LGTM carries almost all the value.
4. Give feedback within 24 working hours, all at once, professionally; authors treat every comment as a TODO and use PTAL to negotiate alternatives.
5. Automate everything mechanical via presubmits so humans review substance, not formatting.
6. Write descriptions for posterity: a strong summary first line plus the what-and-why — reviews are historical record, not just gatekeeping.
7. Fix only the bug in a bug fix, and always add the test that would have caught it.

## Connects To
- **Ch 3 (Knowledge Sharing)**: readability certification and review-as-mentorship are the knowledge-distribution channels described there.
- **Ch 8 (Style Guides and Rules)**: readability approvers enforce the style canon; formatters/presubmits remove style nits from review.
- **Ch 19 (Critique)**: the tool built around this process.
- **Ch 20 (Static Analysis) & Ch 22 (Large-Scale Changes)**: presubmit analysis and machine-generated-change review are elaborated there.
- **Shift-left / defense-in-depth (McConnell, IBM inspection studies)**: early-defect-detection economics underpinning precommit review.
