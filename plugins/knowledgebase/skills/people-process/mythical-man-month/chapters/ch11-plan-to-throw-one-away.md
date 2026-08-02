# Chapter 11: Plan to Throw One Away

## Core Idea
"**Plan to throw one away; you will, anyhow.**" The first system built is barely usable — the only management question is whether to plan the pilot system in advance or to sell the throwaway to customers. Accept change as a way of life, design the system *and the organization* for it, and understand maintenance as entropy that only redesign resets.

## Frameworks Introduced
- **The pilot plant**: chemical engineers scale lab → pilot plant → factory; programmers keep skipping the middle step and delivering the first thing built. For any new system concept or technology, the first system is a pilot: too slow, too big, awkward, or all three. Delivering it buys time "only at the cost of agony for the user, distraction for the builders while they do the redesign, and a bad reputation for the product that the best redesign will find hard to live down."
- **Change as a way of life** (Cosgrove): the programmer delivers *satisfaction of a user need*, not a tangible product — and both the need and the user's perception of it change as programs are built, tested, and used. Set a change threshold that rises as development proceeds (or no product ever appears), but prepare for the inevitable.
- **Plan the system for change**: careful modularization, extensive subroutining, precise and complete intermodule interface definitions, complete documentation of them, standard calling sequences, table-driven techniques; above all a **high-level language** and self-documenting techniques, plus compile-time incorporation of standard declarations. **Quantize change**: numbered versions, each with a schedule and a **freeze date** — later changes go into the next version.
- **Plan the organization for change**: keep people technically flexible via broadening assignments; keep 2–3 top programmers as a **technical cavalry**; fight the sociological barriers with a **dual ladder** of advancement (management vs. technical, corresponding rungs of equal salary *and prestige* — reassignment management→technical always carries a raise, never announced as demotion/promotion); send managers to technical refreshers, senior technical people to management training; surgical teams are the long-run answer (senior people build programs without loss of face, and whole teams can be reassigned intact).
- **Maintenance entropy** (Lehman & Belady): total modules grow linearly with release number, but *modules affected* grow **exponentially**. All repairs tend to destroy structure; eventually each step forward is matched by a step back and the system, though usable in principle, "has worn out as a base for progress" — a from-the-ground-up redesign is necessary. "Systems program building is an entropy-decreasing process… program maintenance is an entropy-increasing process."

## Key Concepts
- **Program maintenance ≠ hardware maintenance**: no deterioration repair — chiefly design-defect repair plus added function, mostly visible to the user. Total maintenance of a widely used program is typically **40 percent or more** of development cost, and rises with the number of users (more users find more bugs).
- **The 20–50 percent regression risk**: fixing any defect has a substantial chance of introducing another (the fix repairs the local, obvious failure; the far-reaching effects are overlooked; the repairer is usually not the author and often a junior). Consequence: maintenance needs far more system test per statement than any other programming — regression testing must approximate rerunning the entire test bank after each fix.
- **Campbell's release cycle**: old bugs reappear in a new release, new functions fail, things settle — then the bug rate climbs again as users reach a new plateau of sophistication and exercise the new capabilities fully.
- **The documentation-reluctance insight** (Cosgrove): designs go undocumented not from laziness but because the designer must defend every documented decision he knows to be tentative — a threatening organization gets documentation only when it is completely defensible.

## Mental Models
- **Two steps forward, one back** — maintenance; **one forward, one back** — old age. Read a system's release history to see which regime you're in.
- **The throwaway is tuition**: what you learn on the pilot (what generalizes, what doesn't) is what a senior architect's "two systems under his belt" (Ch 5) means.

## Anti-patterns
- **Selling the pilot**: promising the first-built system to customers on a schedule that demands delivery of the first thing built.
- **All plans tentative** (Cosgrove taken too far): programming groups' common failing is too *little* management control, not too much.
- **"Too valuable to program"**: hoarding senior people in management and prestige-starving the technical ladder.
- **Fix-and-ship without regression**: trusting a local fix in a system whose structure the last hundred fixes already eroded.

## Key Takeaways
1. Budget the pilot system explicitly; you will build it either way — choose who suffers.
2. Raise the change-acceptance threshold over time, but design structure, interfaces, and versions for change from the start.
3. Freeze dates + numbered versions turn chaos into quantized change.
4. Make the technical ladder genuinely equal — pay, prestige, office — and keep a technical cavalry ready.
5. Plan for maintenance at 40%+ of development, growing with users, and schedule the eventual redesign before entropy schedules it for you.

## Connects To
- **Ch 5**: the second system is what you build *after* the throwaway teaches you.
- **Ch 13**: quantized updates and change control during system test.
- **Iterative/agile development (external)**: this chapter is the 1975 seed of build-to-learn thinking.
