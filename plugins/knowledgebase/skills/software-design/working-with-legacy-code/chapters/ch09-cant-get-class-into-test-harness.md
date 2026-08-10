# Chapter 9: I Can't Get This Class into a Test Harness

## Core Idea
Instantiating a class in a test harness fails for four recurring reasons — objects can't be created easily, the harness won't build with the class, the constructor has bad side effects, or work you need to sense happens in construction — and each reason maps to a small arsenal of dependency-breaking techniques, taught here through seven "cases."

## Frameworks Introduced
- **Construction Test**: Just try it — write a test that only constructs the object and let the compiler tell you what's needed.
  - When to use: First move against any class you want in a harness; skip the analysis.
  - How: Write `new CreditValidator()` in a test with no assertion; add parameters as the compiler demands them; once construction works, delete or rename the test into something substantial.
- **Pass Null**: When a constructor parameter is hard to construct and your test doesn't need it, pass null.
  - When to use: Java/C# (or any language that throws on null dereference at runtime) — never in C/C++ where it corrupts silently, and never in production code.
  - How: Start with `new CreditValidator(null, null, "a")` and fill in real parameters only when a test actually exercises them; the harness catches the exception if the parameter turns out to be used.
- **Extract Interface (to fake an irritating parameter)**: Carve an interface out of the problematic parameter's class and hand the constructor a fake.
  - When to use: A parameter like `RGHConnection` that connects to a server — slow, unreliable, unwanted in tests.
  - How: Extract `IRGHConnection` (tool-assisted or by hand), write a `FakeConnection` with empty bodies and a settable public `report` field, pass it to the constructor, and script the responses your test needs.
- **Parameterize Constructor**: Externalize a dependency hidden inside a constructor by passing it in — without breaking existing clients.
  - When to use: Hidden dependency — the constructor itself news up a resource (`service(new mail_service)`).
  - How: 1) Extract the constructor body into `initialize(dependency)` (safe without tests — Preserve Signatures). 2) Add a constructor taking the dependency. 3) Keep the original signature as a constructor that calls `initialize(new mail_service)` (in Java/C#, `this(new MailService())`). Tests use the parameterized one; clients never know.
- **Supersede Instance Variable**: Add a setter that swaps in a replacement object after construction.
  - When to use: Construction blob — the constructor creates objects from other objects it created (`cursor = new FocusWidget(brush, backgroundPanel)`), and your language (C++) forbids Extract and Override Factory Method because virtual calls in constructors don't resolve to subclasses.
  - How: Write `supersedeCursor(FocusWidget *newCursor)` that deletes/replaces the field; pass a fake built via Extract Interface/Implementer. In C++, mind destructor ownership; never call superseding methods in production code (resource-management risk). Last resort by preference.
- **Introduce Static Setter**: Relax a singleton so each test can install its own instance.
  - When to use: Irritating global dependency — `PermitRepository.getInstance()` calls scattered across constructors, methods, and statics in a dozen classes.
  - How: 1) Add `public static void setTestingInstance(PermitRepository newInstance)`. 2) Relax the private constructor (protected/public/package). 3) In `setUp()`, build a repository, populate it, install it. Alternative: a `resetForTesting()` that nulls the instance so each test gets a fresh singleton — works when the singleton's public methods suffice to set up state; otherwise prefer the setter plus a subclass. Guard singleton-ness with build/runtime checks or team rule instead of the compiler.
- **Subclass and Override Method (against parameters and singletons)**: Override just the problematic behavior in a testing subclass.
  - When to use: Aliased parameter — Extract Interface would cascade absurdly (interface-per-class down a `Permit` hierarchy) when only one method (`validate()` hitting the database) is the problem; also to make fake singletons (`TestingPermitRepository` overriding `findAssociatedPermit` with a HashMap).
  - How: Subclass, override only the offending method (even as an anonymous/local class inside the test — `AlwaysValidPermit extends FakeOriginationPermit` overriding `validate()` to call `becomeValid()`), and ensure you're not overriding away the behavior you mean to test.

## Key Concepts
- **Irritating parameter**: A constructor argument (like a live server connection) whose construction cost or side effects block testing.
- **Hidden dependency**: A resource the constructor creates and uses internally, invisible in the signature.
- **Construction blob**: A constructor that creates objects and uses them to create further objects, leaving no seam to reach the one you must sense.
- **Onion parameter**: Objects needing objects needing objects to construct a single constructor argument; peel by faking only the most immediate dependency.
- **Aliased parameter**: A parameter whose type sits in a hierarchy where extracting interfaces everywhere would explode the design.
- **Test code vs. production code**: Test code can break rules (public fields, empty methods, passing null) but must stay clean — duplicated setup lines belong in `setUp()`.
- **Null Object Pattern**: A do-nothing stand-in (NullEmployee with no name that ignores `pay()`) that shields clients from null checks — for production code, where Pass Null is forbidden; dangerous when clients count successes.
- **Singleton's three honest reasons**: single real-world thing, danger of two (nuclear rod controllers), resource cost of two — versus the common dishonest one: wanting a global variable.
- **Include-dependency fakery (C++)**: Supplying alternate definitions like an empty `SchedulerDisplay::displayEntry` in the test file, at the cost of a separate test program per class and maintained duplicate definitions.

## Mental Models
- Don't analyze — attempt: write the construction test and let the compiler enumerate the obstacles one at a time.
- Read reactions to `new CreditValidator(connection, null, "a")` as a system diagnostic: if "we pass null all the time" sounds normal, the codebase is already full of null-checks and conditional slime.
- Ask *why* a dependency is bad before choosing a weapon: hard to create → fake it via interface; bad side effect in one method → Subclass and Override just that method; global reach → fix it at the source (the singleton).
- Treat every test as a mini-application, totally isolated from the others — the exact property singletons destroy, which is why the singleton property must be relaxed under test.
- When a global truly is used everywhere, the finding isn't "parameterize harder" — it's "there is no layering in this code."

## Anti-patterns
- **Passing null in production code**: Test-only trick; in production reach for Null Object or a different protocol.
- **Pass Null in C/C++**: No runtime null detection — tests crash mysteriously or, worse, silently corrupt memory.
- **Extract Interface all the way down a hierarchy**: Near one-to-one class/interface ratios clutter the design; sever only the connection that hurts.
- **Enforcing singleton-ness with a private constructor while needing tests**: The design goals conflict; relax the constructor and protect single-instance-ness with build checks, runtime alarms, or team rules.
- **Counting on null objects where success matters**: `employeesPaid++` counts NullEmployees too — the count silently lies.
- **Overusing the C++ duplicate-definition trick**: Separate test programs and forever-maintained fake definitions; reserve it for huge classes with severe dependency problems, as a temporary refactoring platform.

## Code Examples
```java
public class FakeConnection implements IRGHConnection {
    public RFDIReport report;

    public void connect() {}
    public void disconnect() {}
    public RFDIReport RFDIReportFor(int id) { return report; }
    public ACTIOReport ACTIOReportFor(int customerID) { return null; }
}
```
- **What it demonstrates**: A fake after Extract Interface — empty bodies and a settable public field are fine in test code.

```csharp
public class MailingListDispatcher
{
    public MailingListDispatcher()
    : this(new MailService())
    {}

    public MailingListDispatcher(MailService service) {
        ...
    }
}
```
- **What it demonstrates**: Parameterize Constructor with the original signature preserved — clients call the default constructor, tests inject the service.

```java
public void testHasPermits() {
    class AlwaysValidPermit extends FakeOriginationPermit {
        public void validate() {
            becomeValid();   // instead of touching the database
        }
    };
    Facility facility = new IndustrialFacility(Facility.HT_1, "b",
                                            new AlwaysValidPermit());
    assertTrue(facility.hasPermits());
}
```
- **What it demonstrates**: Subclass and Override Method on an aliased parameter — a local class overrides only the database-touching `validate()`.

## Reference Tables
| Case | Problem shape | Primary technique(s) |
|---|---|---|
| Irritating Parameter | Constructor arg is slow/unreliable to build (live connection) | Extract Interface + fake; Pass Null; Subclass and Override Method |
| Hidden Dependency | Constructor news up the resource itself | Parameterize Constructor (also: Extract and Override Getter / Factory Method, Supersede Instance Variable) |
| Construction Blob | Constructor builds objects from objects it built | Extract and Override Factory Method (not in C++ constructors); Supersede Instance Variable |
| Irritating Global Dependency | Singleton / global reached from everywhere | Introduce Static Setter; relax constructor; Subclass and Override Method; Extract Interface + Lean on the Compiler |
| Horrible Include Dependencies (C++) | Transitive #includes block compiling the class | Duplicate fake definitions in a separate test program; shared Fakes.h |
| Onion Parameter | Args need args need args | Pass Null; Extract Interface/Implementer on the most immediate dependency |
| Aliased Parameter | Interface extraction would cascade through a hierarchy | Subclass and Override Method on just the offending method |

## Worked Example
The Case of the Irritating Global Dependency, end to end. `Facility`'s constructor calls `PermitRepository.getInstance().findAssociatedPermit(notice)` — a singleton, and the same line appears in ~10 other classes. Parameterizing every constructor would take forever, so fix it at the source. 1) Add `setTestingInstance(PermitRepository)` to the singleton (Introduce Static Setter). 2) The private constructor blocks creating a testing instance — examine why single-instance-ness is enforced; here it's really a global variable, so relax the constructor to protected. 3) The real repository talks to a database, so Subclass and Override Method: `TestingPermitRepository extends PermitRepository` backs `findAssociatedPermit` with a HashMap and adds `addAssociatedPermit`. The protected constructor still prevents casual second instances while permitting subclasses. 4) Where dependencies are too extensive even for that, Extract Interface (`IPermitRepository` with all public non-static methods), retype the static field and `getInstance()` to the interface, and Lean on the Compiler to chase the reference changes. 5) `setUp()` builds a populated testing repository and installs it, giving each test its own isolated "global."

## Key Takeaways
1. Diagnose which of the four problems you have — can't create the object, can't build the harness, constructor side effects, or construction work you must sense — then pick from that case's techniques.
2. Always start with a construction test; the compiler is your to-do list.
3. Pass Null aggressively in Java/C# tests, never in production and never in C/C++.
4. Fakes may break encapsulation rules, but test code must stay as clean and readable as any code — extract duplicated setup into `setUp()`.
5. Parameterize Constructor plus a delegating default constructor injects dependencies with zero client impact — reach for it first on hidden dependencies.
6. Singletons yield to testing by relaxing the singleton property: static setter or reset method, protected constructor, testing subclass; enforce single-instance-ness socially or with checks, not by sacrificing testability.
7. Before extracting interfaces down a hierarchy, ask what specifically makes the dependency bad — often overriding one method severs exactly the connection that hurts.

## Connects To
- **Ch 6**: When these techniques cost more time than you have, sprout or wrap instead — but Ch 9 is the "confront it" path.
- **Ch 7**: The same interface extractions that enable harnesses also build compilation firewalls.
- **Ch 10**: After the object exists in a harness, method-level obstacles get their own casebook.
- **Ch 22**: When dependencies are tangled inside monster methods, extract methods there before Subclass and Override can work.
- **Dependency injection (external concept)**: Parameterize Constructor is manual constructor injection, decades before the frameworks.
