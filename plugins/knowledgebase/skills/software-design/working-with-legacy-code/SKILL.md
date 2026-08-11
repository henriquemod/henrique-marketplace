---
name: working-with-legacy-code
description: "Knowledge base from \"Working Effectively with Legacy Code\" by Michael C. Feathers. Use when applying Feathers's frameworks for legacy code, seams, dependency breaking, characterization tests, sprout/wrap techniques, monster methods, or getting untested code under test; studying the book; or referencing its concepts."
disable-model-invocation: true
---

<!-- argument-hint: [topic, technique name, or chapter number] -->

# Working Effectively with Legacy Code
**Author**: Michael C. Feathers | **Chapters**: 25 + appendix | **Generated**: 2026-08-09
**Examples** in Java, C++, and C.

## How to Use This Skill

- **Without arguments** — load core frameworks below for reference
- **With a topic** — ask about `seams`, `singletons`, `monster methods`; I find and read the relevant chapter
- **With chapter** — ask for `ch09`; I load that chapter file
- **Browse** — ask "what chapters do you have?" for the index

When a topic isn't covered in Core Frameworks below, read the relevant chapter file (see Topic Index) before answering. The symptom→technique table lives in [cheatsheet.md](cheatsheet.md); all 24 dependency-breaking techniques are catalogued in ch25 and tabulated in [patterns.md](patterns.md).

---

## Core Frameworks & Mental Models

**Legacy code = code without tests.** Not old code, not bad code — untested code. Code without tests is bad code no matter how well written, because you can't change it quickly and verifiably.

**The Legacy Code Dilemma**: to change code safely we need tests in place, but to put tests in place we often have to change code. Resolve it by breaking dependencies with the *most conservative* edits possible (Preserve Signatures, Lean on the Compiler), accepting that the design may get slightly worse at the incision point in exchange for testability.

**The Legacy Code Change Algorithm** — the spine of the whole book:
1. **Identify change points** (ch16, ch17 if you don't understand the code)
2. **Find test points** (ch11, ch12)
3. **Break dependencies** (ch9, ch10, ch23, ch25)
4. **Write tests** (ch13)
5. **Make changes and refactor** (ch8)

Goal per episode: ship the change *and* leave more code under test. Tested areas grow like islands rising out of the ocean.

**Edit and Pray vs. Cover and Modify.** Working carefully without feedback is not safety — it's superstition. Get the code in a "software vise" (tests) so every change gives immediate feedback.

**Seams.** A seam is a place where you can vary behavior *without editing in that place*; its **enabling point** is where you select which behavior runs. Types: **object seams** (subclass/substitute — prefer these), **link seams** (swap libraries at link time), **preprocessing seams** (C/C++ macros). Legacy work is largely the craft of finding or creating seams.

**Sensing and Separation** — the two reasons to break dependencies: *separation* to get code into a test harness at all, *sensing* to observe effects you can't otherwise see. Fake objects sense; a **mock** is a fake that asserts internally.

**Sprout and Wrap** — adding code under deadline without touching untested logic:
- **Sprout Method/Class**: write the new behavior as fresh, tested code and call it from the legacy method. Use when adding logic.
- **Wrap Method/Class**: rename the old method (or decorate the class) and wrap it with tested before/after behavior. Use when the new behavior is orthogonal to the old.
These make things better *now*; inline edits to untested code make things worse.

**Characterization Tests** — when you don't know what the code should do, write tests that document what it *does*: write a failing assertion, let the actual value tell you the truth, then keep that as the expected value. The current behavior is the spec; even bugs get preserved until deliberately fixed (someone may depend on them).

**Effect analysis**: draw an **effect sketch** (what can this change affect?) to find **interception points** — places where a test can sense the change. The best interception point is usually the change point itself. When many changes funnel through one place, that **pinch point** is a natural test boundary and often reveals a hidden class.

**Getting classes into a harness (ch9)** — the irritating-parameter/hidden-dependency toolkit: Parameterize Constructor, Extract Interface, Pass Null, Subclass and Override Method, Extract and Override Factory Method, Introduce Static Setter (for singletons).

**Monster methods (ch22)**: without tests, extract only what's safe — introduce **sensing variables**, extract chunks you understand with the lowest **coupling count** (params + return), or use **Break Out Method Object** to turn the method into a class you can test.

**Big classes (ch20)**: apply the Single-Responsibility Principle via a **feature sketch** — draw which methods use which methods/variables; clusters are the hidden responsibilities to extract.

**Safety without tests (ch23)**: Hyperaware editing · single-goal editing · **Preserve Signatures** (cut/paste, never retype) · **Lean on the Compiler** (change a declaration, let errors find every use) · pair programming.

**Unit test discipline**: a unit test runs in < 1/10 second. If it touches the database, network, or file system, it's not a unit test — and a slow suite stops being run.

**Understanding code (ch16)**: notes/sketching, listing markup, **scratch refactoring** (refactor to learn, then throw it away), delete unused code.

**Morale (ch24)**: the system is not a green field, and rewrites usually recreate the swamp. Carve out an oasis of tested code and work in it daily.

---

## Chapter Index

| # | Title | Key Frameworks |
|---|-------|----------------|
| [ch01](chapters/ch01-changing-software.md) | Changing Software | four reasons to change, behavior preservation, risk |
| [ch02](chapters/ch02-working-with-feedback.md) | Working with Feedback | Edit and Pray vs Cover and Modify, software vise, change algorithm |
| [ch03](chapters/ch03-sensing-and-separation.md) | Sensing and Separation | fake objects, mock objects |
| [ch04](chapters/ch04-the-seam-model.md) | The Seam Model | seams, enabling points, object/link/preprocessing seams |
| [ch05](chapters/ch05-tools.md) | Tools | vetting refactoring tools, xUnit, FIT/Fitnesse |
| [ch06](chapters/ch06-i-dont-have-much-time.md) | I Don't Have Much Time and I Have to Change It | Sprout Method/Class, Wrap Method/Class |
| [ch07](chapters/ch07-it-takes-forever-to-make-a-change.md) | It Takes Forever to Make a Change | lag time, dependency inversion, build firewalls |
| [ch08](chapters/ch08-how-do-i-add-a-feature.md) | How Do I Add a Feature? | TDD in legacy, programming by difference, Liskov |
| [ch09](chapters/ch09-cant-get-class-into-test-harness.md) | I Can't Get This Class into a Test Harness | Parameterize Constructor, Pass Null, singletons |
| [ch10](chapters/ch10-cant-run-method-in-test-harness.md) | I Can't Run This Method in a Test Harness | private methods, Adapt Parameter, side effects |
| [ch11](chapters/ch11-what-methods-should-i-test.md) | What Methods Should I Test? | effect sketches, reasoning forward |
| [ch12](chapters/ch12-many-changes-in-one-area.md) | I Need to Make Many Changes in One Area | interception points, pinch points |
| [ch13](chapters/ch13-dont-know-what-tests-to-write.md) | I Don't Know What Tests to Write | characterization tests |
| [ch14](chapters/ch14-dependencies-on-libraries.md) | Dependencies on Libraries Are Killing Me | thin wrappers, once dilemma |
| [ch15](chapters/ch15-application-is-all-api-calls.md) | My Application Is All API Calls | Skin and Wrap the API, responsibility-based extraction |
| [ch16](chapters/ch16-dont-understand-the-code.md) | I Don't Understand the Code Well Enough to Change It | scratch refactoring, listing markup |
| [ch17](chapters/ch17-application-has-no-structure.md) | My Application Has No Structure | system story, Naked CRC |
| [ch18](chapters/ch18-test-code-in-the-way.md) | My Test Code Is in the Way | naming conventions, test placement |
| [ch19](chapters/ch19-project-not-object-oriented.md) | My Project Is Not Object Oriented | link seams, function pointers, C strategies |
| [ch20](chapters/ch20-class-too-big.md) | This Class Is Too Big | SRP, feature sketches, extraction |
| [ch21](chapters/ch21-changing-same-code-all-over.md) | I'm Changing the Same Code All Over the Place | duplication removal, open/closed |
| [ch22](chapters/ch22-monster-method.md) | Monster Method, Can't Write Tests | sensing variables, coupling count, Break Out Method Object |
| [ch23](chapters/ch23-not-breaking-anything.md) | How Do I Know That I'm Not Breaking Anything? | Preserve Signatures, Lean on the Compiler |
| [ch24](chapters/ch24-overwhelmed.md) | We Feel Overwhelmed | morale, oases of tested code |
| [ch25](chapters/ch25-dependency-breaking-techniques.md) | Dependency-Breaking Techniques | all 24 techniques catalogued |

## Topic Index

- **API calls / third-party libraries** → ch14, ch15
- **Build times / lag time** → ch07
- **C / procedural code** → ch19
- **Characterization tests** → ch13
- **Constructors doing real work** → ch09, ch25
- **Coupling count** → ch22
- **Dependency breaking (catalog)** → ch25
- **Duplication** → ch08, ch21
- **Effect sketches / effect analysis** → ch11, ch12
- **Fake and mock objects** → ch03, ch05
- **Feature addition** → ch06, ch08
- **Feature sketches / big classes** → ch20
- **Globals and singletons** → ch09, ch19, ch25
- **Monster methods** → ch22
- **Morale / overwhelmed teams** → ch24
- **Pinch points / interception points** → ch12
- **Private and static methods** → ch10, ch25
- **Programming by difference** → ch08
- **Refactoring tools** → ch05
- **Safety without tests** → ch23
- **Scratch refactoring / understanding code** → ch16, ch17
- **Seams and enabling points** → ch04, ch19
- **Sensing and separation** → ch03
- **Sprout / Wrap** → ch06
- **TDD in legacy code** → ch08
- **Test harnesses / xUnit** → ch05, ch09, ch10
- **Test code organization** → ch18

## Supporting Files

- [glossary.md](glossary.md) — all key terms with definitions
- [patterns.md](patterns.md) — core working patterns + 24-technique table
- [cheatsheet.md](cheatsheet.md) — change algorithm, symptom→technique table, decision rules

---

## Scope & Limits

This skill covers the book content only. For refactoring mechanics see the sibling skill `fowler-refactoring`; for module-level design see `philosophy-of-software-design`. For hands-on work in a codebase, combine with project-specific tooling.
