# Chapter 10: The Documentary Hypothesis

## Core Idea
The hypothesis: amid a wash of paper, a *small number* of documents become the critical pivots around which every project's management revolves — the manager's chief personal tools. The same handful recurs in any management task: what, when, how much, where, and who.

## Frameworks Introduced
- **The critical document set for a software project**:
  - **What: objectives** — needs, goals, desiderata, constraints, priorities.
  - **What: product specifications** — begins as a proposal, ends as the manual and internal documentation; speed and space specs are a critical part.
  - **When: schedule**
  - **How much: budget** — not merely a constraint: "one of the manager's most useful documents," because its existence *forces* technical and policy decisions that would otherwise be dodged.
  - **Where: space allocation**
  - **Who: organization chart** — intertwined with the interface spec, per **Conway's Law**: "Organizations which design systems are constrained to produce systems which are copies of the communication structures of these organizations." And since the first system design is almost surely not the right one, *the organization must be prepared to change as the design changes*.
- **The universality test**: a computer product needs objectives, specs, schedule, budget, org chart, space allocations, and the interlocked estimate–forecast–prices cycle; a university department runs on objectives, course descriptions, degree requirements, research proposals, class schedule, budget, space, staff assignments. "The concerns of any management task are what, when, how much, where, and who."
- **Why formal documents** (three reasons):
  1. **Writing forces the decisions** — only when one writes do the gaps appear and inconsistencies protrude; the hundreds of mini-decisions distinguish clear policy from fuzzy.
  2. **Documents communicate the decisions** — the manager will be continually amazed that policies he took for common knowledge are unknown to some team member; his fundamental job is keeping everyone going in the *same* direction, so his chief daily task is communication, not decision-making.
  3. **Documents give a data base and checklist** — periodic review shows where he is and what needs a change of emphasis.

## Key Concepts
- **Estimate–forecast–prices spiral** (hardware example): forecast needs specs + postulated prices; forecast quantities + design set unit costs; costs set prices. Prices below postulate → joyous success spiral; above → a disastrous spiral all hands must fight. The cycle disciplines — and can also cause ridiculous vacillation (the instruction counter that popped in and out of memory every six months; the best engineering manager served as "a giant flywheel").
- **The 20 percent fact**: only ~20% of an executive's time needs information from outside his head — the rest is communication (hearing, reporting, teaching, exhorting, counseling). That's why a handful of critical documents meets almost all data needs, and why the "management total-information system" vision misses the job.
- **Mini-documents**: even the smallest project's manager should write them at the start — the *tasks* of writing objectives, schedule, and organization are the same; only scale changes.

## Mental Models
- **Documents as friendly tools, not busywork**: approached knowingly from the beginning, the critical set sets direction crisply; approached grudgingly, it's a white tide.
- **Structure the org chart around the design you want** — Conway's Law runs both ways.

## Anti-patterns
- **Meetings-then-code**: debating structure verbally, then writing programs, with no written decisions to expose gaps.
- **Budget as pure constraint**: missing that the budget document is a forcing function for honest technical choices.
- **Frozen org chart**: keeping the organization fixed while the system design needs to change.

## Key Takeaways
1. Maintain the small critical set: objectives, specs, schedule, budget, space, org chart — what, when, how much, where, who.
2. Write it down to *make* the decision; the gaps only appear on paper.
3. Expect your "common knowledge" to be unknown to someone; documents lighten the communication load that is most of your job.
4. Review the documents periodically as your status data base and checklist.
5. Design the organization and the system together; Conway's Law will connect them whether you plan it or not.

## Connects To
- **Ch 6/7**: the workbook is the structure these documents live in; the manual is the "what: specs" grown up.
- **Ch 14**: schedule + milestone reports are the "when" document under control.
- **Ch 7**: organization chart ↔ interface definitions is Conway's Law operationalized.
