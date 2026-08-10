# Chapter 3: Sensing and Separation

## Core Idea
There are exactly two reasons to break dependencies for testing — sensing (you can't access the values your code computes) and separation (you can't even get the code into a harness to run) — and the dominant technique for sensing is faking collaborators.

## Frameworks Introduced
- **Sensing**: "We break dependencies to sense when we can't access values our code computes."
  - When to use: the code's effects happen inside a collaborator (hardware, display, another subsystem) and its interface won't tell you what happened.
  - How: put a fake in the collaborator's place and test through it — the fake records what your class did to it.
- **Separation**: "We break dependencies to separate when we can't even get a piece of code into a test harness to run."
  - When to use: constructing or running the class drags in databases, sockets, hardware, or nearly the whole system.
  - How: break dependencies (a whole catalog of techniques exists); typically you need both sensing and separation, and neither is uniformly "tougher."
- **Fake Object**: An object that impersonates some collaborator of your class when it is being tested.
  - When to use: the one dominant technique for sensing.
  - How: extract the collaborator's role into an interface (e.g., `Display`), implement it once for production (`ArtR56Display`) and once for tests (`FakeDisplay` that records calls), inject via constructor, assert on what was recorded.
- **Mock Object**: A more advanced fake that performs assertions internally.
  - When to use: when you'd otherwise be writing a lot of hand-rolled fakes and a mock framework exists for your language.
  - How: set expectations (`display.setExpectation("showLine", "Milk $3.99")`), exercise the object, then call `verify()` — unmet expectations fail the test. Simple fakes suffice in most situations.

## Key Concepts
- **Fake object**: A test-time stand-in implementing a collaborator's interface, with extra methods for the test to interrogate.
- **Mock object**: A fake that internally checks expected calls and fails the test on `verify()` if they weren't met.
- **Two sides of a fake**: One side faces the class under test (the interface method, e.g. `showLine`); the other faces the test (the interrogation method, e.g. `getLastLine`) — which is why the test declares the variable as `FakeDisplay`, not `Display`.
- **Closed box**: A class whose construction and effects are invisible from outside (e.g., talks to real hardware), making testing impossible without dependency breaking.
- **Divide and conquer testing**: A fake-based test tells you only how your class affects its collaborator — but that's real, and it localizes errors.
- **Fakes in non-OO languages**: Implement a fake by defining an alternative function that records values in a global data structure the tests read.

## Mental Models
- Before writing any test, ask which problem you have: "can't see the result" (sensing) or "can't even run it here" (separation) — the answer picks your technique.
- Think of a fake as two-faced: the production interface toward the code under test, the interrogation interface toward the test.
- When someone says "that's not really testing" (the fake never touches the real display), answer with divide and conquer: this test pins how `Sale` affects displays; a failing real display is a different unit's problem, and knowing that saves enormous debugging time.
- In C++, remember that link time alone can make rapid turnaround impossible without breaking dependencies — separation is also a build-speed tool.

## Anti-patterns
- **Testing against real hardware/infrastructure because it feels more "real"**: sniffing network packets or wiring up endpoint clusters is enormous work, and the logic you need to change usually doesn't require any of it.
- **Dismissing fake-based tests as not real tests**: even a pixel-perfect real-display test wouldn't prove the software works on all hardware; every test divides and conquers.
- **Holding the fake by its interface type in the test**: declare it as the fake class, or you can't call the interrogation side (`getLastLine`).
- **Reaching for mock frameworks by default**: they're not available in all languages, and simple fakes suffice in most situations.

## Code Examples
```java
public class FakeDisplay implements Display
{
    private String lastLine = "";

    public void showLine(String line) {
        lastLine = line;
    }

    public String getLastLine() {
        return lastLine;
    }
}
```
```java
public class SaleTest extends TestCase
{
    public void testDisplayAnItem() {
        FakeDisplay display = new FakeDisplay();
        Sale sale = new Sale(display);

        sale.scan("1");
        assertEquals("Milk $3.99", display.getLastLine());
    }
}
```
- **What it demonstrates**: The complete fake-object pattern — record on the interface side, interrogate on the test side — enabling sensing of `Sale`'s effect without cash-register hardware.

## Worked Example
Point-of-sale `Sale.scan(barcode)` must show the item name and price on a cash-register display, but the display API calls are buried inside `Sale` — the effect can't be sensed. Steps: (1) find where the display is updated and move all display code into a new class `ArtR56Display`, so behavior is identical but localized; (2) extract interface `Display` with one method `void showLine(String line)`; (3) have `Sale` accept a `Display` through its constructor and call `display.showLine(itemLine)` in `scan`; (4) implement `FakeDisplay` (records the last line) and test: scan `"1"`, assert `"Milk $3.99"` came through. Production wires in `ArtR56Display`; tests wire in `FakeDisplay`. Same code path, now fully sensable. The `NetworkBridge` example opens the chapter as the motivating closed box: constructor may touch real hardware (separation problem) and its effects on endpoints are invisible (sensing problem).

## Key Takeaways
1. Every dependency you break for testing serves sensing, separation, or both — name which one before choosing a technique.
2. Faking collaborators is the dominant sensing technique: interface + production implementation + recording fake + constructor injection.
3. A fake has two sides; hold it by its concrete type in tests so you can interrogate it.
4. Fake-based tests are real tests — they localize errors by dividing responsibility between units.
5. Prefer simple hand-written fakes; graduate to mock objects only when fakes proliferate.
6. Fakes work in procedural code too: substitute a function that records into globals.

## Connects To
- **Ch 2**: Supplies the "why" behind step 3 (break dependencies) of the Legacy Code Change Algorithm.
- **Ch 4**: Seams are *where* you swap in fakes; the enabling point is *how*.
- **Ch 19 (My Project Is Not Object-Oriented)**: Fakes via alternative functions and global recording structures.
- **Ch 5**: Mock object libraries (www.mockobjects.com) and the harnesses these tests run in.
