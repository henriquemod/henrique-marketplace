# Chapter 11: Design it Twice

## Core Idea
Your first idea about how to structure a module or system is unlikely to be the best one; for every major design decision, sketch multiple radically different alternatives and compare them before committing — design it twice.

## Frameworks Introduced
- **Design it twice**: consider multiple options for each major design decision.
  - When to use: every major design decision — a class's interface, its implementation, UI feature choices, decomposing a system into major modules.
  - How: (1) Rough out two or three alternatives — sketch only the most important methods, don't pin down every feature. (2) Make the alternatives radically different from each other; even if you're certain only one approach is reasonable, sketch a second anyway and study its weaknesses. (3) List pros and cons of each; for an interface the top criterion is ease of use for higher-level software, then: is one interface simpler? more general-purpose? does one enable a more efficient implementation? (4) Pick the best — which may be one alternative, or a new design combining features of several. (5) If none is attractive, use the problems you identified to drive additional schemes.
  - Why it works / failure mode: comparison surfaces weaknesses invisible when you evaluate a single idea in isolation, and an hour or two of alternatives is trivial against days or weeks of implementation. Fails by omission: smart people skip it because their first idea always sufficed on easy problems — large-system design is where first ideas stop being good enough for anyone.

## Key Concepts
- **Radically different alternatives**: deliberately dissimilar candidate designs — you learn more from contrast than from variations on one theme.
- **Ease of use for higher-level software**: the most important comparison criterion for an interface.
- **Interface vs implementation passes**: apply the principle twice per module — once for the interface (criterion: caller ease), again for the implementation (criteria: simplicity and performance).
- **Awkwardness as a red flag**: if every alternative forces higher-level software to do work the module should own, that signals the right design hasn't been found yet.
- **Design skill compounding**: devising and comparing alternatives teaches you what makes designs better or worse, making you faster at ruling out bad designs over time.

## Mental Models
- Treat design comparison as cheap insurance: an hour or two of sketching against weeks of implementation on the wrong design.
- Use a bad alternative as a foil — contrasting its weaknesses sharpens your understanding of the design you keep.
- When all alternatives feel awkward in the same way, read that shared awkwardness as the spec for a new alternative, not as a tie to break.
- Reframe "needing a second try" as evidence the problem is hard, not that you aren't smart — no one gets large software systems right on the first attempt.

## Anti-patterns
- **Implementing the first idea that comes to mind**: causes smart people to underperform their potential; often rooted in the belief that "smart people get it right the first time."
- **Comparing near-identical variants**: alternatives that differ only in detail teach little; make them radically different.
- **Letting the module's awkwardness leak upward**: choosing an interface that forces callers into extra loops or splitting/joining work the module should handle itself.

## Worked Example
**Text-class API for a GUI editor.** Task: design the interface of the class managing a file's text. Alternatives: (a) line-oriented — insert/modify/delete whole lines; (b) character-oriented — single-character insertions and deletions; (c) string/range-oriented — operate on arbitrary character ranges that may cross line boundaries. Comparison: all three interfaces are similarly simple, but (a) forces higher-level software to split and join lines for partial-line and multi-line operations like cut/paste, and (b) forces loops around every multi-character operation and is significantly slower (one call per character). The shared flaw — callers doing text manipulation — is the red flag that drives design (c): match the interface to the operations higher-level software actually performs, which correspond to ranges, not lines or characters. Second pass, same principle, on the implementation: linked list of lines vs fixed-size character blocks vs gap buffer, now judged on simplicity and performance.

## Key Takeaways
1. Never commit to the first design; sketch at least two radically different alternatives for every major decision.
2. Sketching is cheap — a rough cut of the key methods, an hour or two for a class — and repays itself many times over during implementation.
3. Judge interfaces primarily by ease of use for higher-level software; also weigh simplicity, generality, and enabled efficiency.
4. The winner can be a hybrid: combine the best features of several alternatives into a design better than any original.
5. When every option is awkward, mine the identified problems to generate new alternatives instead of settling.
6. Apply the principle at every level: interface, then implementation, then again at UI and system-decomposition scale.
7. Practicing design-it-twice trains your design judgment — the comparisons teach you what separates good designs from bad ones.

## Connects To
- **Ch 4**: the comparison criteria (simpler interface, more general-purpose, deeper) are the deep-module yardsticks.
- **Ch 6**: "somewhat general-purpose" interfaces — generality is an explicit tie-breaker between alternatives.
- **Ch 9**: the range-oriented text API and Position-based design are what the editor examples there converge on; both chapters use caller simplicity as the verdict.
- External: set-based concurrent engineering (carry multiple options before converging); architecture trade-off comparisons (e.g., lightweight ADRs listing considered alternatives); the growth-mindset framing of hard problems.
