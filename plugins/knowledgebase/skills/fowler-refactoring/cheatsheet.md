# Cheatsheet — Fowler's Refactoring Judgment

## The rhythm (non-negotiable)

1. Self-testing suite green **before** any refactoring; never refactor on red.
2. Tiny step → test → commit. Error appears → revert to last green and redo smaller. Never debug forward.
3. Two hats: restructure **or** add behavior — never in the same step.
4. Comfortable → bigger steps; in trouble → baby steps with a test after each.
5. Code broken for days ≠ refactoring.

## When to refactor at all

| Situation | Do | Because |
|---|---|---|
| Feature is hard to add | Refactor first, then make the easy change | highway beats the woods |
| Third duplication | Refactor (Rule of Three) | abstraction is now earned |
| Had to think hard to understand code | Extract/rename now | insight in your head is volatile |
| Ugly code you never touch | Leave it | refactoring pays only where you work |
| Rewrite vs refactor unclear | Attempt the refactor first | difficulty is unknowable untried |
| Justifying to managers | Argue economics, never clean-code morality | moral framing invites veto |
| Refactoring hurts performance | Do it anyway; profile and tune after | 90% of code doesn't matter to perf |
| Legacy code without tests | Get seams + tests in first (Feathers) | unsafe refactoring only in that direction |

## Smell → fix (see ch03 for the full table)

| Smell | First fixes |
|---|---|
| Mysterious Name | Change Function Declaration, Rename Variable/Field |
| Duplicated Code | Extract Function; siblings → Pull Up Method |
| Long Function | Extract Function; temps → Replace Temp with Query; still bad → Replace Function with Command |
| Long Parameter List | Preserve Whole Object, Introduce Parameter Object, Remove Flag Argument |
| Global Data | Encapsulate Variable |
| Mutable Data | Encapsulate Variable, Split Variable, Separate Query from Modifier, Remove Setting Method |
| Divergent Change | Split Phase; interleaved → Extract Class, Move Function |
| Shotgun Surgery | Move Function/Field to gather; inline-then-re-extract is legal |
| Feature Envy | Move Function (Extract Function first if only part envies) |
| Data Clumps | Extract Class + Introduce Parameter Object (delete-one test) |
| Primitive Obsession | Replace Primitive with Object; type codes → Replace Type Code with Subclasses |
| Repeated Switches | Replace Conditional with Polymorphism |
| Loops | Replace Loop with Pipeline |
| Lazy Element / Speculative Generality | Inline Function/Class, Collapse Hierarchy, Remove Dead Code |
| Temporary Field | Extract Class; conditional validity → Introduce Special Case |
| Message Chains | Hide Delegate — sparingly, or you breed Middle Men |
| Middle Man | Remove Middle Man, Inline Function |
| Data Class | Encapsulate Record, Remove Setting Method, Move Function in |
| Refused Bequest | usually ignore; interface refused → Replace Sub/Superclass with Delegate |
| Comments as deodorant | Extract Function named by the comment |

## Decision rules

- **Extract even one-liners** when the name separates intent from implementation; can't name it better → don't extract.
- **Urge to comment a block** = signal to Extract Function, comment becomes the name.
- **Guard clause vs if/else**: one branch abnormal → guard + early return; equal-weight branches → if/else. Single-exit is not a rule.
- **Polymorphism** only when the same type-switch repeats across functions — not for a single conditional.
- **Value vs reference**: must every holder see updates? Yes → reference + repository; no → immutable value with field equality.
- **Whole object vs pieces**: pass the whole object unless it couples the callee to a module you want separate.
- **Flag argument** = caller passes a literal steering control flow → split into named functions; data-driven booleans are fine.
- **Command over function** ~5% of the time: undo, hooks, or field-based decomposition of a monster; convert back when the need passes.
- **Inheritance first, delegation when it creaks** — "favor composition" is a correction, not a ban. One axis of variation per hierarchy; a second axis forces Replace Subclass with Delegate.
- **Data before behavior**: encapsulate variables/records first — data reorganization becomes function reorganization.
- **Derived mutable state** → recompute (Replace Derived Variable with Query); prove with an assertion before deleting.
- **Dead code**: delete, don't comment out — version control remembers.
- **Assertions** state programmer invariants only; external input gets real validation.
- **Tests**: every new test must be seen failing once; test where risk lives, skip trivial accessors; bug report → failing test first.
- **Integrate to mainline at least daily** — semantic merge pain grows super-linearly and kills refactoring.
