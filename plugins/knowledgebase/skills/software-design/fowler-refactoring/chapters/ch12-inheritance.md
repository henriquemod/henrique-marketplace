# Chapter 12: Dealing with Inheritance

## Core Idea

Inheritance is one of OO's most powerful and best-known mechanisms — and one of the easiest to misuse, often in ways you only see when it's too late. A healthy hierarchy needs constant gardening: features migrate up and down between superclass and subclasses, classes get added and removed as variations appear and disappear. And because inheritance is a card you can play only once per class, when it's spent on the wrong axis — or the relationship sours — you convert it to delegation. Fowler's stance is not "composition over inheritance" as a ban: use inheritance first (it's simpler), and move to delegation when it creaks. He'd rephrase the famous principle as "favor a judicious mixture of composition and inheritance over relying on either alone."

## Frameworks Introduced

- **Pull Up Method** (inverse of Push Down Method)
  - When to use: two subclasses have methods that do the same thing — duplication is a breeding ground for bugs.
  - How: (1) make the bodies identical (Parameterize Function / Change Function Declaration if needed); (2) check every reference in the body resolves from the superclass — Pull Up Field first if not; (3) copy the method to the superclass; (4) delete from each subclass, testing as you go.
  - Caveat: if the pulled-up method calls something only subclasses define, signal it with a trap method in the superclass that throws a "subclass responsibility error".

- **Pull Up Field** (inverse of Push Down Field)
  - When to use: independently developed subclasses duplicate a field (names may differ — study usage, not names).
  - How: (1) inspect all users to confirm identical usage; (2) Rename Field to unify names; (3) declare the field in the superclass (protected in static languages); (4) delete from subclasses, test.
  - Caveat: in dynamic languages with no field declarations, pulling up a field is really a consequence of Pull Up Constructor Body.

- **Pull Up Constructor Body**
  - When to use: subclass constructors share common statements (typically field assignments).
  - How: (1) ensure a superclass constructor exists and is called; (2) Slide Statements to move common code right after `super()`; (3) move it into the superclass constructor, passing referenced parameters through `super(...)`; (4) test.
  - Caveat: constructors have special ordering rules; common code that can't run early goes through Extract Function + Pull Up Method (e.g. a `finishConstruction()` called at the end). If it gets messy, Replace Constructor with Factory Function.

- **Push Down Method** (inverse of Pull Up Method)
  - When to use: a superclass method is relevant to only one (or few) subclasses.
  - How: (1) copy it into each subclass that needs it; (2) remove from the superclass; (3) test; (4) remove from subclasses that don't need it.
  - Caveat: only valid when callers know they hold that subclass — otherwise you need Replace Conditional with Polymorphism with placeholder behavior in the superclass.

- **Push Down Field** (inverse of Pull Up Field)
  - When to use: a field is used by only one (or few) subclasses.
  - How: (1) declare it in the subclasses that need it; (2) remove from the superclass; (3) test.

- **Replace Type Code with Subclasses** (inverse of Remove Subclass; incorporates Extract Subclass and the 1st edition's Replace Type Code with State/Strategy)
  - When to use: a type-code field drives conditional behavior (polymorphism would clean it up), or some fields/methods are valid only for certain type values.
  - How: (1) self-encapsulate the type code with a getter; (2) for one type value, create a subclass overriding the getter to return the literal; (3) put selector logic in a factory function (Replace Constructor with Factory Function for direct inheritance); (4) repeat per value, then remove the type-code field and follow up with Push Down Method / Replace Conditional with Polymorphism.
  - Caveat: choose direct inheritance (Engineer extends Employee — simpler) vs indirect (an EmployeeType class with subclasses) — you must go indirect when the type is mutable or the class's single shot at inheritance is already spent.

- **Remove Subclass** (inverse of Replace Type Code with Subclasses; formerly Replace Subclass with Fields)
  - When to use: a subclass does too little to justify its comprehension cost — variations moved away or never materialized.
  - How: (1) Replace Constructor with Factory Function to encapsulate creation; (2) wrap type tests (`instanceof`) with Extract Function + Move Function into the superclass; (3) add a field representing the type; (4) reroute methods to the field, delete the subclass, test.
  - Caveat: before deleting, check clients for subclass-dependent behavior worth moving in first; `instanceof` in client code "never smells good".

- **Extract Superclass** (inverse of Collapse Hierarchy)
  - When to use: two classes do similar things — pull the common parts up into a shared parent.
  - How: (1) create an empty superclass, make both classes extend it; (2) Pull Up Constructor Body, Pull Up Method, Pull Up Field one by one; (3) unify near-identical methods with Change Function Declaration first; (4) consider pointing clients at the superclass interface.
  - Caveat: inheritance needn't be planned up front from a "real-world" taxonomy — it's just as often discovered during evolution. The delegation alternative is Extract Class; superclass is usually simpler, and you can Replace Superclass with Delegate later if needed.

- **Collapse Hierarchy** (inverse of Extract Superclass)
  - When to use: a class and its parent are no longer different enough to keep separate.
  - How: (1) choose which class to remove (keep the better name); (2) use Pull Up/Push Down Field and Method to merge everything into one class; (3) retarget references to the survivor; (4) delete the empty class, test.

- **Replace Subclass with Delegate**
  - When to use: you need a second axis of variation (inheritance is spent), or the category must change at runtime (e.g. `aBooking.bePremium()`), or superclass–subclass coupling hurts across teams/modules.
  - How: (1) encapsulate constructors with factory functions; (2) create an empty delegate class taking subclass-specific data plus a back-reference to the host; (3) add a delegate field on the superclass, initialized where the subclass was created; (4) Move Function each subclass method into the delegate (routing superclass access through `_host`), guarding the superclass method with a delegate-presence check; (5) when the subclass is empty, point the factory at the superclass and delete it.
  - Caveat: this refactoring alone can make code *worse* — dispatch logic, back-references, extra moving parts. Do it for the payoff (mutable category, freed-up inheritance), not for purity. It's the State/Strategy patterns viewed as a refactoring.

- **Replace Superclass with Delegate** (formerly Replace Inheritance with Delegation)
  - When to use: superclass functions don't all make sense on the subclass (Stack extends List), or instances of the sub aren't truly instances of the super (the type–instance homonym, e.g. Car-model vs physical car), or the tight coupling itself is the problem.
  - How: (1) add a field in the subclass referencing a superclass instance; (2) create a forwarding method on the subclass for each superclass feature used, testing per consistent group (get/set pairs move together); (3) remove the inheritance link.
  - Caveat: legitimate inheritance requires both conditions — every supertype method applies to the subtype, and every subtype instance is a valid supertype instance. When they hold, keep inheritance; forwarding methods are tedious boilerplate you pay for delegation.

## Key Concepts

- **Type code**: a field (enum/string/number) that classifies otherwise-similar objects; usually fine as-is, upgraded to subclasses when it drives conditionals or value-specific fields.
- **Direct vs indirect inheritance**: subclassing the class itself (Engineer extends Employee) vs subclassing a type object hung off a property (EmployeeType). Indirect costs more but survives mutable types and preserves the inheritance slot.
- **Delegate**: a separate object the host forwards behavior to; needs a back-reference to reach host data — the price of leaving inheritance.
- **The single-inheritance budget**: inheritance can express exactly one axis of variation per class ("a card you can only play once"); a second axis forces delegation.
- **Subclass responsibility error**: a superclass trap method that throws, documenting that subclasses must implement it (Smalltalk's term).
- **Type–instance homonym**: modeling error where one class serves as both category and instance (car model vs physical car; catalog item vs physical scroll).
- **Programming by difference**: a subclass defined only by how it differs from the base — inheritance's core strength when it fits.
- **Forwarding method**: a one-line method that relays a call to the delegate; trivially simple, tedious to write, hard to get wrong.

## Anti-patterns

- **Subclassing on one axis when you need two**: wanting subclasses for wild-vs-captive *and* species — inheritance can't do both; one axis must become a delegate.
- **Refused bequest**: inheriting an interface most of which doesn't apply (Stack extends List) — the classic sign to Replace Superclass with Delegate.
- **Inheritance across module/team boundaries**: the parent–child relationship is intimate; changes in the parent quietly break children maintained elsewhere.
- **Explicit class checks in dispatch** (`instanceof SomeDelegate`): "a smell as bad as a decomposing parrot" — push default behavior into a delegate hierarchy instead.
- **Anemic subclasses**: subclasses added in anticipation of variations that never came, or reduced to a single constant — Remove Subclass.
- **Type-instance modeling errors**: reusing a category class as the superclass of its instances.

## Code Examples

Replace Subclass with Delegate — the core shape (preserved exactly):

Before:
```javascript
class Order {
  get daysToShip() {
    return this._warehouse.daysToShip;
  }
}
class PriorityOrder extends Order {
  get daysToShip() {
    return this._priorityPlan.daysToShip;
  }
}
```

After:
```javascript
class Order {
  get daysToShip() {
    return (this._priorityDelegate)
      ? this._priorityDelegate.daysToShip
      : this._warehouse.daysToShip;
  }
}
class PriorityOrderDelegate {
  get daysToShip() {
    return this._priorityPlan.daysToShip
  }
}
```

What it demonstrates: subclass override becomes a presence-guarded dispatch to an optional delegate — the category is now a runtime-changeable field instead of a frozen class.

## Reference Tables

| Refactoring | Use when | Core mechanic |
|---|---|---|
| Pull Up Method | Duplicate methods in siblings | Unify bodies, copy to superclass, delete from subclasses |
| Pull Up Field | Duplicate fields in siblings | Rename to match, declare in superclass, delete below |
| Pull Up Constructor Body | Common constructor statements | Slide common code to after `super()`, move into super's constructor |
| Push Down Method | Method matters to one subclass | Copy to needing subclasses, delete from superclass |
| Push Down Field | Field used by one subclass | Declare in needing subclasses, delete from superclass |
| Replace Type Code with Subclasses | Type code drives conditionals or type-specific members | Self-encapsulate code, subclass per value via factory selector |
| Remove Subclass | Subclass no longer earns its keep | Factory + encapsulated type tests, then fold into a superclass field |
| Extract Superclass | Two classes share behavior | Empty parent, then Pull Up constructor/methods/fields |
| Collapse Hierarchy | Parent and child barely differ | Pull up / push down everything, delete the empty one |
| Replace Subclass with Delegate | Need 2nd variation axis or runtime category change | Delegate class + host back-reference, guarded dispatch, delete subclass |
| Replace Superclass with Delegate | Superclass doesn't fully apply to subclass | Field holding a super instance, forwarding methods, cut the extends |

## Worked Example

Replace Subclass with Delegate — bookings.

**Before**: `Booking(show, date)` with subclass `PremiumBooking(show, date, extras)`. Premium overrides `hasTalkback` (peak-day restriction dropped), overrides `basePrice` (calls `super.basePrice` and adds `this._extras.premiumFee`), and adds `hasDinner` which exists only on the subclass. Inheritance handles this *well* — the driver for change is a new requirement: bookings must be able to become premium at runtime (`bePremium()`), and a single inheritance slot may be wanted elsewhere.

**Steps**:
1. Encapsulate construction: `createBooking(show, date)` and `createPremiumBooking(show, date, extras)` factory functions, so creation can change shape invisibly.
2. Create `PremiumBookingDelegate` whose constructor takes `(hostBooking, extras)` — the back-reference lets it reach superclass data.
3. Wire it up: the premium factory calls `result._bePremium(extras)`, which sets `this._premiumDelegate = new PremiumBookingDelegate(this, extras)` on the booking.
4. Simple override first: Move Function takes `hasTalkback` into the delegate (data access rerouted via `this._host._show`); the subclass version delegates, then dies; `Booking.hasTalkback` becomes `(this._premiumDelegate) ? this._premiumDelegate.hasTalkback : <original logic>`.
5. The `super.basePrice` call can't become `this._host.basePrice` (infinite recursion). Two fixes: Extract Function the raw calculation into `_privateBasePrice`, or — Fowler's slight preference — recast the delegate method as an extension: `Booking.basePrice` computes the base then returns `this._premiumDelegate ? this._premiumDelegate.extendBasePrice(result) : result`.
6. Subclass-only method: `hasDinner` moves into the delegate; `Booking.hasDinner` dispatches to the delegate or returns `undefined`.
7. Point `createPremiumBooking` at plain `Booking`, run tests, delete `PremiumBooking`.

**After**: one `Booking` class with an optional `_premiumDelegate`; premium status is data, switchable at runtime. Fowler is candid: the delegating version is *more* complex — dispatch guards, two-way references — and worth it only for the mutability or the freed inheritance slot. The follow-on hierarchy example (Bird species → `SpeciesDelegate` subclasses with an Extract Superclass over the delegates) shows the endgame: species inheritance survives, but scoped to exactly the data and functions that vary by species, freeing Bird's own hierarchy for wild-vs-captive.

## Key Takeaways

1. Hierarchies need continuous rebalancing: pull shared behavior up, push specialized behavior down, and do it in small tested steps.
2. Every pull-up/push-down has an inverse; the right direction is whichever leaves each feature at the level where all its users see it.
3. Type codes are fine until they drive conditional logic or type-specific members — then subclasses (direct or indirect) unlock polymorphism; when subclasses stop earning their comprehension cost, fold them back into a field.
4. Inheritance is a single-use card per class: spend it on the axis of variation that matters most, and convert the losers to delegates.
5. Use inheritance first — it's simpler — and Replace Subclass/Superclass with Delegate when it creaks; knowing the escape hatch exists is what makes reaching for inheritance safe.
6. Legitimate subtyping demands both: every supertype method applies, and every subtype instance is a true supertype instance. Fail either test and you have a delegation relationship wearing an `extends`.
7. Delegation buys flexibility with real costs — dispatch logic, back-references, forwarding boilerplate. Refactor for a concrete payoff, not doctrine.

## Connects To

- **Chapter 10 (Simplifying Conditional Logic)**: Replace Conditional with Polymorphism is the payoff of Replace Type Code with Subclasses and the reason Push Down Method needs placeholder care.
- **Chapter 11 (Refactoring APIs)**: Replace Constructor with Factory Function is the enabling move for nearly every hierarchy change here; Change Function Declaration and Parameterize Function unify signatures before pulling up.
- **Chapter 7 (Encapsulation)**: Extract Class is the delegation-flavored sibling of Extract Superclass; Replace Primitive with Object creates the type class for indirect inheritance; Change Value to Reference completes Replace Superclass with Delegate when delegates should be shared.
- **Chapter 8 (Moving Features)**: Move Function is the workhorse that carries methods into delegate classes; Slide Statements preps constructor bodies.
- **Chapter 3 (Bad Smells)**: Refused Bequest and Repeated Switches are the smells this chapter's catalog exists to cure.
- **GoF patterns**: Replace Subclass with Delegate ≈ introducing State/Strategy; the "favor composition" principle read correctly, not as an inheritance ban.
