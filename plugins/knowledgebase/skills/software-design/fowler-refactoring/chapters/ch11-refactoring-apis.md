# Chapter 11: Refactoring APIs

## Core Idea

Modules and their functions are the building blocks of software; APIs are the joints that connect them. Good APIs must be refactored as understanding improves. The chapter's guiding principles: **separate functions that change data from functions that only read it** (command-query separation), **make the caller's intent explicit** (no flag arguments, factory functions with meaningful names), and **deliberately choose what callers must know versus what the function resolves itself** (parameter vs. query, whole object vs. unpacked values). API design is responsibility allocation — and since those decisions are never final, you need reliable refactorings in both directions.

## Frameworks Introduced

- **Separate Query from Modifier**
  - When to use: a function returns a value AND has observable side effects; value-returning functions should be side-effect-free (command-query separation).
  - How: (1) Copy the function, name it as a query; (2) strip all side effects from the copy; (3) at each call site that uses the return value, call the query first, then the original; (4) remove return values from the original; often finish by having the modifier call the query.
  - Caveat: "observable" is the key word — caching a query result mutates state but isn't observable, so it doesn't violate the rule. Fowler doesn't demand 100% purity, just follows it most of the time.

- **Parameterize Function** (formerly Parameterize Method)
  - When to use: two or more functions do nearly identical logic differing only in literal values.
  - How: (1) Pick one similar function; (2) use Change Function Declaration to add the literals as parameters; (3) update its callers to pass the literal; (4) replace literals in the body with the parameters, then redirect each sibling function's callers to the parameterized version, testing each step.
  - Caveat: for range-band logic, start from the middle band and use `Infinity` for the open-ended top band; keep a logically redundant guard clause if it documents intent.

- **Remove Flag Argument** (formerly Replace Parameter with Explicit Methods)
  - When to use: callers pass a literal boolean/enum/string to tell the function which behavior to run — the flag hides the available operations and `true` at a call site means nothing to a reader.
  - How: (1) Create an explicit function per flag value — via Decompose Conditional if the flag drives a top-level conditional, otherwise as thin wrapper functions; (2) replace each call that passes a literal with the explicit function; (3) remove or restrict the original.
  - Caveat: it's only a flag argument if callers set it with a *literal*, not with data flowing through the program; calls that pass data can keep the original signature. Multiple flags on one function suggest it does too much — decompose instead.

- **Preserve Whole Object**
  - When to use: code derives several values from a record only to pass them to a function — pass the record itself and let the function derive what it needs; more resilient to change, shorter parameter lists.
  - How: (1) Create an empty function with the desired signature under a searchable placeholder name (e.g. `xxNEW...`); (2) fill its body with a call to the old function, mapping new parameter to old; (3) migrate callers one at a time (removing now-dead derivation code); (4) Inline Function on the original, then rename.
  - Caveat: skip it if you don't want the called function coupled to the whole object — typical across module boundaries. Unpacking values just to run logic on them is the Feature Envy smell: the logic may belong on the object. An object passing several of its own values can pass `this`.

- **Replace Parameter with Query** (formerly Replace Parameter with Method; inverse of **Replace Query with Parameter**)
  - When to use: a caller passes a value the function could easily determine itself — that's duplication that burdens every caller.
  - How: (1) If needed, Extract Function on the parameter's computation; (2) replace references to the parameter in the body with the query expression, testing as you go; (3) Change Function Declaration to drop the parameter.
  - Caveat: don't do it if the query adds an unwanted dependency into the function body, and never trade a parameter for access to a mutable global — you'd destroy referential transparency. Safest case: the parameter is derivable from another parameter already in the list.

- **Replace Query with Parameter** (inverse of **Replace Parameter with Query**)
  - When to use: a function body references something you want it decoupled from (a global, an element you plan to move) — push the resolution out to callers; also makes functions pure/referentially transparent and easier to test.
  - How: (1) Extract Variable on the query result; (2) Extract Function on the rest of the body (searchable name); (3) Inline Variable, then Inline Function on the original; (4) rename the new function to the original name.
  - Caveat: callers get more complicated — that's the price of reduced coupling. The tension between long parameter lists and shared-scope coupling has no permanent right answer, which is why you must know this refactoring *and* its inverse. A common pattern: a core of pure functions wrapped by a shell handling I/O and mutable state.

- **Remove Setting Method**
  - When to use: a field should never change after construction — an available setter falsely signals mutability.
  - How: (1) If the value isn't already a constructor argument, use Change Function Declaration to add it; (2) replace every setter call outside the constructor with construction-time initialization, testing each; (3) Inline Function on the setter and make the field immutable if possible.
  - Caveat: if a setter call updates a shared reference object and can't be replaced by creating a new object, abandon the refactoring. Common triggers: accessor-everywhere style, and creation scripts (constructor + setter sequence) whose setters are never meant to run again.

- **Replace Constructor with Factory Function** (formerly Replace Constructor with Factory Method)
  - When to use: constructors are constrained — fixed name, must return an instance of their own class, need `new`, awkward where a plain function is expected; a factory has none of these limits.
  - How: (1) Write a factory function whose body calls the constructor; (2) replace each constructor call with the factory, testing each; (3) restrict the constructor's visibility as much as possible.
  - Caveat: passing a type code as a string literal to the factory is itself a smell — prefer named factories per type (`createEngineer(name)` over `createEmployee(name, 'E')`).

- **Replace Function with Command** (formerly Replace Method with Method Object; inverse of **Replace Command with Function**)
  - When to use: a function needs more than plain functions offer — undo, staged parameter building, inheritance hooks — or is so complex that decomposing it means untangling shared local variables; turning locals into fields lets Extract Function work freely.
  - How: (1) Create an empty class named after the function; (2) Move Function into it (keep the original as a forwarder), naming the execution method `execute`/`call` per convention; (3) move each argument into constructor-set fields, one at a time; (4) for decomposition: promote local variables to fields, then Extract Function on the pieces.
  - Caveat: this flexibility costs complexity — given the choice between a first-class function and a command, Fowler picks the function 95% of the time. "Command" here means the GoF command *object*, not the "command" of command-query separation (call those modifiers/mutators).

- **Replace Command with Function** (inverse of **Replace Function with Command**)
  - When to use: the command object's power isn't earning its keep — the logic isn't complex, you just want to call a function.
  - How: (1) Extract Function around the construction + execute call; (2) Inline Function each helper method the execute method calls (Extract Variable first for value-returning helpers); (3) Change Function Declaration to move constructor parameters onto the execute method, switching field references to parameters one at a time; (4) inline into the replacement function and Remove Dead Code on the class.
  - Caveat: remove the constructor field assignments as you go even though they'd be ignored — a test should fail if you miss converting a field use.

## Key Concepts

- **Command-query separation** — any function returning a value should have no observable side effects; the sharpest rule for trustworthy APIs [mf-cqs].
- **Observable side effect** — state change a caller can detect; caching inside a query mutates state but stays invisible, so it's allowed.
- **Flag argument** — a literal boolean/enum a caller passes to select the callee's control flow; hides intent and the true API surface.
- **Referential transparency** — same arguments, same result, always; lost when a function reads mutable globals; the criterion guarding both parameter↔query directions.
- **Command object** — an object built around a single `execute` method that encapsulates a request (GoF sense); fields replace local variables, enabling decomposition, undo, and rich lifecycles.
- **Factory function** — a plain function wrapping construction; free naming, substitutable results, no `new` operator required.
- **Responsibility allocation** — the recurring API question: does the caller supply a value (parameter) or does the callee resolve it (query)? Coupling vs. caller convenience.
- **Creation script** — constructor followed by setter calls to assemble an object; a sign those setters should die after construction (Remove Setting Method).

## Anti-patterns

- **Flag arguments set from literals** — `deliveryDate(anOrder, true)` forces every reader to open the callee; explicit functions also help static analysis tools.
- **Queries with observable side effects** — a value-returning function that also fires alarms or sends bills can't be called freely, moved, or tested easily.
- **Setters on fields that shouldn't change** — advertise mutability that isn't intended; remove them and set the field in the constructor.
- **Unpacking a record to pass its pieces** — brittle parameter lists and duplicated derivation logic across callers (Feature Envy in disguise).
- **Passing a parameter the callee can derive from another parameter** — pure duplication taxing every caller.
- **Type codes as string literals into a generic factory** — replace with intention-named factories.
- **Command objects for simple logic** — a class-shaped detour when a function would do; commands only when you need what functions can't give.

## Code Examples

Separate Query from Modifier — before:

```
function getTotalOutstandingAndSendBill() { const result = customer.invoices.reduce((total, each) => each.amount + total, 0); sendBill(); return result; }
```

After:

```
function totalOutstanding() { return customer.invoices.reduce((total, each) => each.amount + total, 0); } function sendBill() { emailGateway.send(formatBill(customer)); }
```

What it demonstrates: splitting one value-returning-plus-side-effecting function into a free-to-call-anytime query and an explicit modifier — command-query separation in one move.

## Reference Tables

| Refactoring | Use when | Core mechanic |
|---|---|---|
| Separate Query from Modifier | Function returns a value and has observable side effects | Copy as side-effect-free query; call sites call query then modifier; strip modifier's return |
| Parameterize Function | Sibling functions differ only in literals | Add literals as parameters via Change Function Declaration; fold siblings into one |
| Remove Flag Argument | Callers pass literal flags to pick behavior | Explicit function per flag value (Decompose Conditional or wrappers); retire flagged call |
| Preserve Whole Object | Values derived from a record just to be passed on | New function takes the record; delegate to old; migrate callers; inline old |
| Replace Parameter with Query | Callee can easily determine the value itself | Replace body references with the query; drop parameter |
| Replace Query with Parameter | Body references something you want it decoupled from (e.g. a global) | Extract Variable + Extract Function; inline old; caller supplies the value |
| Remove Setting Method | Field must not change after construction | Move assignment into constructor; kill setter calls; inline setter |
| Replace Constructor with Factory Function | Constructor's fixed name/`new`/return type constrains callers | Factory wraps constructor; migrate call sites; hide constructor |
| Replace Function with Command | Function needs decomposition help or a rich lifecycle (undo, hooks) | Class + `execute`; args and locals become fields; Extract Function freely |
| Replace Command with Function | Command's power unused; logic is simple | Inline helpers; move constructor params to execute; inline into plain function; delete class |

## Worked Example

**Replace Function with Command — insurance scoring.** Start with a function (stand-in for a much longer one) tangled in local state:

```javascript
function score(candidate, medicalExam, scoringGuide) {
  let result = 0;
  let healthLevel = 0;
  let highMedicalRiskFlag = false;
  if (medicalExam.isSmoker) {
    healthLevel += 10;
    highMedicalRiskFlag = true;
  }
  let certificationGrade = "regular";
  if (scoringGuide.stateWithLowCertification(candidate.originState)) {
    certificationGrade = "low";
    result -= 5;
  }
  // lots more code like that
  result -= Math.max(healthLevel - 5, 0);
  return result;
}
```

Step 1 — empty class, Move Function into it; keep `score` as a forwarder: `return new Scorer().execute(candidate, medicalExam, scoringGuide);`

Step 2 — move arguments to the constructor, one at a time, until:

```javascript
function score(candidate, medicalExam, scoringGuide) {
  return new Scorer(candidate, medicalExam, scoringGuide).execute();
}
```

Fowler prefers constructor-fed arguments and a parameterless `execute`: different command classes can then be mixed in an execution queue despite different parameters.

Step 3 — promote every local variable to a field (`this._result`, `this._healthLevel`, `this._highMedicalRiskFlag`, `this._certificationGrade`), one at a time. This unremarkable-looking move is the payoff: all function state now lives on the object, so scope no longer blocks decomposition.

Step 4 — Extract Function without fear:

```javascript
execute() {
  this._result = 0;
  this._healthLevel = 0;
  this._highMedicalRiskFlag = false;
  this.scoreSmoking();
  this._certificationGrade = "regular";
  if (this._scoringGuide.stateWithLowCertification(this._candidate.originState)) {
    this._certificationGrade = "low";
    this._result -= 5;
  }
  // lots more code like that
  this._result -= Math.max(this._healthLevel - 5, 0);
  return this._result;
}
scoreSmoking() {
  if (this._medicalExam.isSmoker) {
    this._healthLevel += 10;
    this._highMedicalRiskFlag = true;
  }
}
```

The command now behaves like a set of nested functions — but unlike nested functions, each sub-method (`scoreSmoking`) can be tested and debugged directly. When later simplification makes the object unnecessary, **Replace Command with Function** walks it back: inline the helpers, move the constructor parameters onto the method, inline into a plain function, and give the dead class "an honorable funeral" via Remove Dead Code.

## Key Takeaways

1. A function that returns a value with no observable side effects is gold: call it anywhere, any number of times, reorder it freely, test it trivially. Split anything that both answers and acts.
2. Flag arguments are defined by *literals at call sites* driving *control flow in the callee* — replace them with explicit, intention-named functions; data-driven booleans are fine.
3. Parameter-list design is responsibility allocation: parameters are the function's points of variability. Default to easing the caller's life (Replace Parameter with Query), but pay the parameter price when it buys decoupling or referential transparency (Replace Query with Parameter).
4. Pass whole objects rather than unpacked values — unless it would couple modules you want kept apart; repeated unpacking is Feature Envy pointing at where the logic belongs.
5. Signal immutability: remove setters for construction-only fields. JavaScript can't enforce immutability, but a class that signals and encourages it is usually enough.
6. Prefer plain functions to command objects 95% of the time; reach for a command only for capabilities functions lack — undo, staged construction, hooks, or field-based decomposition of a monster function — and convert back when the need passes.
7. Every hard API decision here is revisable — the paired inverses (Parameter↔Query, Function↔Command) exist because responsibility allocation follows your evolving understanding, not a one-time verdict.

## Connects To

- **Chapter 3 (Bad Smells)**: Flag arguments and long parameter lists motivate half this catalog; Feature Envy drives Preserve Whole Object; Mutable Data drives Remove Setting Method.
- **Chapter 6 (First Set)**: Change Function Declaration, Extract Function, Inline Function, and Extract Variable are the working tools inside nearly every mechanic here; Introduce Parameter Object commonly precedes Preserve Whole Object.
- **Chapter 7 (Encapsulation)**: Extract Class when several callers use the same subset of an object; hiding constructors behind factories complements encapsulating collections and records.
- **Chapter 9 (Organizing Data)**: Replace Temp with Query often makes a parameter redundant, setting up Replace Parameter with Query.
- **Chapter 10 (Conditionals)**: Decompose Conditional is the primary route for Remove Flag Argument.
- **Chapter 8 (Moving Features)**: Move Function carries a function into its command class; Remove Dead Code buries retired commands and derivation code.
