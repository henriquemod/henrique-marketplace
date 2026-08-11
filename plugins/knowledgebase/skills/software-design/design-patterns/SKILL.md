---
name: design-patterns
description: "Knowledge base from \"Design Patterns: Elements of Reusable Object-Oriented Software\" by Gamma, Helm, Johnson, Vlissides (GoF). Use when applying the 23 GoF patterns for object creation, composition, or behavior — Factory, Singleton, Adapter, Composite, Decorator, Observer, Strategy, Command, Visitor and the rest — choosing between look-alike patterns, studying the book, or referencing its concepts."
disable-model-invocation: true
---

<!-- argument-hint: [pattern name, topic, or chapter number] -->

# Design Patterns: Elements of Reusable Object-Oriented Software
**Authors**: Erich Gamma, Richard Helm, Ralph Johnson, John Vlissides ("Gang of Four") | **Pages**: ~417 | **Chapters**: 6 | **Generated**: 2026-08-02

## How to Use This Skill

- **Without arguments** — load core frameworks for reference
- **With a pattern or topic** — ask about `observer`, `adapter vs bridge`, `undo`, or another indexed topic; I find and read the relevant chapter
- **With chapter** — ask for `ch04`; I load that specific chapter
- **Browse** — ask "what chapters do you have?" to see the full index

When you ask about a topic not covered in Core Frameworks below, I will read the relevant chapter file before answering.

---

## Core Frameworks & Mental Models

**A pattern = name + problem + solution + consequences.** Following Alexander, each pattern is "a solution to a problem in a context." The name raises design vocabulary a level of abstraction; the consequences — "often unvoiced" — are what you evaluate alternatives with. Patterns aren't linked lists (too primitive) or whole architectures (too specific): they're "descriptions of communicating objects and classes customized to solve a general design problem in a particular context."

**The two principles everything else elaborates.** (1) *Program to an interface, not an implementation* — never declare variables of concrete classes; clients stay unaware of both types and implementing classes; creational patterns exist to hide the one place concrete classes must appear. (2) *Favor object composition over class inheritance* — inheritance is white-box reuse fixed at compile time ("inheritance breaks encapsulation"); composition is black-box, run-time-configurable, and keeps classes small. Delegation makes composition as powerful as inheritance — but use it "only when it simplifies more than it complicates."

**Classify by purpose × scope (Table 1.1).** Purpose: *creational* (abstract instantiation), *structural* (compose classes/objects into larger structures), *behavioral* (distribute responsibility and communication). Scope: *class* patterns fix relationships by inheritance at compile time — only Factory Method, class Adapter, Interpreter, Template Method; everything else is an *object* pattern, changeable at run-time.

**Select by what should vary.** Each pattern lets exactly one aspect change without redesign — an algorithm (Strategy), its steps (Template Method), states (State), the fulfilling object (Chain), when/how a request runs (Command), product families (Abstract Factory), an object's implementation (Bridge), its responsibilities (Decorator), its access (Proxy), operations over a structure (Visitor). The dual diagnostic: match your pain to the eight *causes of redesign* (hard-coded classes, operation dependence, platform dependence, representation dependence, algorithmic dependence, tight coupling, subclass explosion, unmodifiable classes) — each maps to a pattern shortlist (see cheatsheet).

**Intent disambiguates look-alikes.** Structural patterns are all "a pointer plus forwarding"; behavioral ones all encapsulate variation. The distinctions that matter: Adapter converts an interface after the fact, Bridge splits interface from implementation up-front ("Adapter makes things work after they're designed; Bridge before"). Decorator adds responsibilities, Proxy controls access, Facade defines a new simpler interface, all with structure that looks similar. Strategy is chosen by the client, State switches itself. Observer distributes communication, Mediator centralizes it. Composite represents many-as-one; Decorator embellishes one.

**Creational patterns are near-interchangeable competitors.** The maze gets built five ways. Start with Factory Method ("only requires a new operation") and evolve toward Abstract Factory (family consistency), Builder (stepwise assembly, product at the end), or Prototype (run-time registration, vary objects by value — often the fewest classes) as flexibility needs emerge. Singleton is the controlled global: subclassable, lazily created, relaxable to N instances.

**Encapsulating variation is the behavioral master-move.** When an aspect changes frequently, make it an object: Strategy (algorithm), State (state-dependent behavior), Mediator (protocol), Iterator (traversal). Command reifies requests — callbacks, queues, logs, transactions, and undo (Execute/Unexecute + history list) all fall out. Visitor's decisive test: element classes stable + operations growing → Visitor; element classes growing → operations belong in the elements.

**Run-time structure ≠ compile-time structure.** A program's run-time object web "bears little resemblance" to its class hierarchy — "like trying to understand the dynamism of living ecosystems from the static taxonomy of plants and animals." Composite, Decorator, Observer, Chain build run-time structures the code won't reveal; you read such systems by knowing the patterns.

**Patterns and the lifecycle.** Software cycles through prototyping → expansion → consolidation (Foote); refactoring converges on these patterns, so "using these patterns early prevents later refactorings" — and late, they're the refactoring target. Frameworks (reusable designs with inversion of control — "you reuse the main body and write the code it calls") are where patterns pay most.

**Don't apply patterns indiscriminately.** They buy flexibility with indirection and performance; "a design pattern should only be applied when the flexibility it affords is actually needed." The Consequences sections are the evaluation tool.

---

## Chapter Index

| # | Title | Key Frameworks |
|---|-------|----------------|
| [ch01](chapters/ch01-introduction.md) | Introduction | four elements, MVC, classification, two principles, causes of redesign, how to select/use |
| [ch02](chapters/ch02-case-study-lexi.md) | A Case Study: Designing a Document Editor | Lexi, 7 problems → 8 patterns, glyphs, command history |
| [ch03](chapters/ch03-creational-patterns.md) | Creational Patterns | Abstract Factory, Builder, Factory Method, Prototype, Singleton, maze example |
| [ch04](chapters/ch04-structural-patterns.md) | Structural Patterns | Adapter, Bridge, Composite, Decorator, Facade, Flyweight, Proxy + comparisons |
| [ch05](chapters/ch05-behavioral-patterns.md) | Behavioral Patterns | Chain, Command, Interpreter, Iterator, Mediator, Memento, Observer, State, Strategy, Template Method, Visitor + comparisons |
| [ch06](chapters/ch06-conclusion.md) | Conclusion | pattern payoffs, Foote lifecycle, Alexander comparison, history |

## Topic Index

- **Abstract Factory / product families** → ch03, ch02
- **Adapter / wrapper / incompatible interfaces** → ch04
- **Adapter vs Bridge / Composite vs Decorator vs Proxy** → ch04
- **Bridge / handle-body / platform independence** → ch04, ch02
- **Builder / stepwise construction** → ch03
- **Callbacks / undo / redo / command history** → ch05, ch02
- **Chain of Responsibility / implicit receiver** → ch05
- **Command / request as object / transactions** → ch05, ch02
- **Composite / part-whole / recursive composition** → ch04, ch02
- **Composition over inheritance / white-box vs black-box** → ch01
- **Causes of redesign / designing for change** → ch01
- **Decorator / transparent enclosure / embellishment** → ch04, ch02
- **Delegation** → ch01
- **Facade / subsystem interface / layering** → ch04
- **Factory Method / virtual constructor / parallel hierarchies** → ch03
- **Flyweight / intrinsic-extrinsic state / sharing** → ch04
- **Frameworks / toolkits / inversion of control** → ch01, ch06
- **Interpreter / grammars / ASTs** → ch05
- **Iterator / traversal / cursor** → ch05, ch02
- **Lexi / document editor case study** → ch02
- **Mediator / colleague coordination** → ch05
- **Mediator vs Observer / decoupling senders and receivers** → ch05
- **Memento / snapshots / narrow-wide interfaces** → ch05
- **MVC (Model/View/Controller)** → ch01
- **Observer / publish-subscribe / change notification** → ch05, ch01
- **Pattern selection / how to use a pattern** → ch01
- **Program to an interface** → ch01
- **Prototype / clone / dynamic products** → ch03
- **Proxy / remote, virtual, protection / smart reference** → ch04
- **Refactoring / lifecycle phases** → ch06
- **Singleton / sole instance** → ch03
- **State / objects for states / state machines** → ch05
- **Strategy / interchangeable algorithms / policy** → ch05, ch02
- **Strategy vs State vs Template Method** → ch05
- **Template Method / hooks / Hollywood principle** → ch05
- **Visitor / double dispatch / operations over structures** → ch05, ch02

## Supporting Files

- [glossary.md](glossary.md) — all key terms with definitions
- [patterns.md](patterns.md) — all 23 patterns: when/how/trade-offs
- [cheatsheet.md](cheatsheet.md) — selection tables, look-alike decision rules, tells & smells

---

## Scope & Limits

This skill covers the book content only (1st edition, 1994; examples in C++/Smalltalk). For hands-on implementation in your codebase, combine with project-specific tools. For refactoring mechanics toward patterns, see fowler-refactoring; for module/complexity theory, see philosophy-of-software-design.
