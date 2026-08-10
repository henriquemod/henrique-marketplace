# Chapter 15: Deprecation

## Core Idea
Code is a liability, not an asset — only the functionality it delivers has value — so orderly migration away from and removal of obsolete systems (deprecation) is essential software engineering. Removal is often harder than building, because Hyrum's Law guarantees users depend on the old system in ways nobody planned.

## Frameworks Introduced
- **Advisory vs. Compulsory deprecation**: Deprecation is a continuum from "we hope this dies someday" to "gone on this date"; treat the two ends as distinct tools.
  - When to use: choosing how to run any deprecation effort.
  - How: *Advisory* — no deadline, no dedicated resources; useful to advertise a new system and attract early adopters, but only drives self-migration when the replacement's benefits are transformative, not incremental. The new system must be production-ready, not beta. *Compulsory* — a removal deadline plus a dedicated expert team (usually the one removing the old system) that does the migrations, builds tooling, and is empowered to break noncompliant users after sufficient warning.
  - Why it works: localizing migration expertise in one staffed team scales; incentives align because that team wants the old system gone. Failure modes: a warning-and-walk-away advisory never finishes (existing usage gravitationally attracts new usage); an unstaffed compulsory deadline reads as an unfunded mandate and breeds friction — and a deadline the last critical-infrastructure user can veto isn't really compulsory.
- **Actionable + Relevant warnings**: Every deprecation warning must pass two tests before it ships.
  - When to use: any programmatic deprecation marking.
  - How: *Actionable* — an average engineer can practically perform the indicated fix (named replacement call, concrete migration steps). *Relevant* — it surfaces when the user is performing the action (while writing the code, not weeks after submit; migration email months before turndown, not the weekend prior). Enforce via targeted tooling: mark symbols liberally, but surface warnings only on newly changed lines (ErrorProne/clang-tidy style); reserve intrusive dependency-graph warnings for actively-staffed compulsory efforts.
  - Why it works: prevents alert fatigue — transitively-propagated warnings pile up until users ignore all of them.
- **Deprecation tooling triad — discovery, migration, backsliding prevention**:
  - When to use: structuring the mechanics of any deprecation project.
  - How: *Discovery* — find who uses the system and how: static analysis (Code Search, Kythe), production logging/runtime sampling for dynamic deps, the global test suite as an oracle for remaining references, and planned outages of increasing frequency/duration (or renaming implementation-only symbols) to shake loose unknown dependents. *Migration* — the same LSC code-generation and review tooling used for any large-scale change. *Backsliding prevention* — micro: static analysis at review time flags new calls to `@deprecated` symbols with owner-controlled messaging (sometimes push-button fixes); macro: build-system visibility allowlists block new dependencies and are automatically pruned as users migrate.
- **Design for deprecation**: Plan a system's decommissioning at design time, like a nuclear plant with decommissioning funds allocated up front. Ask: how easily can consumers migrate to a replacement? How can parts be replaced incrementally? And don't start projects your organization isn't committed to supporting for its lifetime — once built, the only options are support it, carefully deprecate it, or let it break.

## Key Concepts
- **Deprecation**: The process of orderly migration away from, and eventual removal of, obsolete systems.
- **Code as liability**: Functionality is the asset; the code carrying it is cost — maximize functionality per unit of code, and the cheapest gain is deleting what's no longer needed.
- **Obsolete system**: One demonstrably superseded by a replacement with comparable functionality — age alone (e.g., decades-refined LaTeX) never justifies deprecation.
- **Hyrum's Law (applied)**: More users means more unforeseen usages that merely "happen to work," making removal — the ultimate behavior change — shake loose unexpected dependents.
- **Advisory ("aspirational") deprecation**: Hoping clients migrate, with no deadline or enforcement — "hope is not a strategy."
- **Compulsory deprecation**: Deadline-backed removal run by a staffed expert team with authority to break stragglers.
- **Alert fatigue**: Warnings accumulating (especially transitively) until users ignore them all — borrowed from health care.
- **Backsliding**: New uses of the system being removed appearing faster than old ones are migrated — whack-a-mole that demoralizes the deprecation team.
- **Abandoned project**: Actively used but ownerless software, often left behind by owners who moved to the successor; it won't fade away on its own.

## Mental Models
- Think of maintaining two systems for one function as compound debt: interop shims, mutual dependencies, and a drag on the new system's evolution (it must stay compatible with the old) — costs that are diffuse, hard to measure, and easy to underestimate.
- Think of deprecation capacity like road paving: everyone loves fresh pavement, but close every road at once and nobody moves — pick few projects, focus crews, finish them.
- Prefer in-place, incremental evolution over full replacement: whole-new-system migrations are extremely expensive and routinely underestimated; incremental refactoring keeps the system running while delivering value in chunks.
- Treat removal as a change like any other: customers' own test suites are the safety net proving the old system's removal won't hurt them.
- Expect the "deprecated vs. not-yet-ready" trap (the old Google joke that there are two ways to do anything): during migration, users need documentation, signposts, and expert help to know which side to stand on.

## Anti-patterns
- **Mark-and-walk-away**: A deprecation warning without staffed migration slightly reduces new uses but almost never moves existing users.
- **Unfunded compulsory mandates**: Deadlines without a team doing the work push migration costs onto customers as "running to stay in place," creating resentment and stalled deprecations.
- **Delegating deprecation to the system's users**: Degenerates into advisory mode and never organically finishes; the alternative — never deprecating — commits you to maintaining everything forever.
- **Deprecation as a side project**: Against competing priorities it always loses; removal must be the owning team's primary goal (important-not-urgent cleanup is, however, a good use of 20% time).
- **All-or-nothing milestones**: If the only milestone is "lights out," the team feels no progress and the final step goes unnoticed (by then there are no users); celebrate incremental wins like deleting a key subcomponent.
- **Warning on everything**: Naive tooling floods engineers and triggers alert fatigue; target warnings to new changes and new uses.
- **Emotional attachment as veto** ("I like this code!"): Understandable but self-defeating — an obsolete system is a net cost; historical repo search preserves removed code for the sentimental and the curious.

## Worked Example
**Finding hidden dependents by turning the lights off slowly.** Even with Google's monorepo and full dependency graph, teams can be unaware they depend on an obsolete system, and static analysis can't always reveal dynamic dependencies. So when a system is slated for removal, the owning team announces planned outages of increasing duration in the months and weeks before turndown. Like DiRT disaster-recovery exercises, each temporary shutoff discovers unknown dependencies by seeing what breaks — dependent teams surface, then either plan their migration or negotiate the timeline with the deprecating team. A static-world variant: occasionally rename implementation-only symbols to see which users were depending on them unaware. This converts Hyrum's Law from a lurking risk into a measurable, incremental discovery process — and pairs with backsliding prevention (review-time warnings on new uses of `@deprecated` symbols, build-visibility allowlists that only shrink) so the dependent population monotonically approaches zero.

## Key Takeaways
1. Weigh an aging system's ongoing maintenance and ecosystem costs against removal costs — and remember both sides are diffuse and routinely underestimated.
2. Deprecate only what is demonstrably obsolete with a comparable replacement; age alone is not obsolescence.
3. Run compulsory deprecations with a dedicated, staffed expert team, an enforceable deadline, and authority to break warned stragglers; use advisory deprecation only to seed adoption of transformatively better systems.
4. Make every warning actionable and relevant, surfaced at coding/review time on new uses only — liberal marking, targeted surfacing.
5. Build the tooling triad: discovery (static + runtime + escalating planned outages), migration (LSC tooling), and backsliding prevention (review-time flags, shrink-only visibility allowlists).
6. Give every deprecation an explicit owner and incremental, celebrated milestones — never let "turn everything off" be the only measure of progress.
7. Design new systems for eventual decommissioning: easy consumer migration, incrementally replaceable parts, and organizational commitment to support for the system's expected life.
8. Prefer incremental in-place evolution over big-bang replacement when turndown costs are counted.

## Connects To
- **Ch 1 (Hyrum's Law)**: the central reason removal is the "ultimate change" and why unknown dependents must be actively discovered.
- **Ch 22 (Large-Scale Changes)**: the migration engine for deprecation; LSC tooling executes the actual codebase updates.
- **Ch 20 (Static Analysis) / Ch 19 (Code Review)**: Tricorder-style review-time surfacing is how warnings stay actionable and relevant.
- **Ch 16 (Dependency Management)**: designing how a system provides and consumes dependencies determines how removable it is.
- **Ch 7 (Measuring Engineering Productivity)**: research evidence justifies deprecation spend to skeptical stakeholders.
- **Nuclear decommissioning (IAEA practice)**: the external-engineering model for funding and designing end-of-life from day one.
