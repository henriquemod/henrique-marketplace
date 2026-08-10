# Chapter 10: I Can't Run This Method in a Test Harness

## Core Idea
Instantiating the class is only half the battle — you still have to call the method and sense its results. When a method is private, has unbuildable parameters, or has side effects you can't observe, either loosen access deliberately (test through public methods, make it protected and subclass) or carve the method apart until the untestable parts are behind overridable seams.

## Frameworks Introduced
- **The Private Method Rule**: "If we need to test a private method, we should make it public. If making it public bothers us, in most cases, it means that our class is doing too much and we ought to fix it."
  - When to use: any time you're tempted to test a private method directly.
  - How: (1) First try to test through a public method — it guarantees you test the method as it's actually used and keeps you from over-generalizing it. (2) If the method is just a utility, an extra public method is forgivable — but consider whether it belongs on another class. (3) If clients calling it could corrupt the class's state, move the private methods to a new class where they are public, and hold an internal instance — testable methods and a better design.
- **Protected + Subclass access** (poor man's version of Expose Static Method / Subclass and Override Method):
  - When to use: you can't afford the full responsibility-separating refactoring right now, but making the method fully public would let production callers break invariants.
  - How: change `private` to `protected`; create a testing subclass that exposes the method (in C++, a `using BaseClass::method;` declaration delegates automatically). Accept the small encapsulation loss as a fair trade for tests; let it nag you into the real refactoring later.
- **Adapt Parameter (326)**: replace a parameter type you can't construct with one you can.
  - When to use: a method takes a library type with no public constructor that is `sealed`/`final` (e.g., `HttpFileCollection`), so Extract Interface / Extract Implementer are impossible.
  - How: find a non-sealed ancestor (`NameObjectCollectionBase`), change the parameter to accept it (or your subclass of it), and Lean on the Compiler (315) to fix call sites.
- **Skin and Wrap the API (205)**: put a thin interface + wrapper over an untouchable library class.
  - When to use: you need instances of a sealed/final library class (e.g., `HttpPostedFile`) inside a test.
  - How: extract an interface (`IHttpPostedFile`) covering only what you use (`FileName`, `ContentLength`); write a production wrapper (`HttpPostedFileWrapper`) delegating to the real object and a fake (`FakeHttpPostedFile`) for tests; change production code to depend on the interface.
- **Extract-and-Override for side effects** (Extract Method (415) + Subclass and Override Method (401)):
  - When to use: a method's work disappears into GUI components or other objects with no place to sense results ("undetectable side effect").
  - How: (1) Extract the whole method body to separate yourself from framework parameter types (e.g., `ActionEvent` → `performCommand(String)`). (2) Promote collaborator locals to instance variables. (3) Extract each chunk that touches a collaborator into its own command or query method, named for what it computes for this class — names must hide the display components. (4) Subclass, override the extracted methods with sensing stubs, and test the logic that remains.

## Key Concepts
- **Command/Query Separation (Bertrand Meyer)**: a method should be a command (modifies state, returns nothing) or a query (returns a value, modifies nothing), never both — so callers can reuse queries freely without checking bodies for side effects.
- **Hidden method**: a private method you need to change but can't reach from a test.
- **Undetectable side effect**: work a method does through collaborators that the calling code can never observe or verify.
- **Sealed/final classes**: library classes that block both instantiation and subclassing, killing Extract Interface/Extract Implementer as options.
- **Lean on the Compiler (315)**: change a declaration and let compile errors show every place that must be updated.
- **Testable design equivalence**: "Good design is testable, and design that isn't testable is bad" — testing pain is a design signal, not just an inconvenience.

## Mental Models
- Treat testing pain as a diagnosis: if exposing a method for tests feels wrong, the class has too many responsibilities — the fix is Chapter 20's class-splitting, not cleverer test tricks.
- Use reflection-based access to private members only as a last resort — it hides how bad the code is getting and "delays the bill"; the pain of legacy code is the impetus to fix it.
- Think of every direct call to a sealed/final library class as a seam you gave away. Wrap library classes you don't control so you have wiggle room later.
- When extracting methods around a side effect, name each extraction for what it computes from the class's perspective, never for the widget it touches — the names should survive when the GUI decision changes (e.g., `SymbolSource`, not `DetailFrameOpener`).

## Anti-patterns
- **Keeping tests that reach private state via reflection**: prevents the team from feeling how tangled the code is; root causes (overly responsible classes) go unfixed until the cost is ridiculous.
- **Making a state-critical private method public**: production callers can now corrupt internal invariants (e.g., camera tracking state in `CCAImage`).
- **Depending directly on sealed/final library classes**: "When we depend directly on libraries that are out of our control, we are just asking for trouble."
- **Insisting on clean names/structure before extracting**: it's okay to extract methods with poor names or structure to get tests in place — safety first; clean up after tests exist.

## Code Examples
```cpp
class TestingCCAImage : public CCAImage
{
public:
    // Expose all CCAImage implementations of setSnapRegion
    // as part of my public interface. Delegate all calls to CCAImage.
    using CCAImage::setSnapRegion;
};
```
- **What it demonstrates**: making a method `protected` and re-exposing it in a testing subclass via a C++ `using` declaration — test access without a public production API.

```java
public class TestingAccountDetailFrame extends AccountDetailFrame {
    String displayText = "";
    String accountSymbol = "";

    void setDescription(String description) {}
    String getAccountSymbol() { return accountSymbol; }
    void setDisplayText(String text) { displayText = text; }
}

public void testPerformCommand() {
    TestingAccountDetailFrame frame = new TestingAccountDetailFrame();
    frame.accountSymbol = "SYM";
    frame.performCommand("project activity");
    assertEquals("SYM: basic account", frame.displayText);
}
```
- **What it demonstrates**: after extracting collaborator-touching code into overridable methods, a subclass stubs the GUI and senses the remaining logic.

## Worked Example
`AccountDetailFrame.actionPerformed` (Java AWT) did everything: read the action command, built detail text, created and showed a `DetailFrame`, pulled a symbol back out of it, and set text on its own `TextField`. Running it in a harness would pop up windows — no place to sense anything.

1. **Extract the whole body** into `performCommand(String source)` — the test no longer needs an `ActionEvent`.
2. **Promote** the local `detailDisplay` frame to an instance variable.
3. **Extract collaborator access** into intention-named methods: `setDescription(String)` (creates + shows the `DetailFrame`), `getAccountSymbol()` (reads from it), `setDisplayText(String)` (writes the `TextField`). Names hide the display components.
4. **Subclass and Override Method**: `TestingAccountDetailFrame` overrides all three as stubs/sensors, and a test verifies that `performCommand("project activity")` produces `"SYM: basic account"` in the display.

The result is admittedly crude — `setDescription` creating and showing a frame is nasty — but the business logic now runs in a test. The next step (Figure 10.2) is moving the extracted responsibilities onto real collaborators: a `SymbolSource` class owning the `DetailFrame` interaction, and the display code behind its own boundary. `SymbolSource` is named for its job from `AccountDetailFrame`'s point of view, ready to become an interface if the "open another frame" decision changes.

## Key Takeaways
1. Prefer testing private methods through the public methods that use them — it tests the method as actually used and prevents over-generalization.
2. If you truly need to test a private method, make it public; if that bothers you, the class is doing too much — move the methods to a new, internally-held class.
3. `protected` + testing subclass is an acceptable interim trade of encapsulation for tests when the full refactoring isn't affordable now.
4. Don't build lasting test suites on reflection tricks against private state — they anesthetize the team to worsening design.
5. For sealed/final library types: Adapt Parameter for parameters you only iterate/read, Skin and Wrap the API for objects you must fabricate.
6. Break undetectable side effects with coarse Extract Method refactorings, then Subclass and Override Method to stub collaborators — automated, conservative extractions first; cleanup after tests exist.
7. Follow Command/Query Separation in the methods you extract so tests (and readers) can call queries without fear of side effects.

## Connects To
- **Ch 9 (I Can't Get This Class into a Test Harness)**: instantiation problems come first; this chapter starts where Ch 9 ends.
- **Ch 20 (This Class Is Too Big...)**: the real fix for hidden-method pain is separating responsibilities into classes.
- **Ch 14 / Ch 15 (library and API dependencies)**: wrapping untouchable library classes is developed further there.
- **Dependency-breaking catalog**: Expose Static Method (345), Break Out Method Object (330), Subclass and Override Method (401), Adapt Parameter (326), Extract Interface (362).
- **Meyer's Command/Query Separation**: the design principle guiding how to split extracted methods.
