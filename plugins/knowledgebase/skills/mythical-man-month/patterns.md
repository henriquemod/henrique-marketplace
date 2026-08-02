# Patterns & Techniques — The Mythical Man-Month

## The 1/3–1/6–1/4–1/4 Schedule
**When to use**: scheduling any software task.
**How**: 1/3 planning, 1/6 coding, 1/4 component test + early system test, 1/4 system test with all components in hand. Apply to the whole task, never by scaling up a coding estimate.
**Trade-offs**: planning share is barely enough for a solid spec; resist donors raiding the testing half — it's the most mis-scheduled phase and its slips surface last.

## Rescheduling a Late Project
**When to use**: a milestone slips.
**How**: prefer (a) reschedule generously — "take no small slips" — or (b) trim the task formally and carefully. Add people only for genuinely partitionable work, pricing in training, repartitioning, and extra system test.
**Trade-offs**: rescheduling risks obsolescence; trimming risks scope fights — but silent trimming (hasty design, incomplete testing) happens anyway if you choose neither.

## The Surgical Team
**When to use**: organizing implementation at any scale beyond a few people.
**How**: per segment, one surgeon designs/codes/tests/documents; copilot mirrors him; administrator, editor, secretaries, program clerk, toolsmith, tester, language lawyer support. Scale by coordinating surgeons under a system architect.
**Trade-offs**: requires genuinely superior surgeons and support staffing that looks extravagant; buys conceptual integrity and a 7× cut in coordinating minds.

## Architecture / Implementation Split
**When to use**: any system with more designers than "a few resonant minds."
**How**: a small architecture team owns the complete external spec (the manual — what the user sees, nothing more); implementers own all internal design. Begin architecture, implementation, and realization in parallel.
**Trade-offs**: risks too-rich specs — bound the architect with the Ch 5 disciplines (suggest-not-dictate, value budgets).

## Value Budgeting
**When to use**: feature debates, especially in a second system.
**How**: assign every capability a price — "worth not more than m bytes and n microseconds per invocation" — at design time; enforce during implementation.
**Trade-offs**: crude numbers, but their absence is how ornamentation and obsolete refinements creep in.

## Spec Dissemination Kit
**When to use**: >1 team implementing one spec.
**How**: one/two-pen manual with dated quantized versions; one definition designated standard; weekly architects' conference + periodic supreme-court backlog sessions; telephone log of interpretation rulings distributed weekly; interface declarations shipped as compile-time includes; independent product-test group from day one; where possible, ≥2 simultaneous implementations.
**Trade-offs**: heavyweight; scale pieces down before dropping them — every dropped piece is a class of "the word didn't get passed" bugs.

## Project Workbook
**When to use**: project start — it cannot be retrofitted.
**How**: impose a tree structure on all documents the project will produce anyway; number everything; distribute by subtree; update promptly with change bars + a daily LIFO change summary (today: a shared repo/wiki with diffs).
**Trade-offs**: maintenance cost is real; the alternative is memos growing into inconsistent manuals.

## Size + Access Budgeting
**When to use**: memory/footprint-constrained systems.
**How**: budget resident space AND total space AND backing-store accesses per component; define each module's exact function with its size; keep a manager's kitty; get a performance simulator running early and listen to it.
**Trade-offs**: budgets without function definitions cause fence-throwing; budgets without access limits cause overlay/paging thrash.

## Quick and Squeezed Component Library
**When to use**: any project (Brooks: "every project").
**How**: maintain a notebook of good queuing, searching, hashing, sorting routines — two versions each: the quick and the squeezed. Build it in parallel with architecture (realization work).
**Trade-offs**: upfront effort; pays off in space-time trades made consciously instead of rediscovered.

## Plan to Throw One Away
**When to use**: new system concepts or new technology.
**How**: budget the first build as a pilot plant; plan the redesign from the start. Rising change-threshold as development proceeds.
**Trade-offs**: looks like planned waste; the alternative is delivering the throwaway to customers and paying in user agony and reputation.

## Design for Change
**When to use**: always, once the throwaway taught you change is constant.
**How**: modularize carefully; subroutine extensively; define and document intermodule interfaces precisely; standard calling sequences; table-driven techniques; high-level language; numbered versions with freeze dates.
**Trade-offs**: none Brooks accepts as excuses; the threshold question is *which* changes, not *whether*.

## Organize for Change
**When to use**: alongside design-for-change.
**How**: broadening assignments; technical cavalry of 2–3 top programmers; dual ladder with equal pay AND prestige (management→technical reassignment always carries a raise); cross-training managers and technologists; surgical teams reassignable as units.
**Trade-offs**: fights permanent sociological gravity; requires constant vigilance.

## System Test Discipline
**When to use**: integration and system debugging.
**How**: only debugged components enter; scaffolding budgeted (up to ~50% of product code): dummy components, miniature files, generators, analyzers; add ONE component at a time; rerun old cases (regression) each step; one person authorizes changes; purple-wire quick fixes — conspicuous, journaled, replaced by documented fixes in the next release; quantize test-bed updates large-and-rare.
**Trade-offs**: feels slow; bolt-it-together-and-try is faster only until the first interface bug.

## Milestone Control
**When to use**: any schedule you intend to keep.
**How**: knife-edge 100-percent-event milestones; PERT/critical-path network built early (its preparation is most of its value); milestone-vs-actual reports as meeting agendas; separate status-review from problem-action meetings; carry scheduled (PM-owned) and estimated (line-owned, untouched) dates; small Plans and Controls staff.
**Trade-offs**: chart upkeep needs dedicated staff; without it you learn about the lost year three weeks before the ship date.

## Documentation by Audience
**When to use**: any program product.
**How**: to *use* — nine-item prose overview (purpose, environment, domain/range, functions, formats, operating instructions, options, running time, accuracy), drafted before coding; to *believe* — shipped test cases (mainline / barely legitimate / barely illegitimate); to *modify* — structure graph, algorithm references, file layouts, pass structure, author's pitfall notes.
**Trade-offs**: 3–4 pages of discipline vs. the universal fate of undocumented products.

## Self-Documenting Source
**When to use**: always; greatest power in high-level languages.
**How**: merge docs into source — mnemonic names + version digits, declarations as a commented legend, labels mirroring the published algorithm, indentation as structure, paragraph comments for overview, literature references instead of restated algorithms.
**Trade-offs**: bulkier source; separate documentation *will* diverge — "the folly of maintaining independent files in synchronism."
