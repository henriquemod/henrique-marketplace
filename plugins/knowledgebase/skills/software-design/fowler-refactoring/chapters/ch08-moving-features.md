# Chapter 8: Moving Features

## Core Idea

Previous refactorings created, removed, and renamed program elements; this chapter moves them between contexts. As your understanding of the domain grows, the right home for a function, field, or statement changes — and the code must follow that understanding. The chapter covers three altitudes of movement: whole elements between modules/classes (Move Function, Move Field), individual statements across function boundaries (Move Statements into Function, Move Statements to Callers, Replace Inline Code with Function Call, Slide Statements), and loop restructuring (Split Loop, Replace Loop with Pipeline). It closes with the flamethrower: Remove Dead Code.

## Frameworks Introduced

- **Move Function** (formerly: Move Method)
  - When to use: a function references more elements of another context than of its own, or its callers live elsewhere; moving it next to its data improves encapsulation.
  - How: (1) Examine everything the function uses in its current context; move dependent callees first (least-coupled first). (2) Copy the function to the target context, adapt it (pass original-context elements as parameters or pass a context reference), give it a temporary name if needed. (3) Turn the original into a delegating function; test. (4) Consider Inline Function on the delegator to remove the middle man.
  - Caveat: check for polymorphism (super/subclass declarations) before moving a method. The harder the placement decision, the less it usually matters — pick one, learn, move again later.

- **Move Field**
  - When to use: a field is passed alongside another record's data on every call, a change in one record forces a change in another, or the same field must be updated in several structures — the data lives in the wrong place.
  - How: (1) Ensure the source field is encapsulated (Encapsulate Variable); test. (2) Create field + accessors on the target; ensure the source object can reach the target object. (3) Adjust the source accessors to use the target field; test. (4) Remove the original field; test.
  - Caveat: moving a per-object field to a shared object (e.g. per-account interestRate onto AccountType) changes observable behavior unless all values already agree — verify the data (Introduce Assertion, or log) before switching. Data structures matter more than behavior code: bad data structures breed code whose only job is coping with them.

- **Move Statements into Function** (inverse of: Move Statements to Callers)
  - When to use: the same statements execute at every call site of a function — the duplication belongs inside the callee, where a future change happens once.
  - How: (1) If needed, Slide Statements to get the repeated code adjacent to the call. (2) Single caller: cut, paste, test, done. (3) Multiple callers: Extract Function at one call site over the statements plus the call, with a searchable temporary name (e.g. `zznew`); convert remaining callers one at a time, testing each. (4) Inline Function the old function into the new one, then Rename Function back to the original (or better) name.
  - Caveat: only move statements in if they make sense as part of the called function; if they merely always travel together, extract both into a new function instead.

- **Move Statements to Callers** (inverse of: Move Statements into Function)
  - When to use: a formerly cohesive function now bundles behavior that must vary at some call sites — push the varying part out to the callers.
  - How: (1) Simple case (one or two callers): cut the line(s) and paste at each call site; test. (2) Otherwise: Extract Function over the statements that stay, under a temporary name (`zztmp`); Inline Function the original at each caller, one at a time, testing each; Change Function Declaration to restore the name.
  - Caveat: for small boundary shifts only. If the caller/callee boundary is fundamentally wrong, Inline Function everything and re-extract along better lines. Overridden methods: extract in every subclass so the remainder is identical, then remove subclass methods.

- **Replace Inline Code with Function Call**
  - When to use: inline code does the same thing as an existing function — a named call states purpose instead of mechanism and de-duplicates.
  - How: (1) Replace the inline code with a call to the existing function. (2) Test.
  - Caveat: only when the match is semantic, not coincidental — if changing the function's body should NOT change this code, don't call it. Test: does the function's name make sense here? Especially satisfying with library functions — no body to write at all.

- **Slide Statements** (formerly: Consolidate Duplicate Conditional Fragments)
  - When to use: related lines (same data structure, declaration far from first use) are interleaved with unrelated code; usually preparatory for Extract Function.
  - How: (1) Identify the target position; inspect every statement being slid over for interference — abort if any. (2) Cut and paste the fragment. (3) Test; on failure, slide in smaller steps or slide less code.
  - Caveat: the interference rules — can't slide before the declaration of something it references, past anything that references it, past a statement that modifies something it references, or (if it modifies) past anything referencing the modified element. Side-effect-free code reorders freely; Command-Query Separation is what lets you trust that. Sliding into a conditional duplicates the fragment per branch; sliding out consolidates it.

- **Split Loop**
  - When to use: one loop does two jobs (two accumulators, two concerns); every change forces understanding both.
  - How: (1) Copy the loop. (2) Delete the duplicate side effects from each copy so each does one job. (3) Test. Then usually Slide Statements + Extract Function per loop — a single-value loop can just return its value.
  - Caveat: yes, it iterates twice — separate refactoring from optimization. A loop is rarely the bottleneck; rejoining is easy if profiling ever says so, and clean loops often unlock better optimizations (each extracted loop is a candidate for Replace Loop with Pipeline or Substitute Algorithm).

- **Replace Loop with Pipeline**
  - When to use: an iteration loop reads better as a collection pipeline — top-to-bottom flow of map/filter operations instead of interleaved control flow.
  - How: (1) Introduce a fresh variable for the loop's collection. (2) From the top of the loop body, replace each behavior with a pipeline operation on that variable, testing after each. (3) When the loop body is empty (or only assigns an accumulator), delete the loop and assign the pipeline result.
  - Caveat: proceed one behavior at a time — dead code lingers in the loop mid-refactoring and that's fine; test each step.

- **Remove Dead Code**
  - When to use: code is never executed. It costs nothing at runtime but taxes every reader who must understand it and discover its irrelevance.
  - How: (1) If externally referenceable (a whole function), search for callers first. (2) Delete it. (3) Test.
  - Caveat: don't keep it "in case" and don't comment it out — version control remembers everything. Fowler can't recall ever regretting a deletion.

## Key Concepts

- **Context of a function** — every function lives somewhere (module, class, nesting function); moving means choosing a better context by examining callers, callees, and data used.
- **Delegating function** — after a move, the original becomes a thin forwarder; keep it or inline it (Remove Middle Man decision).
- **Collection pipeline** — processing expressed as chained operations, each consuming and producing a collection; **map** transforms each element, **filter** selects a subset.
- **Command-Query Separation** — value-returning functions have no side effects; the discipline that makes Slide Statements (and free reordering generally) safe.
- **Interference analysis** — two fragments interfere if data referenced by both is modified by either; the core safety check for sliding.
- **Refactoring vs. optimization** — make it clear first, optimize after profiling; the answer to Split Loop performance objections.
- **Pass value vs. pass object** — when moving a function, pass the specific datum (daysOverdrawn) or the whole source object (account); prefer the object once several data items are needed, especially if needs vary by subtype.
- **Temporary searchable names** — `zznew`/`zztmp`/`top_` prefixes mark in-flight code so static analysis and grep track the migration; rename at the end.

## Anti-patterns

- Keeping dead code "in case we need it" or commenting it out — that's version control's job.
- Avoiding Split Loop out of performance fear before ever profiling.
- Nested functions accumulating hidden data couplings — prefer module-level functions with ES2015 modules controlling visibility.
- Calling a function whose name doesn't fit the call site — either the name is bad (rename it) or the resemblance is coincidence (don't call it).
- Agonizing over the perfect home for a function — the harder the choice, the less it matters; place it, learn, move again.
- Sliding code over side-effecting statements without checking interference; control variables like `firstLine` flags (pipelines delete them).

## Code Examples

**Replace Loop with Pipeline** — CSV of offices, select India, return city + phone.

Before:
```js
function acquireData(input) {
  const lines = input.split("\n");
  let firstLine = true;
  const result = [];
  for (const line of lines) {
    if (firstLine) { firstLine = false; continue; }
    if (line.trim() === "") continue;
    const record = line.split(",");
    if (record[1].trim() === "India") {
      result.push({city: record[0].trim(), phone: record[2].trim()});
    }
  }
  return result;
}
```

After:
```js
function acquireData(input) {
  const lines = input.split("\n");
  return lines
    .slice  (1)
    .filter (line => line.trim() !== "")
    .map    (line => line.split(","))
    .filter (fields => fields[1].trim() === "India")
    .map    (fields => ({city: fields[0].trim(), phone: fields[2].trim()}))
    ;
}
```

What it demonstrates: each loop behavior becomes one pipeline stage (slice kills the `firstLine` control variable, filters and maps replace conditionals), read top-to-bottom like a table.

## Reference Tables

| Refactoring | Use when | Core mechanic |
|---|---|---|
| Move Function | Function references another context more than its own | Copy to target, adapt, delegate from original, maybe inline delegator |
| Move Field | Data passed/updated together across records; field in wrong structure | Encapsulate, create target field, redirect accessors, remove original |
| Move Statements into Function | Same statements precede/follow every call | Extract statements + call under temp name, convert callers, inline, rename |
| Move Statements to Callers | Common behavior must vary at some call sites | Extract the part that stays, inline original at each caller, rename |
| Replace Inline Code with Function Call | Inline code duplicates an existing function's purpose | Replace with the call; test |
| Slide Statements | Related lines separated by unrelated code | Check interference, cut and paste fragment, test |
| Split Loop | One loop, two jobs | Copy loop, delete duplicate side effects per copy, extract each |
| Replace Loop with Pipeline | Loop expressible as map/filter chain | Migrate behaviors top-down into pipeline ops, delete loop |
| Remove Dead Code | Code never executed | Search for references, delete, test |

## Worked Example

**Move Function between classes** — bank charge on `Account`, with account types about to get their own charging algorithms.

Before:
```js
class Account {
  get bankCharge() {
    let result = 4.5;
    if (this._daysOverdrawn > 0) result += this.overdraftCharge;
    return result;
  }
  get overdraftCharge() {
    if (this.type.isPremium) {
      const baseCharge = 10;
      if (this.daysOverdrawn <= 7) return baseCharge;
      else return baseCharge + (this.daysOverdrawn - 7) * 0.85;
    }
    else return this.daysOverdrawn * 1.75;
  }
}
```

Steps:
1. Examine what `overdraftCharge` uses: `isPremium` (belongs to type) and `daysOverdrawn` (varies per account — must stay on Account and be passed in). Decide nothing else moves with it.
2. Copy the body into `AccountType` as `overdraftCharge(daysOverdrawn)`; adapt: `isPremium` becomes plain `this.isPremium`, `daysOverdrawn` becomes the parameter.
3. Replace the original body with a delegation: `get overdraftCharge() { return this.type.overdraftCharge(this.daysOverdrawn); }` — test here.
4. Decide the delegator's fate: inlining puts `this.type.overdraftCharge(this.daysOverdrawn)` directly in `bankCharge`, removing the middle man.
5. Revisit the parameter: if the type needs more account data (likely, since needs will vary by type), pass the whole account instead — `this.type.overdraftCharge(this)`, with the type reading `account.daysOverdrawn`.

After:
```js
class Account {
  get bankCharge() {
    let result = 4.5;
    if (this._daysOverdrawn > 0)
      result += this.type.overdraftCharge(this.daysOverdrawn);
    return result;
  }
}
class AccountType {
  overdraftCharge(daysOverdrawn) {
    if (this.isPremium) {
      const baseCharge = 10;
      if (daysOverdrawn <= 7) return baseCharge;
      else return baseCharge + (daysOverdrawn - 7) * 0.85;
    }
    else return daysOverdrawn * 1.75;
  }
}
```

## Key Takeaways

1. Modularity means most changes require understanding only a small part of the program; moving elements is how the code catches up with your growing understanding of where things belong.
2. Move in small, verifiable steps: copy first, delegate, test, then delete — static analysis and tests flag problems at each stage before the point of no return.
3. Data structure quality dominates: get fields into the right record and the behavior code simplifies itself; leave them wrong and complexity compounds.
4. Statement-level moves (into function / to callers) are how you renegotiate a function's boundary as duplication appears or shared behavior starts to vary — they are exact inverses.
5. Reordering safety hinges on side effects: side-effect-free code slides freely; anything else demands interference analysis, and small slides beat big ones when tests fail.
6. One loop, one job; better yet, no loop — Split Loop then Extract Function, or go straight to a collection pipeline. Optimize only after profiling proves a cost.
7. Delete dead code on sight; version control is your archive, not comments.

## Connects To

- **Chapter 6 (First Set of Refactorings)**: Extract Function, Inline Function, Inline Variable, Encapsulate Variable, Rename/Change Function Declaration are the moving parts of nearly every mechanic here; Combine Functions into Class / Extract Class create new contexts to move into.
- **Chapter 7 (Encapsulation)**: Encapsulate Record eases Move Field on bare records; Remove Middle Man governs the delegator-keep-or-inline decision after Move Function.
- **Chapter 2**: "Refactoring and Performance" — the argument that neutralizes Split Loop objections.
- **Chapter 9 (Organizing Data)**: Split Variable reduces the state updates that make sliding risky; Introduce Assertion validates shared-field moves.
- **Chapter 10**: Substitute Algorithm often follows Split Loop (e.g. `Math.min(...people.map(p => p.age))`).
