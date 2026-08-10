# Chapter 25: Dependency-Breaking Techniques

## Core Idea
A catalog of 24 refactorings designed to be performed safely **without tests**, for the sole purpose of getting tests in place. They are behavior-preserving but often make the design temporarily *worse* (looser access protection, exposed internals); that's acceptable because once tests exist, you can clean up with confidence. Lean on *Preserve Signatures* (cut/copy/paste whole signatures) and *Lean on the Compiler* (let type errors find every affected site) throughout.

## The Catalog

### Adapt Parameter
- **When**: You can't use *Extract Interface* on a parameter's class (e.g., it's a wide API interface like `HttpServletRequest`) or the parameter is hard to fake.
- **Steps**: (1) Create a new, narrow interface expressing just what the method needs; (2) write a production implementer that wraps the original type; (3) write a fake implementer; (4) test with the fake; (5) change the method to accept the new interface.
- **Caveat**: One of the few techniques that does NOT *Preserve Signatures* — if the simplified interface diverges from the original's semantics, you can introduce subtle bugs. Move toward interfaces that communicate responsibilities, not implementation details.

**Before/after** (the wide-API parameter):
```java
// before: needs a 23-method fake to test
public void populate(HttpServletRequest request) {
    String[] values = request.getParameterValues(pageStateName);
    ...
}
// after: narrow, responsibility-named interface
public void populate(ParameterSource source) {
    String value = source.getParameterForName(pageStateName);
    ...
}
class FakeParameterSource implements ParameterSource {
    public String value;
    public String getParameterForName(String name) { return value; }
}
```

### Break Out Method Object
- **When**: A long method uses instance data/methods and its class is hard to instantiate in a harness.
- **Steps**: (1) Create a new class; (2) give its constructor the original object reference plus the method's arguments (*Preserve Signatures*); (3) mirror them as instance variables; (4) create an empty execution method (`run()`/`draw()`); (5) copy the method body in and *Lean on the Compiler*; (6) make needed members of the original class public or add getters; (7) make the old method delegate; (8) optionally *Extract Interface* (e.g., `PointRenderer` for `GDIBrush`) to sever the back-reference entirely.
- **Caveat**: Exposes formerly private details of the original class; treat that as scaffolding to be redesigned once tests exist.

### Definition Completion
- **When**: C/C++ — declaration and definition are separate; you need alternate method bodies under test in the worst dependency situations.
- **Steps**: (1) Include the class header in the test source file; (2) exclude the production source file from the test build; (3) build and supply (often null) definitions in the test file until it links.
- **Caveat**: Two definition sets for one class is a maintenance burden and needs a separate test executable; use only to break initial dependencies, then remove quickly.

### Encapsulate Global References
- **When**: Code depends on global variables or free functions, and the calls span multiple methods/classes.
- **Steps**: (1) Create a class for globals that are used/modified together; (2) copy the globals in (keep names identical); (3) comment out originals; (4) declare one global instance; (5) *Lean on the Compiler* and prefix every broken reference with the instance name; (6) later pass the object in via *Parameterize Constructor*/*Method* or add *Introduce Static Setter*. For free functions: make an interface class whose production subclass merely delegates to each global function.
- **Caveat**: First step only — data moves, logic stays put. Don't move behavior until tests exist.

### Expose Static Method
- **When**: A method doesn't use instance data or methods, but its class can't be instantiated in a harness.
- **Steps**: (1) Write a test calling the (future) static; (2) extract the method body to a public static (new name, e.g., `validate(Packet)` → `validatePacket`), *Preserve Signatures*; (3) compile; make any touched members static too.
- **Caveat**: Feels like breaking encapsulation, but statics aren't really part of the instance; treat the static area as a "staging area" for code that belongs on another class (here, `validate` really wants to live on `Packet`).

### Extract and Override Call
- **When**: A single problematic call (often to a static/global, like `StyleMaster.formStyles(...)`) blocks testing.
- **Steps**: (1) Copy the called method's signature (*Preserve Signatures*); (2) create a protected method on the current class with that signature that wraps the call; (3) replace the call site; (4) override the new method in a *testing subclass*.
- **Caveat**: Ideal for one-off calls; with many calls to the same global, prefer *Replace Global Reference with Getter*.

### Extract and Override Factory Method
- **When**: Hard-coded object creation in a constructor blocks testing.
- **Steps**: (1) Extract all creation work into a protected factory method (`makeTransactionManager()`); (2) subclass and override it to return a fake.
- **Caveat**: Not possible in C++ (virtual calls in constructors don't dispatch to derived classes) — use *Supersede Instance Variable* or *Extract and Override Getter* there.

```java
// before
public WorkflowEngine() {
    Reader reader = new ModelReader(AppConfig.getDryConfiguration());
    Persister persister = new XMLStore(AppConfiguration.getDryConfiguration());
    this.tm = new TransactionManager(reader, persister);
}
// after
public WorkflowEngine() { this.tm = makeTransactionManager(); }
protected TransactionManager makeTransactionManager() { /* creation moved here */ }
// test
class TestWorkflowEngine extends WorkflowEngine {
    protected TransactionManager makeTransactionManager() {
        return new FakeTransactionManager();
    }
}
```

### Extract and Override Getter
- **When**: Constructor-created object with *many* problematic methods; especially the C++ workaround for factory methods.
- **Steps**: (1) Introduce a **lazy getter** (`if (tm == 0) { create }; return tm;`); (2) replace every use of the variable with the getter, initialize to null in constructors; (3) subclass and override the getter to return a fake.
- **Caveat**: Someone may touch the variable before initialization — ensure *all* code uses the getter; in C++ watch object lifetime/deletion of the test instance.

### Extract Implementer
- **When**: You want *Extract Interface* but the class's current name is the perfect interface name and you lack rename tooling.
- **Steps**: (1) Copy the class declaration to `ProductionXXX`; (2) gut the original into a pure interface (delete non-public members, make remaining methods abstract; C++: add pure virtual destructor); (3) make the production class implement it; (4) compile the system and replace instantiations of the old name with `ProductionXXX`.
- **Caveat**: In an inheritance hierarchy this gets tricky (you must layer Production classes into the hierarchy); consider plain *Extract Interface* with a new name instead. Creation sites still depend on a concrete class — consider a factory.

### Extract Interface
- **When**: You need to fake a collaborator; one of the safest techniques — every mistake is a compile error.
- **Steps**: (1) Create an empty interface with a good name; (2) make the original class implement it (harmless); (3) change the use-site to the interface type; (4) compile and add method declarations the compiler demands, with empty bodies in the fake.
- **Caveat**: Don't extract every public method — only what's used (*Lean on the Compiler*). Avoid `I`-prefix names. Danger zone: pulling a **non-virtual** C++ method into an interface makes subclass same-signature methods virtual and can change behavior.

### Introduce Instance Delegator
- **When**: Static/utility-class methods with bad dependencies ("static cling") need an object seam.
- **Steps**: (1) Add an instance method that delegates to the static (*Preserve Signatures*); (2) use *Parameterize Method* etc. to hand callers an instance; (3) over time, move static bodies into instance methods and delete the statics.
- **Caveat**: Interim state (a class of statics plus a couple of delegating instance methods) looks weird — it's transitional.

### Introduce Static Setter
- **When**: Singletons or global mutable state must be replaced under test.
- **Steps**: (1) Make the singleton constructor protected so you can subclass; (2) add a static `setTestingInstance` that destroys the old instance and installs the new; (3) subclass to sense/separate; alternatively *Extract Interface* on the singleton and let the setter take the interface.
- **Caveat**: You're weakening access protection — enforce "one instance" by team convention. Static state leaks across tests: reset in `setUp`/`tearDown`. Long-term goal: reduce global references until the singleton becomes a normal class.

### Link Substitution
- **When**: Procedural C (or Java classpath) code where you can't substitute polymorphically; best for faking whole external libraries that are pure data sinks (e.g., graphics).
- **Steps**: (1) Identify functions/classes to fake; (2) write alternative definitions with identical signatures (record calls in globals for sensing); (3) adjust the build/classpath to link them instead.
- **Caveat**: The seam lives in the build, not the code — good for tests, not for varying production behavior; C++ name mangling makes it impractical for classes.

### Parameterize Constructor
- **When**: A constructor internally news up a collaborator you need to replace. Easy and widely applicable.
- **Steps**: (1) Copy the constructor; (2) add a parameter for the object, assign it instead of creating; (3) make the old constructor delegate: `this(new MailReceiver(), checkPeriodSeconds);` — existing clients unchanged.
- **Caveat**: The new constructor lets production clients grow dependencies on the collaborator's type (usually a small concern). C++ default-argument shortcut forces a header include; avoid.

### Parameterize Method
- **When**: A *method* creates an object internally that you want to sense or replace.
- **Steps**: (1) Copy the method, add a parameter for the object; (2) keep the original signature as a forwarding method that passes `new TestResult` (or similar).
- **Caveat**: Same client-dependency issue as Parameterize Constructor; if that matters, use *Extract and Override Factory Method*. Same-name overloads can confuse — consider `runWithTestResult(...)`.

### Primitivize Parameter
- **When**: Back-against-the-wall case: the class (e.g., `Sequence`) would "suck the world" into the harness, but the needed computation works on a primitive representation.
- **Steps**: (1) Write a tested **free function** operating on primitives (`SequenceHasGapFor(vector<unsigned int>, ...)`); (2) add a thin method on the class that builds the representation and delegates.
- **Caveat**: Leaves code in a poor state (exposed representation, duplicated data, untested glue) — use only when confident you'll bring the class under test later; often a predecessor to *Sprout Class*.

### Pull Up Feature
- **When**: The cluster of methods you need to change doesn't touch the class's bad dependencies (e.g., `getDeadtime` vs. database-bound `validate`).
- **Steps**: (1) Create an abstract superclass; (2) copy the wanted methods (and what they use) up, *Preserve Signatures*, *Lean on the Compiler*; (3) leave the bad dependencies in the original subclass; (4) make a testing subclass of the abstract class.
- **Caveat**: Spreads one responsibility across two classes; a delegation-based factoring is better later. Keep the superclass abstract so unused concrete classes don't look like dead code.

### Push Down Dependency
- **When**: Inverse of Pull Up: the *dependencies* (e.g., UI calls like `AfxMessageBox`) are the minority — isolate them downward.
- **Steps**: (1) Make the class abstract; (2) create a production subclass named for the dependency environment (`WindowsOffMarketTradeValidator`) and push the offending members into it as overrides of new protected abstract methods; (3) create a testing subclass that nulls them out.
- **Caveat**: Inheritance-for-testing isn't ideal; once tested, migrate toward delegating the pushed-down behavior to its own class.

### Replace Function with Function Pointer
- **When**: C: you need a seam per-function without the build gymnastics of *Link Substitution*.
- **Steps**: (1) Declare a function pointer with the original function's name and signature; (2) rename the real function (`db_store` → `db_store_production`); (3) initialize the pointer at program startup; (4) tests assign their own function to the pointer.
- **Caveat**: Happens entirely at compile time (minimal build impact), but pointers can be corrupted; if you're doing this a lot, consider migrating files to C++ for richer seams.

### Replace Global Reference with Getter
- **When**: A class references globals/singletons (a static call like `Inventory.getInventory()` counts) in several places.
- **Steps**: (1) Write a protected getter wrapping the global access; (2) replace every reference with the getter; (3) subclass and override the getter in a testing subclass to return a fake.
- **Caveat**: The global's class may itself need a protected constructor so the fake can subclass it.

```java
protected Inventory getInventory() { return Inventory.getInventory(); }
// test
class TestingRegisterSale extends RegisterSale {
    Inventory inventory = new FakeInventory();
    protected Inventory getInventory() { return inventory; }
}
```

### Subclass and Override Method
- **When**: The core OO technique — most others are variations. Use inheritance in a test to nullify behavior you don't care about or access behavior you do.
- **Steps**: (1) Find the smallest set of methods to override; (2) make them overridable (virtual/non-final) and visible enough (protected in Java/C#); (3) create a testing subclass overriding them; (4) verify it builds in the harness.
- **Caveat**: Easy to null out too much and test nothing meaningful; think in the *paper view* — the testing subclass is a translucent sheet over the class. Prefer overriding existing methods; extracting new ones without tests carries risk.

### Supersede Instance Variable
- **When**: C++ (or similar) where constructor-created objects can't be replaced via overridden virtuals (the language suppresses virtual dispatch in constructors) and *Parameterize Constructor* is too awkward.
- **Steps**: (1) Add `supersedeXXX(newObject)` that safely deletes the old instance and installs the replacement; (2) call it in tests before exercising the object.
- **Caveat**: Setters that swap an object's collaborators mid-life are poor practice generally — the fancy `supersede` prefix exists precisely so you can grep that production code never calls it. Watch for other references to the replaced object.

### Template Redefinition
- **When**: C++ (or generics + type aliasing): the dependency is a member's *type* (e.g., `CSocket m_socket`), especially in already-templatized code.
- **Steps**: (1) Turn the class into `template<typename SOCKET> class AsyncReceptionPortImpl`, moving method bodies to the header; (2) `typedef AsyncReceptionPortImpl<CSocket> AsyncReceptionPort;` so no references change; (3) instantiate with `FakeSocket` in tests.
- **Caveat**: Code moves into headers → more recompilation for template users; bias toward inheritance-based techniques unless the code is already templated.

### Text Redefinition
- **When**: Interpreted languages (Ruby): redefine methods on the fly in the test file.
- **Steps**: (1) `require` the module in the test file; (2) reopen the class and redefine just the offending methods (e.g., an empty `report_deposit`) before the tests.
- **Caveat**: The redefinition persists until the program ends — easy to forget and poison later tests. C/C++ analog: the preprocessing seam.

## Key Takeaways
1. These refactorings are for getting tests in place *without* tests — bias toward the change you're most confident in, not the prettiest structure.
2. *Preserve Signatures* and *Lean on the Compiler* are the safety rails for nearly every technique.
3. Uglier-but-tested beats elegant-and-untested; access-protection loosening and exposed internals are temporary surgical scars.
4. Choose by dependency shape: one call → Extract and Override Call; constructor creation → Parameterize Constructor / Factory Method; globals → Replace Global Reference with Getter / Introduce Static Setter; procedural C → Link Substitution / Function Pointer; untouchable class → Subclass and Override, Pull Up Feature, or Push Down Dependency.
5. *Subclass and Override Method* is the parent pattern; learn it first.

## Connects To
- **Ch 23 (How Do I Know That I'm Not Breaking Anything?)**: read before applying these — hyperaware editing, Preserve Signatures, Lean on the Compiler.
- **Ch 4 (The Seam Model)**: each technique creates an object, link, or preprocessing seam with an enabling point.
- **Ch 9/10 (getting classes/methods into a harness)**: the problems these techniques solve.
- **Fowler's *Refactoring***: several techniques are Fowler refactorings re-stepped to be safe without tests.
