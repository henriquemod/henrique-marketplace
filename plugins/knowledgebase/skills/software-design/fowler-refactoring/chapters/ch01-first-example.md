# Chapter 1: Refactoring: A First Example

## Core Idea

Refactoring is changing code in tiny, behavior-preserving steps — each verified by tests and committed — so that structure improves continuously and a needed feature change becomes easy. The trigger is always an upcoming change: "if you have to add a feature to a program but the code is not structured conveniently, first refactor the program to make the feature easy to add, then add the feature."

## Frameworks Introduced

- **Extract Function**: turn a fragment of code into its own function, named after *what it does*, not how.
  - When to use: you had to work to figure out what a fragment does — persist that insight into the code before it evaporates from your head.
  - How: (1) scan the fragment for variables that fall out of scope: read-only ones become parameters, a single modified one becomes the return value (initialize it inside); (2) move the fragment; (3) call it from the original site; (4) compile-test-commit; (5) immediately polish: rename the return value to `result`, rename parameters to type-based names (`aPerformance`).
  - Why it works: names replace re-comprehension — with a good name you never read the body again. Failure mode: extracting with a bad name is worse than not extracting; and extracting while many local variables are in scope makes the mechanics painful (remove temps first).

- **Replace Temp with Query**: replace a temporary variable with a function that computes the value.
  - When to use: a temp is only useful inside one long routine and blocks decomposition (e.g. `play`, `format`, `thisAmount`).
  - How: extract the right-hand side into a function (`playFor`), then Inline Variable so every reader calls the query; then Change Function Declaration to delete parameters that callees can now compute themselves.
  - Why it works: temps create local scope that every extraction must negotiate; queries are callable from anywhere. Failure mode: it recomputes (the play lookup ran 1x per loop, now 3x) — Fowler does it anyway: performance impact is almost always negligible, and well-factored code is far easier to tune later.

- **Inline Variable**: replace all references to a variable with the expression/query that produces it, then delete the variable.
  - When to use: the variable no longer earns its name — it just holds a query result.
  - How: substitute the query at each use site, compile-test-commit, remove the declaration.

- **Change Function Declaration**: rename a function or change its parameter list.
  - When to use: the name doesn't say what it does (`format` → `usd`), or a parameter is now redundant.
  - How: in two safe steps — first make the body stop using the old parameter (call the query instead), compile-test-commit, then remove the parameter.

- **Split Loop**: duplicate a loop so each copy does exactly one thing.
  - When to use: a loop accumulates two unrelated values, so neither can be extracted alone.
  - How: copy the loop, delete different halves of the body from each copy; accept the "extra" iteration.

- **Slide Statements**: move a declaration or statement next to the code that uses it.
  - When to use: after Split Loop, to bring an accumulator's initialization adjacent to its loop so the pair can be extracted together.

- **Replace Loop with Pipeline**: rewrite an accumulation loop as a collection pipeline (`reduce`, `map`).
  - When to use: the loop is a pure fold over a collection.

- **Split Phase**: divide computation from presentation via an intermediate data structure.
  - When to use: the same logic must feed two outputs (plain text and HTML statements) — never by copy-paste.
  - How: (1) Extract Function around the second phase (rendering); (2) introduce an empty intermediate object and pass it in; (3) move data onto it field by field (customer, performances), removing render-side parameters as they become redundant; (4) enrich records via `map(enrichPerformance)` on *copies* (`Object.assign({}, aPerformance)`) to keep inputs immutable; (5) Move Function to pull each calculation (`playFor`, `amountFor`, `volumeCreditsFor`, totals) into phase one; (6) extract phase one as `createStatementData` in its own file.

- **Replace Conditional with Polymorphism**: move each leg of a type-based conditional into a subclass override.
  - When to use: several functions switch on the same type code, and new types keep arriving.
  - How: first host the logic in a class (Performance Calculator via Move Function); then Replace Type Code with Subclasses — which in JavaScript requires Replace Constructor with Factory Function, since constructors can't return subclasses; then push each `case` down into its subclass one at a time, leaving a tombstone (`throw new Error('subclass responsibility')`) in the superclass when no default makes sense, or keeping the common case as the superclass default when most types share it (as with `volumeCredits`).

## Key Concepts

- **Compile-test-commit rhythm**: after *every* micro-step, run the tests and commit locally so any mistake is one small diff away from a known-good state.
- **Small steps**: the counterintuitive secret — tiny steps are *faster*, because the code never breaks and steps compose into large changes.
- **Self-testing code**: tests that check their own results (green/red), runnable with a keystroke — the prerequisite for any refactoring.
- **Intermediate data structure**: the record passed between phases in Split Phase; it decouples calculation from every renderer.
- **Enrichment**: progressively adding computed fields (`play`, `amount`, `volumeCredits`, totals) to copies of input records.
- **Immutability preference**: treat passed-in data as immutable; copy before enriching, because mutable shared state rots fast.
- **Naming conventions**: return value is always `result`; parameters carry their type with an indefinite article (`aPerformance`); rename freely and repeatedly — the right name often appears only on a second pass.
- **Campsite rule**: always leave the codebase healthier than you found it — never perfect, just better.
- **Tombstone**: a deliberate `throw` left where dead code used to be, so a wrong call fails loudly.

## Mental Models

- **Think of understanding as volatile memory**: when you decode what code does, that insight lives only in your head — persist it immediately by extracting and naming a function, so the code tells the next reader.
- **Use "changes arrive in battalions" when sizing a fix**: feature requests never come alone; if users want new play types now, more variation is coming within six months — build the structure (polymorphism) that absorbs the whole battalion, not the one request.
- **Think of tests as a bug detector**: you state the intent twice (code and test); to fool the detector you'd have to make the same mistake in both places.
- **Use the two-hats question — "am I refactoring or adding function?"** — the chapter's arc is strict: structure first (no behavior change), then the HTML feature drops in as seven lines.

## Anti-patterns

- **Copy-paste the function and edit it (statement → htmlStatement by duplication)**: every future billing-rule change must now be made twice, consistently, forever — duplication is the threat, not the copying itself.
- **Refactoring without tests**: you are human; without an automated detector, small errors compound into a long debugging episode.
- **Big-bang steps**: bundling many edits before testing means a failure could be anywhere. When a test fails mid-refactoring and the fix isn't obvious, revert to the last good commit and redo in smaller steps.
- **Premature performance worry**: refusing to re-run a loop or re-query a lookup "for speed" blocks factoring; most code doesn't matter to performance, and well-factored code tunes easier afterward.
- **Judging code by taste**: "ugly vs. clear" isn't aesthetics — the real test of good code is how easily it can be changed.

## Code Examples

Before — type logic as a conditional inside `amountFor`:

```js
function amountFor(aPerformance) {
  let result = 0;
  switch (aPerformance.play.type) {
  case "tragedy":
    result = 40000;
    if (aPerformance.audience > 30) {
      result += 1000 * (aPerformance.audience - 30);
    }
    break;
  case "comedy":
    result = 30000;
    if (aPerformance.audience > 20) {
      result += 10000 + 500 * (aPerformance.audience - 20);
    }
    result += 300 * aPerformance.audience;
    break;
  default:
    throw new Error(`unknown type: ${aPerformance.play.type}`);
  }
  return result;
}
```

After — a factory selects a subclass; each type owns its calculation:

```js
function createPerformanceCalculator(aPerformance, aPlay) {
  switch(aPlay.type) {
  case "tragedy": return new TragedyCalculator(aPerformance, aPlay);
  case "comedy" : return new ComedyCalculator(aPerformance, aPlay);
  default:
    throw new Error(`unknown type: ${aPlay.type}`);
  }
}

class TragedyCalculator extends PerformanceCalculator {
  get amount() {
    let result = 40000;
    if (this.performance.audience > 30) {
      result += 1000 * (this.performance.audience - 30);
    }
    return result;
  }
}

class ComedyCalculator extends PerformanceCalculator {
  get amount() {
    let result = 30000;
    if (this.performance.audience > 20) {
      result += 10000 + 500 * (this.performance.audience - 20);
    }
    result += 300 * this.performance.audience;
    return result;
  }
  get volumeCredits() {
    return super.volumeCredits + Math.floor(this.performance.audience / 5);
  }
}
```

What it demonstrates: the type check collapses from two scattered functions into one creation point; adding a play type becomes "write a subclass, register it in the factory" instead of editing every conditional.

## Worked Example

**Starting shape**: one 44-line `statement(invoice, plays)` — a loop mixing a pricing `switch`, volume-credit accumulation, currency formatting, and string building. Two pending changes motivate everything: an HTML statement, and new play types.

**Phase 0 — Tests first.** Before touching anything, build self-testing string comparisons against verified reference statements. Non-negotiable.

**Phase 1 — Decompose into named functions.** The decision sequence:
1. The `switch` is the most obvious seam → **Extract Function** `amountFor(perf, play)`; rename its internals (`thisAmount` → `result`, `perf` → `aPerformance`).
2. The `play` temp blocks further extraction → **Replace Temp with Query** (`playFor`), **Inline Variable**, then **Change Function Declaration** to drop `amountFor`'s `play` parameter. Rule applied: *remove local variables before extracting anything else* — accepting a tripled lookup, because factoring beats micro-performance.
3. Inline `thisAmount`; **Extract Function** `volumeCreditsFor` (an accumulator: shadow the variable inside, return it).
4. `format` temp → declared function, renamed to `usd` via **Change Function Declaration** (fold the `/100` in while at it).
5. `volumeCredits` accumulator, the hard one, falls to a canonical four-step: **Split Loop** → **Slide Statements** → **Extract Function** (`totalVolumeCredits`) → **Inline Variable**. Repeat for `totalAmount` (using a throwaway name, `appleSauce`, when the good name is taken by the variable, then renaming once the variable is gone).
   Result: a 7-line `statement` that only orchestrates printing; all calculation lives in nested helpers.

**Phase 2 — Split Phase.** HTML output must reuse the calculations, so: extract `renderPlainText`, introduce an intermediate `statementData` object, move `customer` and `performances` onto it, enrich each performance copy with `play`, `amount`, `volumeCredits` (Move Function on each calculation), add the two totals (passing `data` explicitly rather than closing over it), **Replace Loop with Pipeline** on the totals, and extract `createStatementData` into its own file. `htmlStatement` = `renderHtml(createStatementData(invoice, plays))` — zero duplicated logic. Line count grew from 44 to ~70; Fowler accepts it: the extra code buys separation of calculation from layout.

**Phase 3 — Polymorphic calculator.** New play types will change both pricing and credits, so both conditionals should live with the type: create `PerformanceCalculator`, **Move Function** the `amount` and `volumeCredits` logic into it (copy, adapt, delegate, then **Inline Function**), apply **Replace Type Code with Subclasses** via **Replace Constructor with Factory Function**, then **Replace Conditional with Polymorphism** — tragedy's amount down first (with a paranoid `throw 'bad thing'` left in the old case), then comedy's; superclass `amount` becomes a "subclass responsibility" tombstone, while `volumeCredits` keeps the common ≥30-audience rule as the superclass default and only comedy overrides.

**Final shape**: `statement.js` (two thin render functions over shared data) + `createStatementData.js` (enrichment driven by a factory-selected polymorphic calculator). Three big moves: decompose → split phase → polymorphism — each adding structure that communicates intent.

## Key Takeaways

1. Refactor *before* adding a feature when the current structure makes the feature awkward — then the feature is trivial.
2. Never refactor without self-checking tests; run them and commit after every single step.
3. When steps go wrong and the fix isn't obvious, revert to the last green commit and retry in smaller steps — small steps are how you go fast.
4. Eliminate temporary variables (Replace Temp with Query) before extracting; local scope is what makes extraction hard.
5. Ignore performance while refactoring; tune afterward on the well-factored result, where better optimizations become visible.
6. Duplication, not code length, is the enemy: 70 clear lines beat 44 tangled ones, and Split Phase beats copy-paste for a second output format.
7. When multiple functions branch on the same type code, consolidate the conditional into one factory and let polymorphism carry the variation.

## Connects To

- **Ch. 2 (Principles of Refactoring)**: the definition, the two hats, when to refactor, and the economics behind "changes come in battalions".
- **Ch. 3 (Bad Smells)**: this chapter enacts cures for Duplicated Code, Long Function, Mutable Data, and Repeated Switches.
- **Ch. 4 (Building Tests)**: the self-testing safety net assumed in step zero.
- **Ch. 6–7 (First Set of Refactorings / Encapsulation)**: catalog entries for Extract Function, Inline Variable, Change Function Declaration, Split Phase.
- **Ch. 8–12**: Move Function, Split Loop, Slide Statements, Replace Loop with Pipeline, Replace Conditional with Polymorphism, Replace Type Code with Subclasses, Replace Constructor with Factory Function in full catalog form.
