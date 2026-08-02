# Chapter 6: General-Purpose Modules are Deeper

## Core Idea
The sweet spot between general-purpose and special-purpose is "somewhat general-purpose": a module's functionality should reflect current needs, but its interface should not — it should be general enough to support multiple uses. The surprising benefit is that general-purpose interfaces are simpler and deeper even when the module is only ever used for its original purpose.

## Frameworks Introduced
- **Somewhat general-purpose**: "the module's functionality should reflect your current needs, but its interface should not."
  - When to use: every new module — the recurring decision of general-purpose vs. special-purpose implementation.
  - How: implement only what today requires; define the interface in terms of the domain's basic primitives (e.g., text positions and ranges) rather than the caller's higher-level operations (backspace key, selection); keep it easy to use for today's needs; don't get carried away building something so general it's hard to use for the current need.
  - Why it works: fewer, deeper methods; cleaner class separation; less total code than many special-purpose methods. Failure mode: over-generalizing — e.g., single-character insert/delete only, forcing callers to write loops; if you need lots of extra code or extra arguments to use the API, you've gone too far.
- **Three balance questions** (for finding the general/special balance of an interface):
  - When to use: reviewing or designing any class API.
  - How: ask (1) "What is the simplest interface that will cover all my current needs?" — fewer methods without less capability means more general-purpose methods, valid only while each method's own API stays simple; (2) "In how many situations will this method be used?" — a method designed for one particular use is a red flag; replace several special-purpose methods with one general-purpose method; (3) "Is this API easy to use for my current needs?" — if you must write a lot of extra code to use it, the interface is too primitive.

## Key Concepts
- **General-purpose**: a mechanism usable for a broad range of problems, not just today's.
- **Special-purpose**: a mechanism specialized for one planned use today, refactorable to general later.
- **Somewhat general-purpose**: functionality for current needs, interface general enough for multiple uses — the recommended sweet spot.
- **False abstraction**: a method that purports to hide information its callers actually need to know (e.g., `backspace` in the text class), creating obscurity rather than hiding.
- **Interface/functionality decoupling**: reducing method count without reducing capability as the signature of increasing generality.
- **"Who needs to know what, and when"**: the core design determination; when details matter to callers, make them explicit and obvious rather than hiding them.

## Mental Models
- Think of the interface as answering "what can text (or the domain object) do?" — never "what does my current caller's UI do?"
- Use "how many call sites will this method have?" as a generality probe: one call site suggests it belongs in the caller.
- When callers genuinely need a detail (which characters backspace deletes), make it explicit in caller code rather than burying it behind an interface — hiding needed information creates obscurity, not abstraction.
- Treat "slightly longer but obvious caller code" as a win over "shorter caller code that requires reading another class to understand."

## Anti-patterns
- **Special-purpose API mirroring UI features**: one text-class method per editor feature (backspace, delete, deleteSelection) yields many shallow methods, most called from a single place, high cognitive load, and tight coupling — each new UI feature forces a new text-class method.
- **Information leakage via specialization**: UI abstractions (Cursor, Selection, backspace) reflected in the text class tie the two classes together and prevent independent development.
- **False abstraction**: hiding behavior callers must verify anyway; developers end up reading the hidden implementation, so the interface only adds a hop.
- **Over-generalization**: an API so primitive (single-character insert/delete) that callers write loops and duplicate logic — simple and general, but not easy to use and inefficient.

## Worked Example
Students built GUI text editors (multiple windows, multi-level undo/redo) with a class managing the file's text. Many teams wrote special-purpose APIs mirroring editor features: `backspace(Cursor)`, `delete(Cursor)`, `deleteSelection(Selection)`. Result: a large number of shallow methods, each used in one place; UI abstractions leaked into the text class; UI developers had to learn many methods and often modify the text class for each new feature.

The general-purpose alternative needs only two modification methods — `insert(Position, String)` and `delete(Position start, Position end)` — plus position navigation `changePosition(Position, int numChars)` (skipping across lines automatically). Then:
- delete key: `text.delete(cursor, text.changePosition(cursor, 1));`
- backspace: `text.delete(text.changePosition(cursor, -1), cursor);`

Caller code is slightly longer but more obvious — a UI developer can see exactly which characters are deleted, instead of reading the text class's `backspace` to verify behavior. Total code is smaller, the text class is decoupled from the UI, and the class could be reused (e.g., a batch search-and-replace tool needs only an added `findNext(Position, String)` — which an editor likely already has). `backspace` in the text class was a false abstraction.

## Key Takeaways
1. Implement functionality for today; design interfaces for the general case — "somewhat general-purpose."
2. Prefer general-purpose interfaces even for single-use modules: they are simpler, deeper, and less code overall.
3. Reduce the method count without reducing capability — but stop if each method's API starts sprouting arguments.
4. A method used in only one situation is probably too special-purpose; merge such methods into one general one.
5. If using the API for your current need requires lots of extra caller code, you've over-generalized; add range/batch operations.
6. Generality produces better information hiding: the lower class stays ignorant of the upper class's abstractions, and new upper-level features need no lower-level changes.
7. Decide who needs to know what: details callers need should be explicit and obvious in caller code, not hidden behind a false abstraction.

## Connects To
- **Ch 4**: general-purpose interfaces are a direct route to deep modules (more functionality per interface element).
- **Ch 5**: special-purpose APIs are an information-leakage vector; generality gives cleaner separation and better hiding.
- **Ch 7**: the same text-class example continues — interface abstraction (character-oriented) should differ from implementation (line-oriented).
- **Ch 8**: pulling complexity down has limits — pulling UI knowledge into the text class is leakage, not depth (Ch 8 §8.3 revisits this exact case).
- External: YAGNI tension — Ousterhout's resolution is "generalize the interface, not the functionality"; API minimalism; single-responsibility coupling arguments.
