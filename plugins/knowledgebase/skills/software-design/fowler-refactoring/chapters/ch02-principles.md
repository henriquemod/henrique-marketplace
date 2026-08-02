# Chapter 2: Principles in Refactoring

## Core Idea
Refactoring is a specific discipline — small, behavior-preserving steps chained into large structural change — justified not by aesthetics but by economics: it makes you faster at adding features and fixing bugs, and it only works reliably on top of self-testing code and frequent integration.

## Frameworks Introduced

- **Definition of Refactoring (noun and verb)**: Noun — a change to the internal structure of software to make it easier to understand and cheaper to modify, without changing its observable behavior. Verb — to restructure software by applying a series of refactorings without changing observable behavior.
  - When to use: use the term (and the discipline) only for small behavior-preserving steps; anything else is "restructuring," a broader, looser activity.
  - How / criteria:
    1. Each individual refactoring is tiny (or a composition of tiny steps); the code is never broken for more than moments — you can stop at any point mid-effort.
    2. "Observable behavior" is deliberately loose: call stacks and performance may change; module interfaces often change (Change Function Declaration, Move Function); nothing a user cares about changes.
    3. Known bugs must still be present after refactoring (though latent unnoticed bugs may get fixed).
    4. Litmus test: if the code was broken for days during "refactoring," it wasn't refactoring.
    5. Contrast with performance optimization: same mechanics (code manipulation without functional change), opposite purpose — optimization accepts harder-to-work-with code for speed; refactoring accepts slower code for clarity.
  - Why it works: tiny composable steps eliminate debugging time — the dominant hidden cost of big-bang changes. Failure mode: calling any cleanup "refactoring" dilutes the discipline and produces multi-day broken states that give the practice a bad name.

- **The Two Hats (Kent Beck)**: at any moment you are either adding function or refactoring — never both.
  - When to use: constantly while programming; swap hats every few minutes as needed.
  - How: Adding-function hat — don't change existing code, add capability, measure progress by adding tests and making them pass. Refactoring hat — restructure only, add no capability, add no tests (unless you spot a missing case), change tests only to track interface changes. Stay consciously aware of which hat you're wearing; the awareness subtly changes how you work.
  - Why it works: mixing the two activities is how you break behavior while thinking you're "just cleaning up." Failure mode: hat-blindness — sneaking a behavior change into a refactoring commit, which destroys the guarantee that a red test points at your last small step.

- **Economics of Refactoring (Design Stamina Hypothesis)**: investing in internal quality increases the stamina of a codebase — you go faster, for longer.
  - When to use: whenever you (or a manager) frame refactoring as a cost that slows feature delivery.
  - How: teams on poor internals start fast then decelerate — each feature requires archaeology, patches on patches, bug-chasing. Teams on good internals accelerate — good modularity means understanding only a small subset to make a change; clarity means fewer bugs and cheaper debugging; existing code becomes a platform. Refactoring is what lets you get the good curve without needing perfect up-front design. Justify refactoring in these economic terms only — speed of features and fixes — never as "clean code" or moral duty.

- **The Rule of Three (Don Roberts)**: first time, just do it; second time you wince at the duplication but duplicate anyway; third time, refactor. ("Three strikes and you refactor.")
  - When to use: as the default threshold for when duplication has earned an abstraction.

- **Types of Refactoring** — most refactoring is opportunistic (embedded in other work), not scheduled:
  - **Preparatory refactoring**: the best time to refactor is right before adding a feature. If the code were shaped slightly differently, the feature would be easy — so reshape first (e.g., Parameterize Function instead of copy-paste-edit), then add. Jessica Kerr's image: drive 20 miles north to the highway to go 100 miles east three times faster than plowing straight through the woods. Same applies before bug fixes: consolidating duplicated logic makes the fix stick and prevents siblings of the bug.
  - **Comprehension refactoring**: whenever you must think hard to understand code, move that understanding into the code — rename variables, split long functions — so it's preserved and visible to colleagues (Ward Cunningham). Ralph Johnson's image: cleaning a dirty window so you can see further; clearer code reveals design insight you couldn't have imagined in your head.
  - **Litter-pickup refactoring**: you understand the code and see it's needlessly bad. The camping rule: always leave the campsite cleaner than you found it. Easy fix → do it now; more effort → note it and return after the current task. Because refactoring never breaks the code, a cleanup can span months of small touches and stay shippable throughout.
  - **Planned refactoring**: should be rare — needed mostly when a team has neglected refactoring and must invest dedicated time to recover. Most refactoring should be unplanned, woven into features and fixes, unbudgeted — you don't schedule time for refactoring any more than you schedule time for writing if-statements.
  - **Long-term refactoring**: weeks-scale efforts (swap a library, untangle dependencies, extract a shared component). Prefer gradual agreement over a dedicated team: whoever gets near the affected zone nudges it in the agreed direction. For library swaps, use Branch By Abstraction — introduce an abstraction fronting both old and new implementations, migrate callers to it, then flip.

- **When NOT to Refactor**: (1) ugly code you never need to modify or understand — code you treat as an opaque API can stay ugly; refactoring pays only if you need to understand or change it; (2) when rewriting is easier than refactoring — a judgment call that often requires spending time trying before you can tell; (3) when the feature is tiny and the needed refactoring is large — sometimes add the feature and defer the big cleanup; (4) rarely-visited code where the awkwardness cost is seldom felt.

## Key Concepts

- **Restructuring**: the generic term for any reorganization or cleanup; refactoring is one disciplined subset of it.
- **Self-testing code**: a codebase with a fast, comprehensive automated test suite such that a programming mistake makes some test fail — the primary precondition for safe refactoring.
- **Yagni ("you aren't going to need it")**: build an excellent design for today's understood needs only; add flexibility later via refactoring rather than speculatively now.
- **Branch By Abstraction**: incremental large-change tactic — put an abstraction in front of old and new implementations so callers migrate gradually and the code always works.
- **Published interface**: an interface used by clients you can't reach or even enumerate; refactoring across it requires keeping old declarations as forwarding shims (deprecate, maybe forever).
- **Continuous Integration / trunk-based development**: everyone integrates with mainline at least daily; the practice most compatible with refactoring because it minimizes semantic merge conflicts.
- **Semantic merge conflict**: a merge that tools pass but code fails — e.g., you renamed a function while a colleague's branch added calls to the old name; version control is blind to meaning.
- **Parallel change (expand–contract)**: database/schema-style migration — add the new element, write to both, migrate readers gradually, then remove the old — each step deployed and reversible.
- **Code ownership (team-level)**: prefer team ownership where anyone on the team may change any of the team's code; strict per-person ownership blocks cross-cutting refactorings.
- **Evolutionary architecture**: the discipline of iterating on architectural decisions over time, made credible by refactoring.

## Mental Models

- **Think of internal quality as stamina, not polish**: the question is never "is this code pretty?" but "will we still be fast here in six months?" Use the economic frame in every conversation about refactoring.
- **Use Kent Beck's maxim when a change is hard**: "make the change easy (warning: this may be hard), then make the easy change." That is preparatory refactoring in one sentence.
- **Think of refactoring as moving understanding out of your head into the code**: every hard-won comprehension that stays in your head evaporates; renamed variables and extracted functions are comprehension made durable.
- **Think of software as never "done"**: adding a feature often means changing existing code more than writing new code; treat the codebase as clay, not as accretion.

## Anti-patterns

- **Justifying refactoring as "clean code" or moral duty**: the most dangerous trap. It invites managers to veto it as gold-plating and invites developers to over-do it. The only durable justification is economic — we refactor because it makes us faster.
- **Asking permission / scheduling "refactoring weeks"**: refactoring is how professionals work, not a separate line item. For non-technical managers, Fowler's advice is: don't tell — you're paid to deliver fast, and refactoring is how. Teams that budget weeks of pure "refactoring" (often actually code-breaking restructuring) are what turned the word toxic.
- **Refactoring without self-testing code**: without a fast suite (or provably-safe automated refactorings), mistakes go undetected and the "refactoring introduces bugs" fear becomes true.
- **Long-lived feature branches**: refactorings touch many call sites, which is exactly what semantic merges can't handle; merge pain grows super-linearly with branch age, and teams respond by refactoring less. Integrate at least daily.
- **Speculative flexibility**: extra parameters and hooks "for later" complicate today's single use case, are usually wrong about the future, and slow your response to real change. Only add complexity-bearing flexibility when refactoring it in later would be significantly harder (the Yagni test).
- **Strict individual code ownership**: per-person write fences force interface-preservation gymnastics for trivial changes; prefer team ownership, or an open-source-style model across teams.
- **Constant-attention performance optimization**: sprinkling micro-optimizations everywhere makes code harder to change and mostly targets code that rarely runs; 90% of the effort is wasted.
- **Mandatory separation of refactoring and feature commits**: sometimes useful for review, but refactorings are often entangled with the feature and lose their context alone; separate only if it demonstrably makes life easier.

## Worked Example

**The performance decision walkthrough (refactor first, optimize by measurement).** Concern: "refactoring makes the program slower." Fowler's resolution, argued end-to-end:

1. Three ways to get fast software: time budgeting (per-component resource budgets — right for hard real-time like pacemakers, wrong for information systems); constant attention (everyone optimizes everything, always — intuitive but fails, because it degrades changeability and targets cold code); and the 90% approach.
2. The 90% approach exploits the fact that most programs spend most time in a small fraction of code. Build well-factored without regard to performance; then run a deliberate optimization exercise: profile → find the hotspot → optimize only there → after each small step, compile, test, re-profile → if no improvement, revert → repeat until fast enough.
3. Well-factored code helps twice: features land faster, buying time for tuning; and small, clear functions give the profiler sharper resolution and give you better insight into which tweaks will work.
4. The Ron Jeffries anecdote seals it: at Chrysler C3, experts speculated at length about a slow payroll system; the profiler showed half the runtime was constructing identical date instances — and a factory returning one shared empty date-range (a change originally made purely for clarity) doubled system speed in about five minutes. Lesson: even when you know the system intimately, measure — nine times out of ten your speculation is wrong.
5. Net decision rule: except in hard real-time, refactor for clarity first, accept transient slowness, then tune measured hotspots. You end up with software that is both clearer and faster than constant-attention would deliver.

## Key Takeaways

1. Refactor in steps so small the code never breaks; if it's broken for days, it isn't refactoring — and any bug fix or behavior change means you've switched hats.
2. Default to opportunistic refactoring — preparatory (before a feature or fix), comprehension (while reading), litter-pickup (in passing) — instead of scheduling refactoring as separate work.
3. Before a hard change, make the change easy, then make the easy change; check the map before driving through the woods.
4. Sell and think about refactoring exclusively in economic terms: faster features, faster fixes — never "clean code" or craftsmanship morality; with unaware managers, just do it as part of the job.
5. Get self-testing code and continuous integration in place first — they and refactoring are a mutually reinforcing triad (the core of XP), and they're what make Yagni-style simple design viable.
6. Don't build speculative flexibility; solve today's need with excellent design and refactor when reality changes — unless refactoring later would be significantly harder, which is the only reason to pre-build.
7. Undercorrect is the common failure: teams almost always refactor too little, not too much; tech leads should visibly value codebase health because developers self-censor even when leadership approves.

## Connects To

- **Chapter 1**: the worked theater-billing example is these principles in motion (small steps, tests after each, preparatory reshaping before the feature).
- **Chapter 3 (Bad Smells)**: smells answer "when exactly should I reach for a refactoring?" — the trigger list for the opportunistic types defined here.
- **Chapter 4 (Building Tests)**: expands the self-testing-code precondition this chapter establishes.
- **Chapters 6+ (the catalog)**: the named mechanics (Extract Function, Change Function Declaration, Parameterize Function, Rename Function...) referenced throughout this chapter.
- **External anchors**: Michael Feathers' *Working Effectively with Legacy Code* (getting untested legacy systems under test via seams); Ambler & Sadalage's *Refactoring Databases* (parallel-change migrations); XP / Continuous Delivery (the process context); Kerievsky's *Refactoring to Patterns*.
