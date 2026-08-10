# Chapter 5: Tools

## Core Idea
Legacy work needs an editor, a build system, a testing framework, and (ideally) refactoring tools — but automated refactorings are only trustworthy if they truly preserve behavior, and the most effective testing tools (xUnit, FIT/Fitnesse) are free.

## Frameworks Introduced
- **Vetting Automated Refactoring Tools**: A change is a refactoring only if it doesn't change behavior; tools that don't verify this can silently introduce bugs.
  - When to use: whenever adopting a new refactoring tool.
  - How: run sanity checks — extract a method with the name of an existing method in the class: flagged as error? Name of a base-class method: detected? First thing to stress-test is extract-method support; if the tool's refactorings don't preserve behavior, don't use them and follow no-tool advice instead — it's safer.
- **xUnit**: Kent Beck's unit-testing framework design (Smalltalk original, Java port with Erich Gamma), ported to most languages.
  - When to use: the default harness for all unit-level and many larger tests.
  - How: key features — tests written in the development language itself; all tests run in isolation; tests grouped into suites, runnable and rerunnable on demand.
- **FIT (Framework for Integrated Tests)**: Ward Cunningham's framework — documents about the system with embedded tables of inputs/outputs, saved as HTML, run as tests.
  - When to use: higher-level tests and communication between developers and people who specify behavior.
  - How: write HTML with test tables; customize table-handling code to invoke your code; output is the same HTML with cells green (pass) or red (fail). Specifiers embed failing tests; developers make them pass — a shared, current view of system capability.
- **Fitnesse**: FIT hosted in a wiki (mostly by Robert Martin and Micah Martin) — hierarchical pages of test tables, runnable individually or as suites.
  - When to use: team collaboration on FIT-style tests.

## Key Concepts
- **Refactoring (Fowler's definition)**: "A change made to the internal structure of software to make it easier to understand and cheaper to modify without changing its existing behavior."
- **JUnit test method**: Any `void testXXX()` method in a `TestCase` subclass; the runner uses reflection to find them.
- **One object per test method**: JUnit creates a separate instance of the test class for each test method, so tests cannot affect each other.
- **setUp/tearDown**: `setUp` runs before each test method in its own object (fresh fixtures every test, resources allocated only when needed, setup failures reportable); `tearDown` runs after.
- **CppUnitLite**: Feathers's minimal C++ harness — C++ lacks reflection, so a `TEST(name, class)` macro creates and statically self-registers a test object; briefer than CppUnit's manual `suite()` registration.
- **NUnit**: xUnit for .NET; marks test classes/methods with attributes (`<TestFixture()>`, `<Test()>`) instead of naming conventions.
- **Mock object libraries**: Freely available; www.mockobjects.com was the reference index.

## Mental Models
- Trust a refactoring tool the way you'd trust a fake: only after testing it yourself — run your own sanity checks before believing "automated" means "safe."
- Chained automated refactorings without intermediate edits can be safe without tests, but only if you know exactly what the tool checks and what it doesn't; it's still a good idea to have tests around code first.
- Prefer free, in-language, in-process test tools over expensive GUI/web capture-replay suites: UIs are volatile and too far from the functionality, and failures there are hard to diagnose.
- Use FIT when the problem is communication: specifiers write executable expectations, developers turn them green.

## Anti-patterns
- **Trusting a tool's refactorings blindly**: Fringe tools don't verify behavior preservation — see the `alpha` example below where a mechanical "remove variable" changes side-effect counts.
- **License-per-seat GUI testing tools as the whole strategy**: Teams buy them yearly and they don't live up to the price; testing through volatile UIs is more work than anyone admits.
- **Skipping tests because "the tool refactors safely"**: Only holds for pure chains of verified refactorings with zero manual edits in between.

## Code Examples
```java
public class A {
    private int alpha = 0;
    private int getValue() {
        alpha++;
        return 12;
    }
    public void doSomething() {
        int v = getValue();
        int total = 0;
        for (int n = 0; n < 10; n++) {
            total += v;
        }
    }
}
```
- **What it demonstrates**: After at least two real Java tools "remove variable `v`", the loop body becomes `total += getValue()` — `alpha` is now incremented 10 times instead of once; the automated refactoring did not preserve behavior.

```java
public class EmployeeTest extends TestCase {
    private Employee employee;

    protected void setUp() {
        employee = new Employee("Fred", 0, 10);
        TDate cardDate = new TDate(10, 10, 2000);
        employee.addTimeCard(new TimeCard(cardDate, 40));
    }

    public void testOvertime() {
        TDate newCardDate = new TDate(11, 10, 2000);
        employee.addTimeCard(new TimeCard(newCardDate, 50));
        assertTrue(employee.hasOvertimeFor(newCardDate));
    }

    public void testNormalPay() {
        assertEquals(400, employee.getPay());
    }
}
```
- **What it demonstrates**: JUnit's isolation model — each test method runs in its own object with its own `setUp`-built fixtures, so `testOvertime`'s extra timecard can't leak into `testNormalPay`.

```cpp
#include "testharness.h"
#include "employee.h"
#include <memory>

using namespace std;

TEST(testNormalPay,Employee)
{
    auto_ptr<Employee> employee(new Employee("Fred", 0, 10));
    LONGS_EQUALS(400, employee->getPay());
}
```
- **What it demonstrates**: CppUnitLite — the `TEST` macro subclasses, instantiates, and statically self-registers the test, compensating for C++'s lack of reflection.

## Worked Example
The refactoring-tool trap, end to end: class `A` has `getValue()` which increments field `alpha` (a side effect) and returns 12. `doSomething()` calls it once into local `v`, then adds `v` ten times in a loop. Apply the automated "remove variable" refactoring: the tool inlines the call into the loop — `total += getValue()`. Compiles fine, looks equivalent, but `alpha` goes from being incremented once to ten times. Lesson: verify what your tool checks before trusting it, and keep tests around code you refactor even with automation.

## Key Takeaways
1. Refactoring tools are only as safe as their behavior-preservation checks — sanity-test extract-method (duplicate names, base-class overrides) before trusting one.
2. If the tool doesn't preserve behavior, work as if you had no tool; that's safer.
3. xUnit's essence: tests in your own language, isolated per-method objects, suites on demand — that simplicity is why it won.
4. `setUp` exists because the runner builds one object per test method; fixtures are built fresh per test, late enough to report setup failures.
5. Use FIT/Fitnesse to make specifications executable and keep users and developers looking at the same current picture.
6. The best testing tools in the field are free; expensive UI-level capture tools rarely pay off.

## Connects To
- **Ch 2**: Supplies the harnesses (xUnit, FIT) for the "test harness" concept and the Cover and Modify workflow.
- **Ch 3**: Mock object libraries implement the mock pattern introduced there.
- **Fowler's *Refactoring***: Source of the definition this chapter holds tools accountable to.
- **Ch 8+ (Part II)**: All subsequent examples assume JUnit (Java) or CppUnitLite (C++), and state when a refactoring tool is assumed.
