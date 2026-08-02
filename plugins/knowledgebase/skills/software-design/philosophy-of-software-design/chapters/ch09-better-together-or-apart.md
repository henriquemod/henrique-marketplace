# Chapter 9: Better Together Or Better Apart?

## Core Idea
The decision to combine or separate pieces of functionality (functions, methods, classes, services) should be driven by one thing: which structure reduces overall system complexity. Smaller is not automatically simpler — subdivision itself adds complexity.

## Frameworks Introduced
- **Splitting/joining criteria**: bring code together when pieces are closely related; keep apart when unrelated.
  - When to use: any decision about whether two pieces of functionality live in one place or two, at any level (method, class, service).
  - How — subdivision costs (count these against splitting): (1) more components to track and find; (2) more interfaces, each adding complexity; (3) management code for multiple objects; (4) separation — related code farther apart forces flipping back and forth and hides dependencies; (5) duplication across the split pieces.
  - How — relatedness signals (count these toward joining): (1) they share information (e.g., both depend on the same document syntax); (2) they are used together *bidirectionally* (one-way usage is not compelling: block caches always use hash tables, but hash tables don't imply caches — keep separate); (3) they overlap conceptually under one simple higher-level category (substring search + case conversion = string manipulation); (4) it's hard to understand one without looking at the other.
  - Why it works / failure mode: matches code structure to actual dependencies, so readers see everything relevant in one place. Fails when applied mechanically by size ("split anything over 20 lines") — that manufactures interfaces and separation with no relatedness payoff.

- **Bring together if information is shared**: if two modules both need deep knowledge of the same format or invariant, merge them (the HTTP read-then-parse split forced both methods to know request format; combining made code shorter and simpler).

- **Bring together if it will simplify the interface**: merging can eliminate intermediate interfaces and let functions happen automatically (a combined FileInputStream with default buffering would hide buffering from most users entirely).

- **Bring together to eliminate duplication**: factor a repeated snippet into a method (best when the snippet is long and the signature simple), or restructure so the snippet executes in only one place (e.g., a single cleanup/LOG block reached via goto-style escape from nested error paths).

- **Separate general-purpose and special-purpose code**: a general-purpose mechanism should contain only that mechanism; pull special-purpose code upward into higher layers.
  - When to use: whenever one class mixes a reusable mechanism with code specific to one use of it.
  - How: split into two classes — a lower general-purpose one, and a special-purpose one layered on top. Note the scope: separation applies to code *for the same mechanism*. Special-purpose undo code for text belongs in the text class (general-purpose for text, special-purpose for undo), not in the general undo infrastructure.
  - Why it works / failure mode: eliminates information leakage between mechanism and use case. Fails if you over-apply it and exile tiny, single-caller helpers (see the logging example) into separate classes.

- **Method splitting (two legitimate forms)**:
  - When to use: only when the split yields cleaner abstractions overall — never for length alone.
  - How: (a) *Extract a subtask* into a child method — parent keeps the original interface; valid only if the child is understandable without the parent and vice versa (child is typically general-purpose enough to imagine other callers). (b) *Split into two caller-visible methods* — valid only if the original interface was complex because it did multiple unrelated things, each new interface is simpler, and most callers need only one of the two. If callers must invoke both and shuttle state between them, don't split.
  - Joining is equally valid: it can replace two shallow methods with one deep one, eliminate duplication, dependencies, or intermediate data structures, and improve encapsulation.

## Key Concepts
- **Subdivision complexity**: the extra complexity created by splitting itself — more components, interfaces, management code, separation, duplication.
- **Separation**: physical/logical distance between subdivided components; good for independent pieces, harmful for dependent ones.
- **Bidirectional usage**: both pieces are almost always used with each other — the only usage pattern that justifies combining.
- **Conceptual overlap**: both pieces fit one simple higher-level category (a joining signal).
- **Deep method**: lots of functionality behind a simple interface; hundreds of lines is fine if the signature is simple and it reads well.
- **Each method should do one thing and do it completely**: the design goal for methods — clean abstraction over arbitrary length limits.
- **Fences** (History class): markers in an undo history list separating groups of related actions, so one user-level undo replays a group.

## Mental Models
- Think of every new interface as a complexity tax — a split must buy more clarity than the interfaces it creates cost.
- Use "would I flip back and forth to understand these?" as the litmus test: flipping = they belong together (or the split was wrong).
- Think of layers as a general-purpose gradient: lower layers general, upper layers special; fix mixtures by pulling special-purpose code *up*, never pushing it down.
- Use depth, not length, to judge methods: a long deep method beats several shallow ones.

## Anti-patterns
- **Red Flag: Repetition**: "If the same piece of code (or code that is almost the same) appears over and over again, that's a red flag that you haven't found the right abstractions."
- **Red Flag: Special-General Mixture**: occurs when a general-purpose mechanism also contains code specialized for a particular use of that mechanism — it complicates the mechanism and creates information leakage, so future changes to the use case force changes to the mechanism.
- **Red Flag: Conjoined Methods**: "It should be possible to understand each method independently. If you can't understand the implementation of one method without also understanding the implementation of another, that's a red flag" — also applies to any two physically separated pieces of code.
- **Splitting by line count**: rigid rules like "split any method over 20 lines" cause developers to break methods up too much, adding interfaces and separating related code.
- **Separate class for trivial single-caller code**: the student NetworkErrorLogger class held one-line logging methods, each called from exactly one place, each needing heavy documentation — pure interface overhead; inline the log statements at the detection sites.
- **Shallow-method cascades**: caller-visible splits that force callers to invoke several methods and pass state between them (Figure 9.3(d)).

## Worked Example
**Editor undo mechanism (join wrongly, then separate correctly).** Student teams put the entire multi-level undo/redo inside the text class: it kept the undo list, and the UI called into the text class to record selection/cursor/view changes and to execute undo, with callbacks out to the UI. Result: special-purpose undo handlers for the selection and cursor sat in the text class with no relation to text, leaking information between text class and UI, and every new undoable entity would require text-class changes. The fix: extract the general-purpose core into a `History` class managing `History.Action` objects (each with `undo()`/`redo()`), plus `addAction` and `addFence`. This split undo into three independently implementable categories: (1) general-purpose action management/grouping (`History` — reusable in any application), (2) specifics of each action type (`UndoableInsert`/`UndoableDelete` in the text class; `UndoableSelection`/`UndoableCursor` in the UI), (3) grouping policy (high-level UI code placing fences). One design decision — separating general-purpose from special-purpose undo — made the rest fall out naturally.

(Companion example, opposite verdict: a combined selection+cursor object gave higher-level code no benefit — it still manipulated them separately — and was internally more complex (a boolean marking which end is the cursor). Separating them, via a shared low-level `Position` class, simplified both usage and implementation.)

## Key Takeaways
1. Decide split-vs-join by total complexity, not component size; subdivision has real costs (interfaces, separation, duplication, management code).
2. Combine code that shares information, is used together bidirectionally, overlaps conceptually, or can't be understood apart.
3. Merging can simplify interfaces and make functionality automatic (default buffering) — combined can be *deeper* than separate.
4. Keep general-purpose mechanisms pure; push special-purpose code up into higher layers — but only for the *same* mechanism.
5. Never split methods on length alone; split only to extract a cleanly separable subtask or to simplify a genuinely overloaded interface.
6. Joining shallow methods into one deep method is a legitimate simplification, not a regression.
7. Final rule: pick the structure with the best information hiding, the fewest dependencies, and the deepest interfaces.

## Connects To
- **Ch 4-5**: deep modules and information hiding/leakage are the yardsticks every split/join decision is measured against (the HTTP example originates in Section 5.4).
- **Ch 6**: general-purpose vs special-purpose classes — the text class, selection/cursor, and undo examples all come from that GUI editor project.
- **Ch 7**: "different layer, different abstraction" — lower layers general, upper layers special.
- **Ch 10**: the empty-selection design continues the same editor examples; special cases and exceptions are another dimension of the same complexity budget.
- External: cohesion/coupling (this chapter gives concrete criteria where those terms stay vague); DRY (Red Flag: Repetition, with the caveat that extraction must not create complex signatures); "Extract Method" refactoring (Fowler) — Ousterhout supplies the *when-not-to*.
