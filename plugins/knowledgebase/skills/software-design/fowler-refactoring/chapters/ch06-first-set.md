# Chapter 6: A First Set of Refactorings

## Core Idea

The refactorings you use daily. Extraction is about naming: pull code into a function or expression into a variable so the name states intent. Since understanding evolves, you need the inverses (Inline Function, Inline Variable) and the renamers (Change Function Declaration, Rename Variable — the latter often riding on Encapsulate Variable). Once low-level functions exist, group them upward: Introduce Parameter Object for data clumps, Combine Functions into Class or Transform for behavior + data, and Split Phase to compose modules into sequential processing stages. Every mechanic follows the same rhythm: tiny step, test, next step.

## Frameworks Introduced

- **Extract Function** (formerly Extract Method; inverse: Inline Function)
  - When to use: separation of intent from implementation — if you must expend effort to see what a fragment does, extract it and name it for *what*, not *how*. Length is irrelevant; one-line functions are fine when the name adds distance between intent and implementation.
  - How: (1) Create a new function named after its purpose. (2) Copy the code in; pass any out-of-scope locals as parameters (if a local is only used inside, move its declaration in; if one local is assigned and used outside, return it). (3) Replace the original code with a call. (4) Test, then hunt for duplicates to replace with calls.
  - Key caveat: many assigned locals → abandon the extraction; apply Split Variable or Replace Temp with Query first, then retry. A comment atop a fragment is usually the new function's name.

- **Inline Function** (formerly Inline Method; inverse: Extract Function)
  - When to use: the body is as clear as the name; or a badly factored group — inline everything into one big function, then re-extract properly; or excessive delegation indirection.
  - How: (1) Verify it isn't a polymorphic method overridden by subclasses. (2) Find all calls; replace each with the body, testing after each. (3) Remove the definition.
  - Key caveat: if you hit recursion, multiple return points, or no accessors — don't do this refactoring.

- **Extract Variable** (formerly Introduce Explaining Variable; inverse: Inline Variable)
  - When to use: an expression is complex and hard to read; a local name breaks it into graspable, debuggable parts.
  - How: (1) Ensure the expression is side-effect-free. (2) Declare an immutable variable set to a copy of the expression. (3) Replace each occurrence, testing after each.
  - Key caveat: if the name is meaningful beyond this function, extract a function/method instead — in a class, promoting sub-expressions to getters is easy and shares them.

- **Inline Variable** (formerly Inline Temp; inverse: Extract Variable)
  - When to use: the name says nothing the expression doesn't; or the variable is blocking refactoring of neighboring code.
  - How: (1) Check the right-hand side is side-effect-free. (2) Make the variable `const` and test — proves single assignment. (3) Replace references one by one, testing; remove declaration.

- **Change Function Declaration** (aka Rename Function, Change Signature; formerly Rename Method / Add Parameter / Remove Parameter)
  - When to use: function declarations are the joints of a system. Rename the moment you understand a better name (never appease the demon *Obfuscatis*); change parameters to widen applicability and cut coupling (phone-formatter taking a person vs. a phone number).
  - How (simple): change the declaration, update every caller, test. Separate renaming from parameter changes into distinct steps.
  - How (migration): (1) Extract the whole body into a new function (temporary searchable name if needed). (2) Add parameters via the simple mechanics. (3) Inline the old function into callers one at a time, testing. (4) Rename the new function to the final name.
  - Key caveat: use migration when there are many/hard-to-reach callers, polymorphism, or a published API — for a published API, stop after creating the new function, deprecate the old, and let clients migrate.

- **Encapsulate Variable** (formerly Self-Encapsulate Field, Encapsulate Field)
  - When to use: data is harder to move than functions — you can't leave a forwarding stub for data. Before moving or renaming widely accessed data, route all access through functions. The wider the scope, the more it matters; it's the first move on any global.
  - How: (1) Write getter/setter functions. (2) Replace each reference with the appropriate call, testing each. (3) Restrict the variable's visibility (e.g., own module exporting only accessors). (4) Consider Encapsulate Record for the value.
  - Key caveat: basic encapsulation controls the *reference*, not the *content* — return a copy or wrap in a class to control mutation. Immutable data barely needs encapsulation at all.

- **Rename Variable**
  - When to use: a name's importance scales with breadth of use — lambda one-letters are fine; persistent fields deserve real care.
  - How: (1) If widely used, Encapsulate Variable first. (2) Find and change every reference. (3) Test.
  - Key caveat: for constants (or client-read-only variables), rename gradually via a copy: `const companyName = "..."; const cpyNm = companyName;`, migrate references, delete the old.

- **Introduce Parameter Object**
  - When to use: the same clump of data travels together through function after function — make the relationship explicit and shrink parameter lists.
  - How: (1) Create a structure — prefer a class, ideally a Value Object. (2) Change Function Declaration to add the new parameter. (3) Adjust each caller to pass an instance, testing. (4) Replace uses of each original parameter with the structure's element; remove the parameter; test.
  - Key caveat: the real payoff is downstream — new abstractions attract behavior (e.g., `range.contains(temp)`) and can reshape the domain picture.

- **Combine Functions into Class**
  - When to use: a group of functions operates closely on a common body of data passed around as arguments.
  - How: (1) Encapsulate Record on the shared data (Introduce Parameter Object first if it isn't a record yet). (2) Move Function each function into the class, dropping arguments now available as members. (3) Extract remaining data-manipulating logic and move it in.
  - Key caveat: prefer a class over the transform variant when clients *update* the core data — derivations stay consistent. A getter for derived data hides field-vs-computed (Uniform Access Principle).

- **Combine Functions into Transform**
  - When to use: the same derived values are computed in many places; gather all derivation logic in one function that takes the source record and yields an enriched record.
  - How: (1) Write a transform that deep-copies the input (`_.cloneDeep`) and returns it. (2) Move one derivation at a time into the transform as a new field; repoint clients; test. (3) Add a test asserting the original record is unchanged.
  - Key caveat: if the source data mutates, the stored derivations go stale — use Combine Functions into Class instead. Name it `enrich...` when output is input-plus-more, `transform...` when it's genuinely different.

- **Split Phase**
  - When to use: one block of code deals with two different things — the tell is different sections using different sets of data and functions (compiler pipeline is the canonical case: tokenize → parse → optimize → generate).
  - How: (1) Extract the second phase into its own function. (2) Introduce an intermediate data structure as an extra argument. (3) For each second-phase parameter used by the first phase, move it into the intermediate structure, testing each. (4) Extract the first phase into a function returning the structure.

## Key Concepts

- **Intent vs. implementation separation** — the decisive test for Extract Function; size and reuse arguments are secondary. Kent Beck's Smalltalk `highlight` calling only `reverse` proves the name can be longer than the body and still pay.
- **Migration mechanics** — the extract-then-inline maneuver that turns any risky signature change into a series of per-caller safe steps; also the pattern for evolving published APIs via deprecation.
- **Encapsulation as first move on shared data** — you can forward functions but not data, so wrap widely used data in accessors *before* moving, renaming, or validating it.
- **Reference vs. value encapsulation** — accessors control reassignment; controlling content needs copy-on-read, copy-on-write, or a read-only wrapper class — and only one level deep per wrapper.
- **Immutability as a substitute for encapsulation** — data that never changes can be freely copied and needs no update hooks.
- **Data clump → value object → behavior magnet** — Introduce Parameter Object seeds abstractions (Range) that progressively absorb behavior across the codebase.
- **Intermediate data structure** — the explicit contract between phases in Split Phase; also the enriched record in a transform.
- **Temporary searchable names** — `zz_addReservation`, `xxNEWinNewEngland`: deliberately ugly placeholders that make the final rename mechanical.
- **Small steps with retreat** — if a fast, confident step breaks the tests, revert to the last green state and redo it in smaller steps "with a touch of mortification."

## Anti-patterns

- Extracting without a better name: if you can't name the fragment more meaningfully than the code, don't extract it.
- Leaving a bad name because "it's just a name" — every future reader re-derives what you already learned.
- Bundling a rename with a parameter change in one step — separate them; if trouble hits, fall back to migration mechanics.
- Inlining in the presence of polymorphism, recursion, or multiple returns — complexity there is a signal to *not* inline.
- Overloaded Getter/Setter (same function name for read and write, distinguished by argument) — Fowler explicitly dislikes it.
- Self-encapsulation everywhere: if a class is big enough to need accessors for its own fields, split the class instead (though it's a fine prelude to splitting).
- Using a transform on data that gets updated — stale derived fields; that's the class's job.
- Fretting over function-call overhead — modern compilers often optimize small functions better; follow general performance guidelines instead.

## Code Examples

Extract Function with an assigned local variable (the tricky case — the variable is used after the extracted code, so it becomes the return value):

Before:
```js
function printOwing(invoice) {
  let outstanding = 0;
  printBanner();
  // calculate outstanding
  for (const o of invoice.orders) {
    outstanding += o.amount;
  }
  recordDueDate(invoice);
  printDetails(invoice, outstanding);
}
```

After (declaration slid to point of use, loop extracted, result returned, temp renamed to `result`, caller's variable made `const`):
```js
function printOwing(invoice) {
  printBanner();
  const outstanding = calculateOutstanding(invoice);
  recordDueDate(invoice);
  printDetails(invoice, outstanding);
}
function calculateOutstanding(invoice) {
  let result = 0;
  for (const o of invoice.orders) {
    result += o.amount;
  }
  return result;
}
```

What it demonstrates: turning an assigned local into a query's return value — the comment disappears because the function name now says it.

## Reference Tables

| Refactoring | Use when | Core mechanic |
|---|---|---|
| Extract Function | Fragment needs effort to understand; comment marks a block | New function named by purpose; pass locals as params; assigned local becomes return value |
| Inline Function | Body as clear as name; over-delegation | Replace each call with body, test each; delete definition |
| Extract Variable | Expression too complex to read | Immutable variable = named sub-expression; substitute occurrences |
| Inline Variable | Name adds nothing; variable blocks refactoring | Make const to prove single assignment; substitute expression; delete |
| Change Function Declaration | Bad name; wrong parameters; coupling to change | Simple: edit + update all callers. Migration: extract new → inline old caller-by-caller |
| Encapsulate Variable | Data used beyond one function must move/change | Getter/setter, replace references, restrict visibility |
| Rename Variable | Name no longer matches understanding | Change every reference (encapsulate first if widespread; copy trick for constants) |
| Introduce Parameter Object | Same data clump in multiple signatures | Value-object class; add param; migrate element uses; drop old params |
| Combine Functions into Class | Function group shares a common data body that mutates | Encapsulate Record + Move Function into the class |
| Combine Functions into Transform | Repeated derivations over read-only data | Deep-copy transform that enriches the record with derived fields |
| Split Phase | One block does two things with distinct data/function sets | Extract phase 2; pass intermediate structure; migrate params into it; extract phase 1 |

## Worked Example

Change Function Declaration, migration mechanics — replacing a parameter with one of its properties. `inNewEngland` should take a state code, not a customer, so it can be reused and decoupled from customers.

Before:
```js
function inNewEngland(aCustomer) {
  return ["MA", "CT", "ME", "VT", "NH", "RI"].includes(aCustomer.address.state);
}
// caller
const newEnglanders = someCustomers.filter(c => inNewEngland(c));
```

Steps, in order:
1. Prepare the body: Extract Variable on the value that will become the new parameter — `const stateCode = aCustomer.address.state;`.
2. Extract Function on the remainder into a new function with a temporary, searchable name:
```js
function inNewEngland(aCustomer) {
  const stateCode = aCustomer.address.state;
  return xxNEWinNewEngland(stateCode);
}
function xxNEWinNewEngland(stateCode) {
  return ["MA", "CT", "ME", "VT", "NH", "RI"].includes(stateCode);
}
```
3. Inline Variable in the old function so it's a pure forwarder: `return xxNEWinNewEngland(aCustomer.address.state);`.
4. Inline Function on the old function, one caller at a time, testing after each — each caller now calls `xxNEWinNewEngland(c.address.state)`.
5. Change Function Declaration once more (a plain rename) to give the new function the original name.

After:
```js
function inNewEngland(stateCode) {
  return ["MA", "CT", "ME", "VT", "NH", "RI"].includes(stateCode);
}
// caller
const newEnglanders = someCustomers.filter(c => inNewEngland(c.address.state));
```

Same skeleton handles adding a parameter (the `addReservation` → `zz_addReservation(customer, isPriority)` example, where Introduce Assertion — `assert(isPriority === true || isPriority === false)` — catches callers not yet migrated). Automated rename tools make migration less often *necessary* but make its extract/inline steps faster and safer when tools can't do the whole change.

## Key Takeaways

1. Extract when intent and implementation diverge; inline when the indirection stops paying. The pair is cheap to reverse, so extraction experiments cost only what you learn.
2. Names are the leverage point: a comment that explains a block is an extraction waiting for a name; a confusing function name must be fixed the moment you know a better one.
3. Any signature change reduces to extract-new + inline-old, giving you a per-caller, always-green migration path — including deprecation windows for published APIs.
4. Encapsulate before you manipulate data: accessors turn the hard problem of moving data into the easy problem of moving functions.
5. Data clumps become parameter objects become value objects become behavior-rich abstractions — the refactoring is the *start* of the payoff, not the end.
6. Choose class vs. transform for grouped derivations by mutability: class if the source data updates, transform if it's read-only.
7. Split code into sequential phases whenever different sections use different data and functions; the intermediate structure makes the seam explicit.

## Connects To

- **Chapter 1**: the theater-billing example is built almost entirely from this set (Extract Function, Split Phase into a calculation phase + rendering phase, Change Function Declaration).
- **Chapter 3 (Code Smells)**: Long Function, Data Clumps, Long Parameter List, Comments, Global Data motivate these moves.
- **Chapter 7 (Encapsulation)**: Encapsulate Record continues where Encapsulate Variable and Combine Functions into Class leave off.
- **Chapter 8 (Moving Features)**: Move Function, Slide Statements, and Move Statements to Callers are the supporting mechanics referenced throughout (nested-function extraction, cautious inlining).
- **Chapter 9**: Split Variable and Replace Temp with Query rescue extractions blocked by messy locals.
- **Chapter 10/11**: Introduce Assertion guards migration steps; Replace Inline Code with Function Call finishes Extract Function's duplicate hunt.
