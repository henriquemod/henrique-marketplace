# Chapter 7: Encapsulation

## Core Idea

The most important criterion for decomposing modules is identifying the secrets each module should hide from the rest of the system (Parnas). Data structures are the most common secrets. This is the module-boundary chapter: every refactoring here draws a line around something mutable — a record, a collection, a primitive, a temp, a cluster of responsibilities, a delegate object, an algorithm — and forces all access through a narrow, named interface. Encapsulation means modules need to know less about the rest of the system, so when things change, fewer modules have to know about the change. The chapter also insists encapsulation is a dial, not a virtue: Hide Delegate and Remove Middle Man are inverses precisely because the right amount of hiding shifts as the system evolves — "refactoring means never having to say you're sorry — I just fix it."

## Frameworks Introduced

- **Encapsulate Record** (formerly: Replace Record with Data Class)
  - When to use: a raw record/hashmap is used across a wide scope for mutable data; records force callers to know what is stored vs. computed.
  - How: (1) Encapsulate Variable on the variable holding the record, using a deliberately ugly, searchable getter name; (2) replace the variable's content with a simple class wrapping the record, expose an accessor for the raw data; (3) provide getters/setters on the class and migrate every reader/writer to them, testing after each; (4) delete the raw-data accessor and the ugly-named function.
  - Key caveat: for nested structures, focus on the updates first — making writes visible and grouped in one place is the most important part. For readers, return a deep copy or a read-only proxy of the raw data; a temporary deep-copying `rawData` getter will make tests fail on any write you missed.

- **Encapsulate Collection**
  - When to use: a class exposes a collection through a getter — the reference is encapsulated but the contents are not; clients can mutate the list behind the class's back.
  - How: (1) Encapsulate Variable if the collection reference isn't already; (2) add `add`/`remove` methods on the owning class and remove (or copy-on-write) the collection setter; (3) migrate all client mutations to the new methods; (4) change the getter to return a protected view — a copy (`slice()`) or read-only proxy.
  - Key caveat: don't ban collection access entirely (`numberOfOrders` instead of `orders.size` blocks collection-pipeline composition). Copies can surprise clients who expect to mutate the original; whichever protection you choose (copy vs. proxy), be consistent across the codebase. Be moderately paranoid: unnecessary copying beats debugging unexpected mutation (JS `sort` mutates in place).

- **Replace Primitive with Object** (formerly: Replace Data Value with Object; Replace Type Code with Class)
  - When to use: a simple string/number (phone number, priority) starts accumulating behavior — formatting, validation, comparison — that gets duplicated across the codebase.
  - How: (1) Encapsulate Variable on the field; (2) create a simple value class taking the value in its constructor with a conversion method (prefer `toString()` over a `value` getter — it reads as conversion, not property access); (3) change the setter to wrap in the new class, the getter to delegate to it; (4) Rename Function on accessors to reflect what they now return (`priorityString`), and consider Change Reference to Value.
  - Key caveat: start as a barely-more-than-wrapper value class; it seems like nothing, but experienced developers rate this among the most valuable refactorings — the class becomes the home for behavior that would otherwise be duplicated.

- **Replace Temp with Query**
  - When to use: a temp captures a computed value read later in a function; turning it into a function eases Extract Function (no variable passing), removes duplication of the calculation across methods, and draws cleaner boundaries.
  - How: (1) check the variable is computed once and yields the same result on later reads (make it `const` and run tests to prove no reassignment); (2) extract the right-hand side into a side-effect-free getter; (3) test; (4) Inline Variable to remove the temp.
  - Key caveat: works best inside a class (shared context for extracted methods); excludes snapshot variables like `oldAddress` whose whole point is capturing a value before it changes.

- **Extract Class** (inverse: Inline Class)
  - When to use: a class has grown too many responsibilities; a subset of data and methods clump together, change together, or would subtype differently. Test: "if I removed this data, which methods would stop making sense?"
  - How: (1) decide the responsibility split and create an empty child class, linked from the parent's constructor; (2) Move Field then Move Function (lowest-level methods first), testing each move; (3) clean both interfaces — rename to fit the new context; (4) decide whether to expose the new class, applying Change Reference to Value if it should be a value object.

- **Inline Class** (inverse: Extract Class)
  - When to use: a class is no longer pulling its weight — often after refactorings drained its responsibilities. Also: to redistribute features between two classes, inline them together first, then extract along the new seam.
  - How: (1) create delegating functions in the target class for every public method of the source; (2) redirect all callers to the target, testing each; (3) move all functions and data across until the source is empty; (4) delete the source class ("hold a short, simple funeral").

- **Hide Delegate** (inverse: Remove Middle Man)
  - When to use: clients call through a server object to a delegate field (`aPerson.department.manager`), coupling them to the delegate's interface — changes to the delegate ripple to every client.
  - How: (1) for each delegate method clients use, create a simple delegating method on the server; (2) adjust clients to call the server, testing each change; (3) when no client needs the delegate directly, remove the server's accessor to it.

- **Remove Middle Man** (inverse: Hide Delegate)
  - When to use: the server has become a mere forwarding shell — every new delegate feature demands another delegating method. Common after over-zealous Law of Demeter compliance (which Fowler would rename "the Occasionally Useful Suggestion of Demeter").
  - How: (1) create a getter for the delegate; (2) replace each delegating-method call with a chained call through the accessor, testing each; (3) delete the delegating methods once unused. (With automated refactorings: Encapsulate Variable on the delegate field, then Inline Function on each forwarding method.)
  - Key caveat: mixing is fine — keep the most-used delegations for client convenience and remove the rest; reasonable people differ, and the right level of hiding changes over time.

- **Substitute Algorithm**
  - When to use: you've found a clearer way to do the whole thing — you understand the problem better now, or a library duplicates your hand-rolled code, or the incoming change is easier on a simpler algorithm.
  - How: (1) arrange the code to be replaced into a single complete function; (2) capture its behavior with tests against that function alone; (3) write the alternative algorithm; (4) run both against the tests — identical output means done; otherwise keep the old one around for comparison debugging.
  - Key caveat: replacing a large, complex algorithm wholesale is very hard — decompose the method as far as possible first, so the swap is manageable.

## Key Concepts

- **Stored vs. computed is a secret**: a range can be `{start, end}`, `{start, length}`, or `{end, length}`; clients want all three regardless. Objects hide which is stored — records can't. Hence: prefer objects to records for mutable data (immutable values can just carry all fields).
- **Reference encapsulated ≠ contents encapsulated**: getters/setters on a collection field protect the reference; the collection itself still leaks. True encapsulation controls mutation of the contents.
- **Updates first**: when encapsulating a big data structure, hunt down the writes before the reads — grouping modifications in one visible place is the core payoff.
- **Copy vs. read-only proxy**: a copy isolates clients from later changes to the original; a proxy reflects them and errors on writes. Either works; codebase-wide consistency is what matters. Measure before worrying about copy cost.
- **Value semantics for small objects**: newly extracted classes (Priority, TelephoneNumber) usually want to be Value Objects — immutable, with equality — via Change Reference to Value.
- **Delegate-hiding trade-off**: hiding a delegate reduces client coupling but grows the server's interface with forwarding methods; too much hiding bloats interfaces. The Hide Delegate / Remove Middle Man pair lets you tune this continuously.
- **Ugly searchable names as scaffolding**: during multi-step migrations, give temporary accessors deliberately ugly, greppable names (`getRawDataOfOrganization`) so they're easy to find and you're motivated to kill them.
- **Inline-then-extract**: the general reorganization move — sometimes it's easier to merge two contexts (Inline Class/Function) and re-split along a better seam (Extract Class) than to move elements one by one.

## Anti-patterns

- **Leaky collection getters**: `get courses() {return this._courses;}` looks encapsulated but lets any client `push` into the list without the owner knowing. The classic "naive developer would say this class is properly encapsulated."
- **Primitive obsession by inertia**: phone numbers, priorities, money as strings/numbers, with formatting/validation logic duplicated at each use site.
- **Wide-scope implicit records**: hashmaps whose field structure is only discoverable by reading creation and usage sites; tolerable in a small scope, poisonous when passed broadly (especially nested JSON blobs with deep reads/writes like `data[id].usages[year][month]`).
- **Middle-man bloat**: a class that is nothing but forwarding methods — over-applied Hide Delegate / Demeter zealotry.
- **Relying on team discipline**: providing add/remove methods but still returning the raw collection "because nobody mutates it directly" — habits fail, and the resulting bugs are hard to trace.
- **Swapping a complex algorithm without decomposing it first**: makes the substitution uncontrollable.
- **Snapshot temps into queries**: converting variables like `oldAddress` (whose value must differ from a later read) breaks behavior — Replace Temp with Query requires the computation to be stable.

## Code Examples

Encapsulate Collection — the reference is protected, the contents are not:

```js
// Before
class Person {
  get courses() {return this._courses;}
  set courses(aList) {this._courses = aList;}
}
// client can bypass the class entirely:
aPerson.courses.push(new Course(name, false));

// After
class Person {
  get courses() {return this._courses.slice();}
  set courses(aList) {this._courses = aList.slice();}
  addCourse(aCourse) {
    this._courses.push(aCourse);
  }
  removeCourse(aCourse, fnIfAbsent = () => {throw new RangeError();}) {
    const index = this._courses.indexOf(aCourse);
    if (index === -1) fnIfAbsent();
    else this._courses.splice(index, 1);
  }
}
// client
aPerson.addCourse(new Course(name, false));
```

What it demonstrates: field accessors alone don't encapsulate a collection — route mutations through add/remove and return a copy so the owning class sees every change.

## Reference Tables

| Refactoring | Use when | Core mechanic |
|---|---|---|
| Encapsulate Record | Raw record/hashmap used widely for mutable data | Encapsulate Variable → wrap in class → migrate readers/writers to accessors → remove raw access |
| Encapsulate Collection | Collection getter leaks mutable contents | Add add/remove methods → migrate mutators → getter returns copy or read-only proxy |
| Replace Primitive with Object | Simple value grows behavior (format, validate, compare) | Encapsulate field → value class with toString → accessors wrap/unwrap → grow behavior on class |
| Replace Temp with Query | Once-assigned temp blocks extraction or duplicates logic | Prove const → extract side-effect-free getter → Inline Variable |
| Extract Class | Subset of data+methods clumps or changes together | New linked class → Move Field / Move Function one at a time → rename, decide exposure |
| Inline Class | Class no longer pulls its weight; or merge-then-resplit | Delegate all publics from target → redirect callers → move everything → delete source |
| Hide Delegate | Clients chained to a delegate's interface via the server | Forwarding method per delegate feature → redirect clients → hide delegate accessor |
| Remove Middle Man | Server is all forwarding methods | Expose delegate getter → clients chain through it → delete forwarders |
| Substitute Algorithm | A clearer whole-algorithm approach exists | Isolate as one function → pin with tests → swap implementation → compare outputs |

## Worked Example

Replace Primitive with Object — the `priority` field of an order, from string to value class.

**Before.** `Order` reads priority as a plain string, and clients do string comparisons:

```js
class Order {
  constructor(data) {
    this.priority = data.priority;
    // ...
  }
}
// client
highPriorityCount = orders.filter(o => "high" === o.priority
                                    || "rush" === o.priority).length;
```

**Steps.**
1. *Encapsulate Variable* — self-encapsulate the field so existing usage is preserved while you change the representation underneath: `get priority() {return this._priority;}` / `set priority(aString) {this._priority = aString;}` (the constructor now goes through the setter).
2. *Create the value class* — a humble wrapper: `class Priority { constructor(value) {this._value = value;} toString() {return this._value;} }`. `toString` rather than a getter: asking for the string representation should feel like a conversion.
3. *Wrap in accessors* — `set priority(aString) {this._priority = new Priority(aString);}` and `get priority() {return this._priority.toString();}`. Behavior unchanged; representation swapped.
4. *Rename Function* — the getter returns a string describing the priority, not the priority, so rename it `priorityString` and update clients. The setter keeps its name; the argument name says what it takes.
5. *Expose the object* — add `get priority() {return this._priority;}` alongside `priorityString`, letting clients hold real Priority objects. Make the constructor idempotent: `if (value instanceof Priority) return value;` so setters accept either form.
6. *Grow behavior on the new home* — validation and ordering move into Priority, and it becomes an immutable value object with equality:

```js
class Priority {
  constructor(value) {
    if (value instanceof Priority) return value;
    if (Priority.legalValues().includes(value)) this._value = value;
    else throw new Error(`<${value}> is invalid for Priority`);
  }
  toString() {return this._value;}
  get _index() {return Priority.legalValues().findIndex(s => s === this._value);}
  static legalValues() {return ['low', 'normal', 'high', 'rush'];}
  equals(other) {return this._index === other._index;}
  higherThan(other) {return this._index > other._index;}
  lowerThan(other) {return this._index < other._index;}
}
```

**After.** Client code becomes intention-revealing, and the duplicated string logic has one home:

```js
highPriorityCount = orders.filter(o =>
  o.priority.higherThan(new Priority("normal"))).length;
```

## Key Takeaways

1. Module decomposition is about secrets: hide data structures, and hide whether a value is stored or computed — prefer objects to records for mutable data.
2. Accessors on a field don't encapsulate its contents; collections need add/remove methods plus a copy or read-only view from the getter, applied consistently codebase-wide.
3. When encapsulating a large or nested structure, tackle the writes first — making all modification paths visible in one class is the main win; a deep-copying raw getter plus your test suite catches missed writes.
4. Wrap growing primitives in value classes early; the wrapper looks trivial but becomes the magnet for behavior that would otherwise be duplicated — one of the highest-leverage refactorings in the book.
5. Turning temps into queries decouples the pieces of a long function so Extract Function needs no parameter plumbing — but only for stable, compute-once values, ideally inside a class.
6. Extract Class and Inline Class are one dial; so are Hide Delegate and Remove Middle Man. There is no permanently correct amount of encapsulation — refactor toward what today's code needs, and never apologize.
7. Never swap a complex algorithm in place: isolate it as one function, pin behavior with tests, then Substitute Algorithm and compare outputs.

## Connects To

- **Chapter 3 (code smells)**: this chapter's targets map to Primitive Obsession, Data Clumps, Large Class, Message Chains (→ Hide Delegate), and Middle Man (→ Remove Middle Man).
- **Chapter 6**: builds directly on Encapsulate Variable, Extract Function, Inline Function, Inline Variable, and Combine Functions into Class — the mechanics here compose those primitives; Substitute Algorithm pairs with Extract Function.
- **Chapter 8 (Move Features)**: Extract/Inline Class are executed via Move Field and Move Function.
- **Chapter 9 (Organizing Data)**: Change Reference to Value / Change Value to Reference decide the semantics of newly extracted classes; Remove Setting Method locks down collection setters.
- **Chapter 2**: the performance discussion backs the "copy the collection, measure before optimizing" stance.
