---
name: philosophy-of-software-design
description: "Knowledge base from \"A Philosophy of Software Design\" by John Ousterhout. Use when applying Ousterhout's frameworks for complexity, deep modules, information hiding, error handling, comments, naming, or strategic programming; studying the book; or referencing its concepts."
disable-model-invocation: true
---

<!-- argument-hint: [topic, framework name, or chapter number] -->

# A Philosophy of Software Design
**Author**: John Ousterhout | **Pages**: ~188 | **Chapters**: 21 | **Generated**: 2026-08-02

## How to Use This Skill

- **Without arguments** — load core frameworks for reference
- **With a topic** — ask about `deep modules`, `error handling`, `comments`, or another indexed topic; I find and read the relevant chapter
- **With chapter** — ask for `ch10`; I load that specific chapter
- **Browse** — ask "what chapters do you have?" to see the full index

When you ask about a topic not covered in Core Frameworks below, I will read the relevant chapter file before answering.

---

## Core Frameworks & Mental Models

**Complexity is the enemy.** Complexity is anything about a system's structure that makes it hard to understand and modify. Its three symptoms: **change amplification** (one change touches many places), **cognitive load** (too much to know), and **unknown unknowns** (the worst — you can't tell what to change). Its two root causes: **dependencies** and **obscurity**. Complexity is incremental — it accumulates from small choices, so sweat the small stuff; zero tolerance. Weight complexity by touch frequency: isolating it where no one goes is nearly as good as eliminating it.

**Strategic over tactical programming.** Working code isn't enough. Tactical programming (just make it work) permanently degrades velocity; the **tactical tornado** looks like a hero while others pay. Invest **10–20% of dev time** in design, continually — proactive (try alternatives, anticipate change) and reactive (fix design mistakes, never patch around them). Payback arrives within months and compounds.

**Modules should be deep.** A module = interface + implementation. Depth = functionality per unit of interface. Prefer a few deep modules over many shallow ones (**classitis** is the disease of small-class dogma). The interface includes informal parts (behavior, constraints) that only comments can capture. It's more important for a module to have a simple interface than a simple implementation. Make the common case simplest: defaults for the usual path, escape hatches for the rare one.

**Information hiding is how modules get deep.** Each module encapsulates knowledge — design decisions invisible in its interface. **Information leakage** (same knowledge in multiple modules) and **temporal decomposition** (structure follows execution order, not knowledge) are the classic failures. Ask: "How can I reorganize so this knowledge lives in exactly one class?"

**General-purpose modules are deeper.** Build **somewhat general-purpose**: implement today's needs, but design the interface for a class of problems. Separate general mechanism from special-purpose use; push specialization upward, never down into the mechanism.

**Different layer, different abstraction.** If adjacent layers repeat the same abstraction (pass-through methods, most decorators, same signatures), an element is adding interface without functionality. Every design element must eliminate more complexity than it introduces.

**Pull complexity downward.** When complexity is unavoidable and belongs to the module's function, absorb it in the implementation rather than exporting exceptions or configuration parameters. Most modules have more users than developers — the implementer should suffer so users don't.

**Define errors out of existence.** Exceptions are interface; more exceptions = shallower module. In order of preference: redefine semantics so the error is normal → mask at low level → aggregate many sites into one handler → just crash on rare unrecoverables → only then expose to callers (and do expose what robustness genuinely needs).

**Design it twice.** For every major decision, sketch 2–3 radically different alternatives and compare — rank interfaces by caller ease first. Your first idea on a hard problem is rarely your best.

**Comments describe what code cannot.** Good comments capture the designer's mind: precision below the declaration level (units, bounds, ownership), intuition above the code level — never a restatement at the same level. Write comments **first**: they are the canary in the coal mine — a module that's hard to describe is badly designed. Document cross-module decisions once, centrally, with pointer comments.

**Names create images.** Precise, consistent, 2–3 words. A vague name is a design smell; an impossible-to-pick name means the entity itself needs redesign.

**Code should be obvious — to the reader.** Software is read far more than written; design for ease of reading. If a reviewer says it's not obvious, it's not. Consistency gives cognitive leverage: follow existing conventions ("when in Rome"); change one only if the new way is worth updating *every* old use.

**Stay strategic under change and pressure.** When modifying code, leave the system as if the change had been designed in from the start. Evaluate every trend (TDD, patterns, agile, inheritance) against one test: does it reduce complexity? Increments of development should be abstractions, not features. Simpler code tends to be faster; design around the critical path and measure before modifying.

---

## Chapter Index

| # | Title | Key Frameworks |
|---|-------|----------------|
| [ch01](chapters/ch01-introduction.md) | Introduction | fighting complexity, incremental design, red flags |
| [ch02](chapters/ch02-nature-of-complexity.md) | The Nature of Complexity | 3 symptoms, dependencies & obscurity |
| [ch03](chapters/ch03-working-code-isnt-enough.md) | Working Code Isn't Enough | tactical vs strategic, 10–20% rule, tactical tornado |
| [ch04](chapters/ch04-modules-should-be-deep.md) | Modules Should Be Deep | deep/shallow modules, classitis, common case |
| [ch05](chapters/ch05-information-hiding.md) | Information Hiding (and Leakage) | leakage, temporal decomposition, overexposure |
| [ch06](chapters/ch06-general-purpose-modules.md) | General-Purpose Modules are Deeper | somewhat general-purpose, 3 balance questions |
| [ch07](chapters/ch07-different-layer-different-abstraction.md) | Different Layer, Different Abstraction | pass-through methods, decorators, context object |
| [ch08](chapters/ch08-pull-complexity-downwards.md) | Pull Complexity Downwards | config-parameter test, 3-condition gate |
| [ch09](chapters/ch09-better-together-or-apart.md) | Better Together Or Better Apart? | split/join criteria, conjoined methods |
| [ch10](chapters/ch10-define-errors-out-of-existence.md) | Define Errors Out Of Existence | masking, aggregation, just crash |
| [ch11](chapters/ch11-design-it-twice.md) | Design it Twice | radical alternatives, caller-ease ranking |
| [ch12](chapters/ch12-why-write-comments.md) | Why Write Comments? The Four Excuses | four excuses rebutted |
| [ch13](chapters/ch13-comments-describe-nonobvious.md) | Comments Should Describe Things that Aren't Obvious | 4 comment categories, precision vs intuition |
| [ch14](chapters/ch14-choosing-names.md) | Choosing Names | precision, consistency, name-as-image |
| [ch15](chapters/ch15-write-comments-first.md) | Write The Comments First | comments-first workflow, depth gauge |
| [ch16](chapters/ch16-modifying-existing-code.md) | Modifying Existing Code | stay strategic, comment proximity |
| [ch17](chapters/ch17-consistency.md) | Consistency | when in Rome, enforcement, two-question test |
| [ch18](chapters/ch18-code-should-be-obvious.md) | Code Should be Obvious | reader-judged obviousness, ease of reading |
| [ch19](chapters/ch19-software-trends.md) | Software Trends | complexity litmus test, TDD critique, inheritance |
| [ch20](chapters/ch20-designing-for-performance.md) | Designing for Performance | critical path, measure first, natural efficiency |
| [ch21](chapters/ch21-conclusion.md) | Conclusion | investment mindset recap |

## Topic Index

- **Abstraction** → ch04, ch07
- **Agile / increments** → ch19
- **Comments** → ch12, ch13, ch15, ch16
- **Complexity (symptoms, causes)** → ch02
- **Config parameters** → ch08
- **Consistency / conventions** → ch17
- **Context objects / pass-through variables** → ch07
- **Decorators / wrappers** → ch07
- **Deep vs shallow modules** → ch04
- **Design process / alternatives** → ch11
- **Errors / exceptions** → ch10
- **Event-driven code** → ch18
- **General vs special-purpose** → ch06, ch09
- **Information hiding / leakage** → ch05
- **Inheritance / OOP** → ch19
- **Layers** → ch07
- **Method length / splitting** → ch09
- **Modifying / refactoring code** → ch16
- **Naming** → ch14
- **Obvious code / readability** → ch18
- **Performance** → ch20
- **Red flags (all 14)** → cheatsheet.md
- **Splitting & joining modules** → ch09
- **Tactical vs strategic** → ch03, ch16
- **Testing / TDD** → ch19

## Supporting Files

- [glossary.md](glossary.md) — all key terms with definitions
- [patterns.md](patterns.md) — all techniques and design patterns
- [cheatsheet.md](cheatsheet.md) — decision rules, error-handling tree, 14 red flags

---

## Scope & Limits

This skill covers the book content only (2018 edition, 21 chapters). For hands-on implementation in your codebase, combine with project-specific tools. For refactoring mechanics, see the fowler-refactoring skill; for topics beyond this book, ask the agent directly.
