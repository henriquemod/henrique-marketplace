# Chapter 16: Modifying Existing Code

## Core Idea
A mature system's design is determined more by the changes made during its evolution than by any initial conception, so every modification must be made strategically — otherwise complexity creeps in one "smallest possible change" at a time.

## Frameworks Introduced
- **Stay strategic**: When modifying existing code, don't ask "what is the smallest possible change I can make that does what I need?" — ask whether the current design is still the best one in light of the desired change.
  - When to use: Every bug fix or feature addition to existing code.
  - How: (1) Before changing, ask if the current design is still the best given this change. (2) If not, refactor so the system ends up with the structure it would have had if designed from the start with that change in mind. (3) If a full refactor is impractical, ask "Is this the best I can possibly do to create a clean design, given my current constraints?" — look for an alternative nearly as clean but doable in days, or get cleanup time scheduled after the deadline.
  - Why it works / failure mode: Each minimal patch adds special cases and dependencies; problems accumulate with every step of evolution. The strategic approach means design improves with every modification instead. Fails when deadlines force the quick-and-dirty path — resist as much as possible, and plan a fraction of org effort for cleanup.
- **Comments belong near the code they describe**: Position comments close to the code so developers see them when changing that code.
  - When to use: Deciding where any comment (interface or implementation) lives.
  - How: Put a method's interface comment in the code file next to the method body, not in a separate .h file (users get docs from Doxygen/Javadoc/IDEs, not headers). Push each implementation comment down to the narrowest scope that includes all the code it refers to; a top-of-method comment may sketch the overall strategy (e.g. "We proceed in three phases: ...") with details above each phase.
  - Why it works / failure mode: The farther a comment is from its code, the less likely it gets updated when the code changes — and stale comments make readers distrust all comments.

## Key Concepts
- **Tactical vs. strategic modification**: Tactical = smallest working change; strategic = leave the design as if the change had been anticipated from the start.
- **Investment mindset (applied to changes)**: Extra time refactoring during a change is recouped through faster future development.
- **Comment proximity rule**: The farther a comment is from the code it describes, the more abstract it should be — abstraction reduces invalidation by code changes.
- **Comments in code, not the commit log**: Information developers will need in the future must live in the code; the commit log is rarely where they'll look.
- **Documentation deduplication**: Document each design decision exactly once, in the most obvious single place; other sites get short pointer comments ("See the comment in xyz...").
- **designNotes file**: Central file (from Section 13.7) for documentation with no obvious single home.
- **External-documentation reference**: If information is already documented outside the program (RFCs, user manual), reference it with a URL/note instead of repeating it.
- **Pre-commit diff scan**: Reviewing the full diff before committing to verify docs match the changes (also catches leftover debug code and unfixed TODOs).

## Mental Models
- Think of every modification as a design event: when finished, the system should have the structure it would have had if designed with that change in mind from the start.
- Use the litmus test "If you're not making the design better, you are probably making it worse" — even when your change needs no refactoring, fix at least one small design imperfection while you're in the code.
- Think of pointer comments as self-checking: a stale reference is self-evident (the comment isn't where it points), whereas a stale duplicate silently misleads.
- Think of higher-level comments as more durable: comments abstracted above the code survive minor edits; only behavior changes invalidate them.

## Anti-patterns
- **"Smallest possible change" mindset**: Each minimal patch adds special cases and dependencies; design degrades a bit per change and problems compound.
- **Interface comments in header files**: Developers editing the method body never see them; they rot.
- **One giant comment block atop a method**: Detail belongs next to each phase's code, at the narrowest relevant scope.
- **Burying rationale in commit messages**: A later developer may undo the change and re-create the bug because the motivation wasn't in the code.
- **Duplicated documentation**: Multiple copies drift apart with no signal to readers that a copy is stale.
- **Redocumenting another module's decisions**: Don't explain a called method before the call — readers should use its interface comment (tools surface it on hover).

## Worked Example
Rationale-in-the-code: a developer fixes a subtle bug and writes a detailed commit message explaining the tricky problem that motivated the change — but adds nothing to the code. Later, another developer sees the odd-looking code, "cleans it up," and re-creates the bug, because nobody scans repository logs while editing. The fix: document the subtle constraint in the code next to the change (copying it into the commit message too is fine, but the code copy is what matters). Principle: put documentation where developers are most likely to see it; the commit log is rarely that place.

## Key Takeaways
1. "Working" isn't a high enough standard for a change — the design after the change must be as good as if the change had been planned from the start.
2. Every time you touch code, improve the design at least a little; if you're not making it better, you're probably making it worse.
3. Keep comments next to the code they describe; distance breeds staleness.
4. Spread implementation comments to the narrowest scope; keep only an abstract strategy overview at the top.
5. Anything a future developer needs goes in the code, never only in the commit log.
6. Document each decision once; elsewhere, point to the master comment. Reference external docs (protocols, user manuals) instead of restating them.
7. Scan the full diff before each commit to sync docs, catch debug leftovers, and clear TODOs.

## Connects To
- **Ch 3**: Tactical vs. strategic programming and the investment mindset — this chapter extends them to maintenance.
- **Ch 13**: Comment quality and the designNotes file; higher-level comments are both more useful and easier to maintain.
- **Ch 2**: Complexity is incremental — this chapter is the defense against increments arriving via modifications.
- External: Fowler's "Refactoring" (opportunistic refactoring, the campsite rule); technical-debt management.
