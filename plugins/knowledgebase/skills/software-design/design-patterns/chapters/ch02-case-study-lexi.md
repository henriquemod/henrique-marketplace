# Chapter 2: A Case Study — Designing a Document Editor (Lexi)

## Core Idea
Eight patterns emerge from working through seven real design problems in a WYSIWYG document editor. The chapter is the book's proof that patterns aren't isolated tricks: each problem is framed as *goals plus constraints*, and the solution "culminates in" a pattern — showing how experts recognize when a pattern applies before they know its name.

## Frameworks Introduced
- **The seven design problems → eight patterns** (the chapter's spine, restated in §2.9):
  1. *Document structure* → **Composite** — the internal representation affects everything else.
  2. *Formatting* → **Strategy** — who arranges text into lines and columns, and how do policies stay swappable?
  3. *Embellishing the user interface* → **Decorator** — add/remove borders, scroll bars, drop shadows without touching the rest.
  4. *Multiple look-and-feel standards* → **Abstract Factory** — adapt to Motif vs. Presentation Manager without major modification.
  5. *Multiple window systems* → **Bridge** — stay independent of the windowing platform.
  6. *User operations* → **Command** — uniform access to functionality scattered across objects, plus undo.
  7. *Spelling checking and hyphenation* → **Iterator** + **Visitor** — analyze the structure without bloating it with every new operation.
- **Recursive composition** — build increasingly complex elements out of simpler ones: characters and graphics compose into rows, rows into columns, columns into pages. Requires treating every element uniformly, which drives the key decision: one abstract **Glyph** class for *all* document elements, primitive or composite (interface: `Draw(Window)`, `Intersects(Point)`, `Insert/Remove/Child`, `Parent`).
- **Compositor and Composition** — separate *what is formatted* from *the formatting algorithm*: a `Composition` (composite glyph) delegates linebreaking to a `Compositor` object (`SimpleCompositor`, `TeXCompositor`, `ArrayCompositor`). Swapping compositors changes formatting policy at run-time — the Strategy pattern, with the crucial design point that Composition's child-management interface must be rich enough for *any* compositor to do its job.
- **Transparent enclosure** — the trick behind Decorator: a `MonoGlyph` (single-child glyph) that forwards all requests to its child, so a `Border` or `ScrollerGlyph` can wrap any glyph while *being* a glyph itself. Composition remains invisible to clients — embellishment by object composition, not subclassing (`BorderedComposition` subclass explosion avoided).
- **Factories and product classes** — a `GUIFactory` abstract class with `CreateScrollBar()`, `CreateButton()`, etc.; `MotifFactory` and `PMFactory` subclasses instantiate the matching widget family. One factory object, chosen once (e.g. at startup), keeps the whole UI consistent — and the factory itself can be a Singleton.
- **Window/WindowImp** — the Bridge: Lexi's `Window` hierarchy (varies by *logical window type*: application window, dialog, icon) and a parallel `WindowImp` hierarchy (varies by *platform*: XWindowImp, PMWindowImp). Each can be extended independently; windows delegate platform work to their imp. Solves "nested generalizations" — without it you'd need a subclass per (window type × platform) pair.
- **Encapsulating a request** — menu items can't hard-code responses; each holds a `Command` object with an abstract `Execute()`. Undo comes from adding `Unexecute()` and keeping executed commands on a *command history* list: undo = walk backwards calling Unexecute, redo = walk forwards calling Execute.
- **Traversal vs. traversal actions** — Iterator encapsulates *access order* (preorder traversal of the glyph structure) but not *what you do at each element*. Piling analyses (spell check, hyphenation, word count) into Glyph bloats it; a **Visitor** carries the operation, and each glyph class implements `CheckMe(visitor)`/Accept so the visitor dispatches on the concrete type. New analyses = new visitor classes, zero glyph changes.

## Key Concepts
- **Glyph**: the uniform abstract class for every visual element — the Composite's Component role.
- **Intrinsic vs. extrinsic state trade-off**: a Glyph per character is viable only with Flyweight-style sharing (the chapter flags the cost; the full treatment is Flyweight in Ch 4).
- **Widget abstract classes**: clients commit to `ScrollBar`/`Button` interfaces; only factories name `MotifScrollBar`.
- **Command history**: the list-of-executed-commands structure that makes unlimited undo/redo a data-structure walk.
- **Spelling checker as visitor**: `SpellingCheckerVisitor` accumulates misspellings as it visits character glyphs — state lives in the visitor, not the document.

## Worked Example
Undoable user operations, end to end. Problem: Lexi's menus must trigger functionality scattered across the app (change font, quit, paste), support *any* number of operations uniformly, and undo them. Wrong turn considered first: subclass `MenuItem` per operation — couples each operation to its menu item, can't share or rebind, and undo has nowhere to live. Solution walk: (1) define abstract `Command` with `Execute()`; (2) one concrete class per operation — `FontCommand`, `PasteCommand`, `QuitCommand` — each carrying the receiver and arguments it needs; (3) `MenuItem` stores a Command and just calls `Execute()` — menus are now *parameterized* by commands, so the same command can sit on a menu, a button, and a keystroke; (4) add `Unexecute()` and an `Reversible()` test — commands that can't be undone (like scrolling) return false and are skipped; (5) the command history: after each `Execute()`, push the command; undo pops backwards calling `Unexecute()`, redo advances calling `Execute()` again. The past line of the history is a timeline the user scrubs through. This is the Command pattern discovered from constraints — and the reason "undo" in nearly every editor since is a stack of command objects.

## Anti-patterns
- **Distinguishing text from graphics in the representation** — special-casing characters vs. embedded elements destroys uniform traversal; one Glyph hierarchy handles both.
- **Wiring the formatting algorithm into the document structure** — linebreaking is exactly the kind of algorithm that changes (quality vs. speed trade-offs); hard-coding it forces redesign (algorithmic dependency).
- **Embellishment by subclassing** (`BorderedComposition`, `ScrollableBorderedComposition`, …) — combinatorial subclass explosion; enclosure objects compose instead.
- **`#ifdef`-style platform coupling** — spreading window-system conditionals through the code instead of confining platform variance behind WindowImp.
- **Adding each new analysis as a Glyph operation** — every new capability (word count, grammar) would touch every glyph class; Visitor inverts the dependency.

## Key Takeaways
1. Frame design problems as goals + constraints first; the pattern is the *conclusion* of the analysis, not the starting point.
2. Uniformity enables composition: one abstract class for all elements (Glyph) is what makes recursive composition, decoration, and traversal work.
3. Encapsulate the thing that varies per problem: representation (Composite), algorithm (Strategy), embellishment (Decorator), product family (Abstract Factory), platform (Bridge), request (Command), access order (Iterator), operation (Visitor).
4. These issues aren't document-editor-specific: portfolios use Composite, compilers use Strategy, "applications with a graphical user interface will probably apply at least Decorator and Command."

## Connects To
- **Ch 1**: the causes of redesign each Lexi problem instantiates (platform dependence, algorithmic dependence, subclass explosion).
- **Ch 3–5**: full catalog entries for all eight patterns applied here; Flyweight (Ch 4) completes the glyph-per-character story.
- **Ousterhout's deep modules**: Glyph is a small interface hiding enormous variety — the same design instinct, 25 years earlier.
