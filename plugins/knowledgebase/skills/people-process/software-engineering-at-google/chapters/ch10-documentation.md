# Chapter 10: Documentation

## Core Idea
Documentation improves when it's treated like code — owned, source-controlled, reviewed, bug-tracked, and woven into the existing developer workflow — and written for a deliberately identified audience rather than for the author.

## Frameworks Introduced
- **Documentation Is Like Code**: docs are a tool written in another language (usually English), and should get the same engineering treatment.
  - When to use: any documentation expected to outlive a few months.
  - How: give it internal policies/rules, source control, clear owners, change reviews (changing with the code it documents), tracked issues, periodic evaluation, and — where tooling allows — measurement of accuracy/freshness.
  - Why it works / failure mode: leveraging existing workflows (bugs, changelists, reviews) makes maintenance natural; the wiki failure mode is ownerless, duplicated, obsolete pages nobody can fix.
- **The five document types**: reference documentation (including code comments), design docs, tutorials, conceptual documentation, landing pages.
  - When to use: before writing — each document should have a singular purpose; if content doesn't fit the WHAT, it belongs in another document.
  - How: reference = complete and single-sourced from code comments (API comments vs. implementation comments serve different audiences); design docs = goals, implementation strategy, key decisions with trade-offs and alternatives, reviewed for security/i18n/storage/privacy; tutorials = numbered, user-action-only steps assuming zero domain knowledge; conceptual = clarity over completeness, imparting understanding; landing pages = pure traffic cops of links.
- **Know Your Audience**: identify a primary audience (experience level, domain knowledge, purpose) before writing, and distinguish *seekers* (know what they want — serve with consistency) from *stumblers* (vague idea — serve with clarity, overviews, and TL;DR statements), plus customers vs. providers (keep their docs apart).
  - When to use: at the start of every document.
  - How: write to where you once stood, minus your current domain knowledge; write long to capture everything, then edit short ("If I had more time, I would have written you a shorter letter" — Pascal).
- **WHO/WHAT/WHEN/WHERE/WHY framing**: answer the non-HOW questions in the first two paragraphs.
  - When to use: framing any technical document (engineers default to jumping straight to HOW).
  - How: WHO = named audience; WHAT = the document's purpose (misfit content moves elsewhere); WHEN = creation/review date; WHERE = where it lives (prefer version control beside the code; move Google-Docs collaborations to a permanent owned home once they become historical record); WHY = expected takeaway, set in the intro and verified against the summary.
- **Three documentation reviews**: technical review for accuracy (subject-matter expert), audience review for clarity (someone unfamiliar with the domain), writing review for consistency (technical writer).
  - When to use: any doc; add more review types as profile/external exposure grows. One reviewer beats none.
- **Freshness dates**: embedded metadata recording owner and last-reviewed date, with automated email reminders when stale.
  - When to use: any owned document set; a "Last reviewed by..." byline measurably increased adoption.

## Key Concepts
- **Documentation**: every supplemental text an engineer writes to do their job — standalone docs *and* code comments (most Google documentation is comments).
- **Canonical documentation**: the designated primary source on a topic; consolidate or deprecate competitors (go/ links and in-source placement promote canonicalization).
- **Seekers vs. stumblers**: readers who know what they want (need consistency) vs. readers who don't (need clarity).
- **API vs. implementation comments**: API comments assume less and omit design/implementation detail; implementation comments may assume domain knowledge but should still record the why.
- **g3doc**: Google's framework embedding Markdown docs beside source, so code and docs update in one change.
- **Conceptual documentation**: overview docs that trade completeness (and occasionally strict accuracy) for understanding of common usage.
- **Completeness / accuracy / clarity**: the three parameters of good documentation — you rarely get all three; a good document is one doing its single intended job.
- **Landing page**: a purpose-labeled page of links only — "if it's doing more than being a traffic cop, it is not doing its job."

## Mental Models
- Think of documentation like testing in the late 1980s: everyone agrees it matters, organizational recognition lags — the fix is workflow integration, not exhortation.
- Think of a document as written once but read hundreds or thousands of times: the upfront cost amortizes across all future readers (and future-you).
- If comments are the unit tests of documentation, conceptual documents are the integration tests.
- Use writing as a design probe: if you can't explain an API succinctly (a file comment's first paragraph or two), the API is probably badly designed — split it.
- In docs, deliberate redundancy helps: introduce and summarize the point up front, then argue it in detail — buried points get lost.

## Anti-patterns
- **Writing only for yourself**: your assumptions fail for a wide audience, and at scale even a few lost readers is a large cost.
- **Monolithic wiki pages**: multi-purpose, multi-dozen-screen pages with broken links serve no one — one purpose per document.
- **Mixing customer and provider docs**: design rationale and implementation details in an API reference burden users who should never need them.
- **Numbering system actions in tutorials**: number only user actions, combine atomic operations, show exact commands — an error on "step 4" you never told the user to prepare for is infuriating.
- **Ownerless documents**: GooWiki's fixers weren't its users and its users couldn't fix it; ~90% of pages had no views or updates when it was deprecated.
- **Assigning technical writers to single important teams**: teams document themselves fine; it doesn't scale and creates the perverse incentive "become important and your engineers won't have to write."
- **Boilerplate comment sections ("Returns:", "Throws:")**: postconditions, parameters, and errors are interdependent — one prose sentence is clearer than artificial sections.

## Worked Example
The Google Wiki (GooWiki) case study. Early Google shared one wiki: no owners, no add-a-doc process, a flat namespace. Results at scale: 7–10 competing, mostly unmaintained documents on setting up Borg; new users who hit broken docs couldn't confirm or fix them, while the people able to fix them no longer read them. Documentation became Google's #1 developer complaint on annual surveys. The fix was treating docs as code: moved under source control with owners and canonical in-tree locations, errors filed in the bug tracker, changes sent through code review, Markdown lowering the editing bar, then g3doc putting docs beside source so code and documentation could change in the same changelist. Skeptics predicted the higher bar (reviews, owners) would kill the "bastion of freedom of information"; instead the documents got better — engineers started fixing docs themselves and sending changelists to the technical-writer owners. The follow-on Developer Guide Library case shows the endgame: cross-API guides in a dedicated docs depot, canonical via go/ links (go/cpp), absorbing competing documents over time.

## Key Takeaways
1. Treat docs as code: source control, owners, reviews, tracked bugs, freshness dates — ride the existing engineering workflow instead of inventing a new one.
2. Identify your primary audience before writing, and design for seekers (consistency) and stumblers (clarity, TL;DR up front) explicitly.
3. One document, one purpose; pick which of completeness/accuracy/clarity the document's job demands and sacrifice the others knowingly.
4. Answer WHO, WHAT, WHEN, WHERE, WHY in the first two paragraphs; every document needs a beginning, middle, and end.
5. Single-source reference docs from code comments; start file comments with the API's purpose, "noun" class comments, and open function comments with an indicative verb so seekers can scan.
6. Write the tutorial when you join the team — you're the last person who'll ever see the project with fresh eyes; number only user actions.
7. Deprecate dead docs or mark them obsolete with a pointer to the replacement — even "This no longer works!" beats authoritative-looking rot.
8. Spend technical writers on cross-API-boundary docs where they challenge team assumptions, not on work teams can do themselves.

## Connects To
- **Ch 3 (Knowledge Sharing)**: go/ links and canonical docs are the discoverability infrastructure this chapter builds on.
- **Ch 8 (Style Guides and Rules)**: comment-style rules and "optimize for the reader" apply identically to prose; the C++ style guide is the proto-example of an owned, canonical document.
- **Ch 9 (Code Review)**: doc changes ride the same review process; reviewer confusion signals docs (or code) need work.
- **Ch 11 (Testing overview)**: docs today mirror testing decades ago — the same cultural-adoption playbook applies.
- **Ch 17 (Code Search)**: in-source docs are discoverable because Code Search surfaces definitions and their g3doc alongside.
