# Chapter 10: Simplifying Conditional Logic

## Core Idea

Conditional logic is where programs earn their keep — and where most of their complexity hides. The problem is rarely the branching itself; it's that raw conditionals say *what* happens while burying *why*. Every refactoring in this chapter attacks that gap: name the condition, merge checks that are really one check, give abnormal paths a visibly different shape than normal ones, replace repeated type-switches with polymorphism, centralize scattered special-case handling in one object, and use assertions to state the assumptions the code silently depends on. Fowler is explicit that most conditional logic should stay as plain if/else and switch — these tools are for the conditionals that have grown hard to read.

## Frameworks Introduced

- **Decompose Conditional**
  - When to use: a complex condition and its branches say what happens but obscure why — the branching intent is lost in mechanics.
  - How: (1) Apply Extract Function to the condition itself; (2) extract each branch (then, else) into its own intention-named function; (3) optionally collapse to a ternary: `charge = summer() ? summerCharge() : regularCharge();`.
  - Caveat: this is really a special case of Extract Function, called out separately because conditionals are where it pays off most.

- **Consolidate Conditional Expression**
  - When to use: a series of different checks all produce the same result — they are logically one check and should read as one.
  - How: (1) Ensure no condition has side effects (Separate Query from Modifier first if needed); (2) combine two conditions with a logical operator — sequential ifs combine with `or`, nested ifs combine with `and`; (3) test, repeat until one condition remains; (4) consider Extract Function on the result (e.g., `isNotEligableForDisability()`).
  - Caveat: don't consolidate if the checks are genuinely independent — then they should *look* separate.

- **Replace Nested Conditional with Guard Clauses**
  - When to use: one branch is the normal path and the others are unusual conditions — check the unusual case and return early instead of nesting.
  - How: (1) Take the outermost condition and turn it into a guard clause (check-and-return), inverting the condition if the nesting wraps the main logic; (2) test; (3) repeat inward; (4) if all guards return the same result, apply Consolidate Conditional Expression; (5) remove the now-useless mutable `result` variable.
  - Caveat: the point is *emphasis*, not structure for its own sake. if/else gives branches equal weight; a guard says "this isn't the essence of the function — handle it and leave." The single-exit-point rule is not useful; clarity is the ruling principle.

- **Replace Conditional with Polymorphism**
  - When to use: several functions switch on the same type code, or a base case has variants that keep intruding on the common logic.
  - How: (1) Create classes for the polymorphic behavior plus a factory function that returns the right instance; (2) make callers use the factory; (3) put the conditional function on the superclass (Extract Function first if it isn't self-contained); (4) for each branch, create an overriding method on the matching subclass, copy the branch body in, test; (5) leave the default case on the superclass, or make it abstract/throwing.
  - Caveat: most conditional logic should stay as if/else and switch. Fowler explicitly rejects the view that all conditionals should become polymorphism — reach for it only when the conditional is complex and type-shaped.

- **Introduce Special Case** (formerly Introduce Null Object)
  - When to use: many callers check the same value (often null or a sentinel like `"unknown"`) and most react identically — that shared reaction belongs in one place.
  - How: (1) Add an `isUnknown`-style check property to the real class returning false; (2) create a special-case object returning true; (3) Extract Function on the comparison so all callers go through it — this is the trick that lets you change call sites one at a time; (4) make the container return the special-case object; (5) migrate the shared reactions (name, billing plan, payment history) onto the special-case object and delete the conditionals at call sites; (6) inline the check function where callers still genuinely need the test.
  - Caveat: special-case objects are value objects — keep them immutable even when the object they replace isn't. Callers that need a *different* reaction keep an explicit check. If the special case must return related objects, those are usually special cases too (e.g., a null payment history). A literal object works when data is read-only; a transform step works for plain records.

- **Introduce Assertion**
  - When to use: a section of code only works if some condition holds (square root needs a positive input) and that assumption is implicit or buried in a comment.
  - How: (1) When you spot an assumed-true condition, write an assertion stating it; (2) prefer placing it where the bad value would *enter* (the setter) rather than where it's used — a failure there points at the real problem; (3) since assertions must not affect execution, adding one always preserves behavior.
  - Caveat: an assertion failure signals a **programmer error**, never an expected runtime condition — no other part of the system may ever check for one, and the program must run correctly with every assertion removed. Data from external sources gets first-class validation code, not assertions. Assert only what *must* be true, not everything you believe is true.

## Key Concepts

- **Guard clause** — an early check-and-return for an unusual condition; its shape tells the reader "not the main path."
- **Emphasis over structure** — if/else asserts branches are equally important; guards assert they aren't. Choose the form that matches the truth.
- **Single-exit-point dogma** — a rule Fowler discards: one exit only when it's the clearer option.
- **Base case with variants** — the second, less textbook-y use of inheritance: superclass holds the common logic, each subclass expresses only its *difference* from the base.
- **Special Case / Null Object** — an object embodying the shared reaction to a sentinel value; Null Object is a special case of Special Case.
- **Assertion-as-communication** — assertions tell the reader what state the program is assumed to be in, not just catch bugs; Fowler keeps them after the bug is fixed.
- **Factory function** — the one place that maps a type code to the right subclass, so no caller switches on type.
- **Mutable-variable bonus** — removing a mutable `result` variable while restructuring conditionals is always a small extra win ("an extra strawberry").

## Anti-patterns

- **Single-exit-point dogma** — forcing one return produces the nested `result`-variable pyramids this chapter exists to dismantle.
- **Assertions as error handling** — using asserts to validate external input or expected failures; those need real program code.
- **Polymorphism everywhere** — converting every if/else into a class hierarchy; most conditionals are fine as-is.
- **Consolidating independent checks** — merging conditions that are conceptually separate lies to the reader.
- **Over-asserting** — asserting everything you think is true duplicates logic and rots; assert only what must be true, and deduplicate conditions via Extract Function.
- **Leaving negations tangled** — `if (!(a > 0 && b > 0))` after inverting a guard; simplify to `if (a <= 0 || b <= 0)` immediately.

## Code Examples

Replace Nested Conditional with Guard Clauses — before:

```js
function payAmount(employee) {
  let result;
  if (employee.isSeparated) {
    result = {amount: 0, reasonCode: "SEP"};
  } else {
    if (employee.isRetired) {
      result = {amount: 0, reasonCode: "RET"};
    } else {
      // main payment calculation
      result = someFinalComputation();
    }
  }
  return result;
}
```

After:

```js
function payAmount(employee) {
  if (employee.isSeparated) return {amount: 0, reasonCode: "SEP"};
  if (employee.isRetired)   return {amount: 0, reasonCode: "RET"};
  // main payment calculation
  return someFinalComputation();
}
```

What it demonstrates: abnormal cases exit up front, the nesting and the mutable `result` disappear, and the function's real purpose sits at top level unindented.

## Reference Tables

| Refactoring | Use when | Core mechanic |
|---|---|---|
| Decompose Conditional | Condition + branches obscure intent | Extract Function on condition and each branch |
| Consolidate Conditional Expression | Different checks, same result | Combine with `or` (sequence) / `and` (nesting), then extract |
| Replace Nested Conditional with Guard Clauses | One normal path, several abnormal exits | Convert outer conditions to check-and-return, invert as needed |
| Replace Conditional with Polymorphism | Repeated switch on type, or base-with-variants | Classes + factory; move each branch to a subclass override |
| Introduce Special Case | Many callers null/sentinel-check identically | Special-case object carrying the common responses |
| Introduce Assertion | Code silently assumes a condition | State the assumption as an assert (programmer errors only) |

## Worked Example

**Replace Conditional with Polymorphism, base-case-with-variants style: the voyage rating.** A rating agency scores ship voyages "A" or "B" from `voyageRisk`, `captainHistoryRisk`, and `voyageProfitFactor`. Two of those functions contain the same tangled condition — `voyage.zone === "china" && history.some(v => "china" === v.zone)` — special logic for a China voyage with an experienced captain, woven through the base scoring.

**Before (essence):**

```js
function captainHistoryRisk(voyage, history) {
  let result = 1;
  if (history.length < 5) result += 4;
  result += history.filter(v => v.profit < 0).length;
  if (voyage.zone === "china" && hasChina(history)) result -= 2;
  return Math.max(result, 0);
}
// voyageProfitFactor has a whole if/else block keyed on the same test
```

**Steps:**
1. **Combine Functions into Class** — wrap the functions into a `Rating` class (`rating` becomes `new Rating(voyage, history).value`), since polymorphism needs a class structure.
2. Create an empty variant subclass: `class ExperiencedChinaRating extends Rating {}`.
3. Add a factory: `createRating(voyage, history)` returns `ExperiencedChinaRating` when the China-with-history test holds, else `Rating`; point all callers at it.
4. Move the simple variant: `ExperiencedChinaRating` overrides `captainHistoryRisk` as `super.captainHistoryRisk - 2` (floored at 0); delete the China clause from the superclass.
5. The `voyageProfitFactor` variant can't just call super — it has an alternative path. So first **Extract Function** on the whole conditional block into `voyageAndHistoryLengthFactor`, then override that in the subclass and strip each class's method down to its own path.
6. The "And" in the name smells — split it: extract `historyLengthFactor` in both classes, use **Move Statements to Callers** to hoist it into `voyageProfitFactor`, and **Rename Function** the remainder to `voyageLengthFactor` (a ternary in the base class).
7. Final cleanup: the flat `+3` bonus isn't really a length factor, so the subclass overrides `voyageProfitFactor` as `super.voyageProfitFactor + 3`.

**After:** the base `Rating` reads with zero China complications, and `ExperiencedChinaRating` is a short list of pure deltas — `captainHistoryRisk` minus 2, its own length/history thresholds, profit factor plus 3. You only think about the variant when you're in the variant's file. Fowler's point: this base-and-variation use of inheritance is probably more common in practice than the textbook generalization hierarchy (the birds example), and it shines when more special cases are coming.

## Key Takeaways

1. Conditionals should state *why* they branch, not just what each branch does — extraction and naming do most of the work.
2. Shape encodes meaning: guard clauses for abnormal early exits, if/else for branches of equal weight. Match the form to the reality.
3. Single exit points are not a virtue; clarity is. Early returns plus removing mutable result variables usually win.
4. When the same type-switch appears in multiple functions, polymorphism removes the duplication — but plain if/else remains the right default for most logic.
5. When many callers react identically to the same sentinel value, one Special Case object replaces all those checks; keep it immutable, and let dissenting callers keep an explicit test.
6. Assertions document assumptions about programmer-controlled state; they are never error handling for external input, and the program must work identically with them stripped.
7. Refactor conditionals in small tested steps: one guard, one branch, one call site at a time — the Extract Function-on-the-comparison trick makes even "change everything at once" migrations incremental.

## Connects To

- **Chapter 6 (Extract Function, Inline Function, Inline Variable)** — Decompose Conditional is Extract Function applied to branches; Special Case's migration hinges on extracting the comparison.
- **Chapter 7 (Combine Functions into Class / into Transform)** — the on-ramp to both polymorphism examples and the Special Case variants.
- **Chapter 11 (Separate Query from Modifier)** — prerequisite for consolidating conditions safely.
- **Chapter 8 (Move Statements to Callers)** — used mid-flight in the voyage example.
- **Chapter 12 (Replace Type Code with Subclasses, Remove Dead Code)** — the subclass machinery behind polymorphism; dead-code removal finishes the Special Case migration.
- **Code smells: Repeated Switches, Duplicated Code** — the chief triggers for polymorphism and Special Case respectively.
