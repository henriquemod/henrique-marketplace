---
name: fowler-refactoring
description: "Knowledge base from \"Refactoring: Improving the Design of Existing Code, 2nd Edition\" by Martin Fowler. Use when applying Fowler's refactorings for code smells, extract/inline mechanics, encapsulation, conditional logic, API design, or inheritance restructuring on code already covered by tests; studying the book; or referencing its concepts. Not for adding seams to untested legacy code."
---

<!-- argument-hint: [topic, refactoring name, smell, or chapter number] -->

# Refactoring: Improving the Design of Existing Code (2nd Edition)
**Author**: Martin Fowler (with Kent Beck) | **Pages**: ~480 | **Chapters**: 12 | **Generated**: 2026-08-02
**Source**: Brazilian Portuguese edition ("Refatoração"); this skill uses the canonical English terminology. Examples in JavaScript.

## How to Use This Skill

- **Without arguments** — load core frameworks below for reference
- **With a topic** — ask about `code smells`, `guard clauses`, `Extract Function`; I find and read the relevant chapter
- **With chapter** — ask for `ch10`; I load that chapter file
- **Browse** — ask "what chapters do you have?" for the index

When a topic isn't covered in Core Frameworks below, read the relevant chapter file (see Topic Index) before answering. The smell→fix table lives in [cheatsheet.md](cheatsheet.md) and ch03; all 61 refactorings are tabulated in [patterns.md](patterns.md).

---

## Core Frameworks & Mental Models

**Refactoring (the definition).** A change to internal structure that makes code easier to understand and cheaper to modify **without changing observable behavior** — applied as a series of tiny behavior-preserving steps. The code never breaks; you can stop anytime. If it was broken for days, it wasn't refactoring.

**The Two Hats (Beck).** At any moment you wear exactly one: *adding function* or *restructuring*. Swap consciously and often, never wear both.

**The rhythm.** Small step → test → commit → next. On a red bar, revert to the last green commit and redo in smaller steps — tiny steps are faster than debugging. Comfortable → bigger steps; in trouble → smaller.

**Economics, not aesthetics.** Refactoring exists to make you *faster* (Design Stamina Hypothesis: good internal design sustains delivery speed). Justify it economically; never as clean-code morality, which invites veto. Don't ask permission to refactor — how you work fast is your professional responsibility.

**When to refactor:**
- **Rule of Three** — third duplication, refactor: the abstraction is earned.
- **Preparatory** — feature hard to add? Make the change easy, then make the easy change.
- **Comprehension** — had to think hard? Move that understanding into the code now.
- **Litter-pickup** — passing bad code you understand: fix or note it (camping rule).
- **Planned/long-term** — should be rare; big efforts run via branch by abstraction, never a long-lived branch.

**When NOT to:** ugly code you never need to touch; when rewriting is genuinely cheaper (attempt the refactor first to find out); never on a red bar; not without tests (legacy code: create seams and tests first).

**Smells are triggers, not rules.** No metric beats trained intuition; a smell tells you *when to look* and indexes into the catalog of fixes. The master rule underneath Divergent Change / Shotgun Surgery / Feature Envy / Insider Trading: **put together what changes together**. The urge to write a comment is the signal to Extract Function and let the intent-revealing name replace the comment.

**Self-testing code is the precondition.** A fast automated suite where any mistake turns something red — run every few minutes, full suite daily, integrate to mainline at least daily. Tests + CI + refactoring form the triad that makes yagni/evolutionary design viable. Every new test must be seen failing once; test by risk, probe boundaries, skip trivial accessors.

**Extraction is naming.** A good name separates intent from implementation — extract even one-liners when the name says *why*. Can't think of a good name? Don't extract. Every extraction has an inverse (Inline), so nothing is permanent: the catalog's inverse pairs (Extract↔Inline, Hide Delegate↔Remove Middle Man, Parameter↔Query, Function↔Command, Pull Up↔Push Down) make every design decision a reversible dial, revisited as understanding evolves.

**Data before behavior.** Data is harder to move than functions: Encapsulate Variable/Record first, turning data reorganization into function reorganization. Then grow structures that attract behavior — parameter objects, classes, transforms, phases.

**The Chapter 1 template** (the book's arc in miniature): decompose a long function into named pieces → **Split Phase** (calculation vs presentation via an intermediate data structure) → **Replace Conditional with Polymorphism** for type variations, behind a factory. Result: new output formats and new types are both cheap.

**Key judgment calls:**
- Guard clauses for abnormal paths; if/else for equal-weight branches. Single-exit is not a rule.
- Polymorphism only when the same type-switch repeats; "polymorphism everywhere" is rejected.
- Command-query separation: value-returning functions must have no observable side effects.
- Value vs reference: must all holders see updates? Reference + repository. No? Immutable value.
- Inheritance first, delegation when it creaks; one axis of variation per hierarchy.
- Performance: refactor for clarity first, then profile and tune measured hotspots — well-factored code is easier to optimize, and 90% of code doesn't matter to performance.
- Dead code: delete it; version control remembers.

---

## Chapter Index

| # | Title | Key Frameworks |
|---|-------|----------------|
| [ch01](chapters/ch01-first-example.md) | Refactoring: A First Example | compile-test-commit rhythm, Split Phase, Replace Conditional with Polymorphism |
| [ch02](chapters/ch02-principles.md) | Principles in Refactoring | Two Hats, Rule of Three, economics, refactoring types, branch by abstraction |
| [ch03](chapters/ch03-code-smells.md) | Bad Smells in Code | all 24 smells + smell→fix table |
| [ch04](chapters/ch04-testing.md) | Building Tests | self-testing code, risk-driven testing, boundary probing |
| [ch05](chapters/ch05-catalog-intro.md) | Introducing the Catalog | catalog entry format, step-size rule |
| [ch06](chapters/ch06-first-set.md) | A First Set of Refactorings | Extract Function/Variable + inverses, Change Function Declaration, Split Phase |
| [ch07](chapters/ch07-encapsulation.md) | Encapsulation | Encapsulate Record/Collection, Extract Class, Hide Delegate |
| [ch08](chapters/ch08-moving-features.md) | Moving Features | Move Function/Field, Split Loop, Replace Loop with Pipeline |
| [ch09](chapters/ch09-organizing-data.md) | Organizing Data | Split Variable, value vs reference |
| [ch10](chapters/ch10-conditional-logic.md) | Simplifying Conditional Logic | Guard Clauses, Polymorphism, Special Case, Assertions |
| [ch11](chapters/ch11-refactoring-apis.md) | Refactoring APIs | command-query separation, Remove Flag Argument, Command objects |
| [ch12](chapters/ch12-inheritance.md) | Dealing with Inheritance | Pull Up/Push Down, Replace Subclass/Superclass with Delegate |

## Topic Index

Refactorings (61) → home chapter:
- **ch06**: Extract Function, Inline Function, Extract Variable, Inline Variable, Change Function Declaration, Encapsulate Variable, Rename Variable, Introduce Parameter Object, Combine Functions into Class, Combine Functions into Transform, Split Phase
- **ch07**: Encapsulate Record, Encapsulate Collection, Replace Primitive with Object, Replace Temp with Query, Extract Class, Inline Class, Hide Delegate, Remove Middle Man, Substitute Algorithm
- **ch08**: Move Function, Move Field, Move Statements into Function, Move Statements to Callers, Replace Inline Code with Function Call, Slide Statements, Split Loop, Replace Loop with Pipeline, Remove Dead Code
- **ch09**: Split Variable, Rename Field, Replace Derived Variable with Query, Change Reference to Value, Change Value to Reference
- **ch10**: Decompose Conditional, Consolidate Conditional Expression, Replace Nested Conditional with Guard Clauses, Replace Conditional with Polymorphism, Introduce Special Case, Introduce Assertion
- **ch11**: Separate Query from Modifier, Parameterize Function, Remove Flag Argument, Preserve Whole Object, Replace Parameter with Query, Replace Query with Parameter, Remove Setting Method, Replace Constructor with Factory Function, Replace Function with Command, Replace Command with Function
- **ch12**: Pull Up Method, Pull Up Field, Pull Up Constructor Body, Push Down Method, Push Down Field, Replace Type Code with Subclasses, Remove Subclass, Extract Superclass, Collapse Hierarchy, Replace Subclass with Delegate, Replace Superclass with Delegate

Concepts:
- **Code smells (all 24)** → ch03; smell→fix quick table → cheatsheet.md
- **Branch by abstraction / parallel change / CI** → ch02
- **Command-query separation** → ch11
- **Economics of refactoring / when (not) to refactor** → ch02
- **Guard clauses / special case / null object / assertions** → ch10
- **Inheritance vs delegation** → ch12
- **Performance and refactoring** → ch01, ch02
- **Rule of Three / yagni / two hats** → ch02
- **Self-testing code / test fixtures / boundary testing** → ch04
- **Small steps / compile-test-commit** → ch01, ch05
- **Value object vs reference object / repository** → ch09
- **Worked example (theater billing statement)** → ch01

## Supporting Files

- [glossary.md](glossary.md) — concepts and all 24 smells with definitions
- [patterns.md](patterns.md) — all 61 refactorings + process patterns, tabulated
- [cheatsheet.md](cheatsheet.md) — the rhythm, smell→fix table, decision rules

---

## Scope & Limits

This skill covers the book content only (2nd edition, JavaScript examples). For hands-on refactoring in a codebase, combine with project-specific tools and tests. For topics beyond this book (e.g., Working Effectively with Legacy Code seams, database refactoring), check related skills or ask directly.
