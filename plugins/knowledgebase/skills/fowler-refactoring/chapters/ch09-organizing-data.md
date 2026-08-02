# Chapter 9: Organizing Data

## Core Idea

Data structures are the key to understanding a program — as Fred Brooks put it, show me your tables and I won't need your flowcharts. This chapter keeps data honest in three ways: give each variable exactly one job (Split Variable), keep names current as understanding improves (Rename Field), and shrink the footprint of mutable data — delete derived variables you can compute (Replace Derived Variable with Query) and pick deliberately between value and reference semantics (Change Reference to Value / Change Value to Reference). Mutable data is one of software's biggest problem sources; when you can't remove it, minimize its scope. Immutable values are easy to reason about, copy, and pass around; references are what you need when a change must be visible to every collaborator.

## Frameworks Introduced

- **Split Variable** (formerly: Remove Assignments to Parameters, Split Temp)
  - When to use: a variable is assigned more than once for different purposes — each responsibility deserves its own variable. Also when code assigns to an input parameter.
  - How: (1) Rename the variable at its declaration and first assignment; declare it `const` if possible. (2) Update all references up to the second assignment. (3) Test. (4) Repeat per assignment until the last one, giving each use its own well-named variable.
  - Key caveat: do NOT split accumulators — variables assigned as `i = i + something` (sums, string concatenation, collection appends) legitimately reassign. Loop variables are also fine.

- **Rename Field**
  - When to use: a record or class field's name no longer reflects your improved understanding of the data; widely-used data structures make good names especially valuable. Applies to getters/setters too — they form the effective field for class users.
  - How: (1) If the record has limited scope, just rename all accesses and stop. (2) Otherwise apply Encapsulate Record first. (3) Rename the private field internally, adapt internal methods, test. (4) Migrate the constructor (Change Function Declaration) — temporarily accept both old and new names, move callers one by one, drop the old name — then Rename Function on the accessors.
  - Key caveat: encapsulation lets you change each of the four touch points (getter, setter, constructor, internal field) independently in small steps. With immutable data you can instead copy to the new name and migrate users gradually — duplicating mutable data is a recipe for disaster.

- **Replace Derived Variable with Query**
  - When to use: a variable holds a value you could easily compute from source data. The calculation states the data's meaning more clearly and can never drift out of sync when someone forgets an update.
  - How: (1) Identify every update point (Split Variable first if the variable has multiple sources). (2) Create a function that calculates the value. (3) Introduce Assertion to verify variable === calculation everywhere it's read; test. (4) Replace reads with calls to the query, then Remove Dead Code on the variable and its updates.
  - Key caveat: reasonable exception — if the source data is immutable and the derived result is forced immutable too, keeping the derived structure is fine (transform-style pipelines). The query wins when sources mutate and you'd otherwise manage the lifetime of derived data.

- **Change Reference to Value** (inverse of: Change Value to Reference)
  - When to use: an inner object could be a Value Object — you want simpler reasoning, safe copying, no aliasing worries. Especially handy in distributed and concurrent systems.
  - How: (1) Check the candidate class is or can become immutable. (2) Apply Remove Setting Method to every setter — outer-object setters now replace the whole inner object with a new instance. (3) Provide value-based equality using the value object's fields.
  - Key caveat: value objects should be immutable. When overriding equality, override hash code generation too so hash-based collections keep working. Do NOT do this if the object must be shared so that updates are visible to all collaborators — that needs a reference.

- **Change Value to Reference** (inverse of: Change Reference to Value)
  - When to use: multiple records hold copies of the same logical entity (five orders, five separate customer objects) and the shared data must be updatable — copies drift into inconsistency when you miss one.
  - How: (1) Create a repository for instances of the related object if one doesn't exist. (2) Ensure the host object's constructor can look up the correct instance (e.g., by ID). (3) Change constructors to obtain the object from the repository; test after each change.
  - Key caveat: the repository is often a global — treat globals like a powerful drug, beneficial in small doses, poison in excess. Pass the repository as a constructor parameter if the coupling worries you.

## Key Concepts

- **Value object**: an immutable object compared by its field values, not identity; freely copyable and safe to pass around ([mf-vo]).
- **Reference object**: one shared instance per logical entity; updates are visible to every holder of the reference.
- **Value-based equality**: `equals` (and hash code) defined over fields; the citizenship test for a value object. JavaScript lacks built-in support, so you write your own `equals`.
- **Derived vs source data**: derived data is computable from sources; storing it duplicates data and risks staleness.
- **Accumulator variable**: legitimately reassigned (`result += ...`) — exempt from Split Variable.
- **Repository object**: a registry keyed by ID that guarantees one instance per entity ([mf-repos]).
- **Immutability's role**: immutable data can be duplicated, renamed by copying, and derived from without synchronization hazards — it's why immutable data is so popular.
- **Encapsulate Record as enabler**: wrapping a widely-used record in a class turns one big rename into four independently changeable points.

## Anti-patterns

- One variable assigned for two purposes (e.g., `acc` meaning two different accelerations) — confuses every reader.
- Assigning to an input parameter, using it as both input and working result.
- A stored accumulator duplicating data that's already in a collection (`this._production += adjustment.amount` alongside `this._adjustments.push(...)`) — data duplication, not just code duplication.
- Multiple mutable copies of the same logical entity drifting out of sync — update five customer objects, forget one, get inconsistent data.
- A mutable inner object exposed by reference when callers treat it as a value (aliasing bugs).
- Stale field names preserved out of laziness after your understanding of the data has improved.

## Code Examples

**Replace Derived Variable with Query** — What it demonstrates: deleting a mutable accumulator that duplicates data already stored, using an assertion to prove the hypothesis first.

Before:

```javascript
// class ProductionPlan...
get production() {return this._production;}
applyAdjustment(anAdjustment) {
  this._adjustments.push(anAdjustment);
  this._production += anAdjustment.amount;
}
```

Intermediate (verify with Introduce Assertion, run tests):

```javascript
get production() {
  assert(this._production === this.calculatedProduction);
  return this._production;
}
get calculatedProduction() {
  return this._adjustments
    .reduce((sum, a) => sum + a.amount, 0);
}
```

After (Inline Function, then Remove Dead Code on `_production`):

```javascript
get production() {
  return this._adjustments
    .reduce((sum, a) => sum + a.amount, 0);
}
applyAdjustment(anAdjustment) {
  this._adjustments.push(anAdjustment);
}
```

With more than one source (a nonzero initial production), apply Split Variable first — `_initialProduction` plus `_productionAccumulator` — then assert and replace only the accumulator.

## Reference Tables

| Refactoring | Use when | Core mechanic |
|---|---|---|
| Split Variable | Variable assigned more than once for distinct purposes | Rename per responsibility, `const` each, migrate references assignment by assignment |
| Rename Field | Field name lags your understanding of the data | Encapsulate Record, rename internals, migrate constructor callers, rename accessors |
| Replace Derived Variable with Query | Stored value is computable from source data | Write the query, assert equality, swap reads, remove dead variable |
| Change Reference to Value | Inner object should be an immutable value | Remove setters, replace whole object on update, add value-based equality |
| Change Value to Reference | Shared entity copies must stay in sync | Repository keyed by ID; constructors look up instead of constructing |

## Worked Example

**Split Variable — the haggis distance calculation.** A haggis is launched with a primary force; after a delay a secondary force kicks in. The function computes distance travelled:

```javascript
function distanceTravelled (scenario, time) {
  let result;
  let acc = scenario.primaryForce / scenario.mass;
  let primaryTime = Math.min(time, scenario.delay);
  result = 0.5 * acc * primaryTime * primaryTime;
  let secondaryTime = time - scenario.delay;
  if (secondaryTime > 0) {
    let primaryVelocity = acc * scenario.delay;
    acc = (scenario.primaryForce + scenario.secondaryForce) / scenario.mass;
    result += primaryVelocity * secondaryTime +
      0.5 * acc * secondaryTime * secondaryTime;
  }
  return result;
}
```

`acc` has two responsibilities: initial acceleration from the primary force, then combined acceleration from both forces. Step 1: rename the first use to `primaryAcceleration`, declared `const` so it can only be assigned once; update references up to the second assignment, which becomes `let acc = ...`. Test. Step 2: replace the second use with `const secondaryAcceleration`; update its references. Test.

```javascript
function distanceTravelled (scenario, time) {
  let result;
  const primaryAcceleration = scenario.primaryForce / scenario.mass;
  let primaryTime = Math.min(time, scenario.delay);
  result = 0.5 * primaryAcceleration * primaryTime * primaryTime;
  let secondaryTime = time - scenario.delay;
  if (secondaryTime > 0) {
    let primaryVelocity = primaryAcceleration * scenario.delay;
    const secondaryAcceleration =
      (scenario.primaryForce + scenario.secondaryForce) / scenario.mass;
    result += primaryVelocity * secondaryTime +
      0.5 * secondaryAcceleration * secondaryTime * secondaryTime;
  }
  return result;
}
```

Each name now states exactly one physical quantity, and `const` enforces single assignment. Variant: when the double-duty variable is an input parameter (`discount(inputValue, quantity)` reassigning `inputValue`), introduce a local (`let result = inputValue`), do the mutations on `result`, and keep `inputValue` as the untouched source of input data — then Rename Variable for clarity.

## Key Takeaways

1. A variable with more than one responsibility must become several variables — one per responsibility; `const` makes the single-assignment guarantee explicit. Accumulators and loop variables are the exception.
2. Data structures, not control flow, are the key to comprehension; rename fields as your understanding improves, using Encapsulate Record to make wide renames a series of small safe steps.
3. Any variable you can easily compute should usually be a query — computed data can't go stale, and the calculation documents meaning. Exception: immutable source plus immutable derived result.
4. Introduce Assertion is the cautious way to prove "I can just calculate this" before deleting the stored value.
5. Prefer value semantics when possible: immutable value objects with field-based equality are easier to reason about, copy freely, and shine in concurrent/distributed systems.
6. Use reference semantics when an update to a shared entity must be visible everywhere; back it with a repository that guarantees one instance per ID.
7. Small steps mean fewer errors per step — never making errors is a fantasy; a migration path (accept both old and new names, move callers one by one, drop the old) is how you rename safely at scale.

## Connects To

- **Chapter 6 (First Set of Refactorings)**: Encapsulate Record and Encapsulate Variable are prerequisites for safe field renames and for giving assertions a home; Rename Variable and Change Function Declaration do the naming legwork here.
- **Chapter 7 (Encapsulation)**: Change Reference to Value often follows Extract Class, when the old parent still holds update methods for the extracted object.
- **Chapter 10 (Simplifying Conditional Logic)**: Introduce Assertion is the verification tool in Replace Derived Variable with Query.
- **Chapter 11 (Refactoring APIs)**: Remove Setting Method is the workhorse that makes a class immutable for Change Reference to Value.
- **Chapter 3 (Bad Smells)**: this chapter is the antidote to Mutable Data and (partly) Global Data — with the repository global as a deliberate, dosed exception.
