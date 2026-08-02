# knowledgebase

Book skills for design and software craft. Each skill is one book: core frameworks in `SKILL.md`, plus chapter files, glossary, patterns, and a cheatsheet.

Invoke a skill by name (e.g. `/design-of-everyday-things`) or ask for a topic/chapter it indexes. These skills teach and diagnose; they do not replace project-specific tools, tests, or domain docs.

## Quick chooser

| Skill | Reach for it when… | Skip it when… |
| --- | --- | --- |
| [design-of-everyday-things](#design-of-everyday-things) | Usability, interaction design, human error, discoverability | Pure code structure with no user-facing behavior |
| [fowler-refactoring](#fowler-refactoring) | Code smells, safe structural edits, smell→fix mechanics | Greenfield architecture, UX critique, or a rewrite you already chose |
| [philosophy-of-software-design](#philosophy-of-software-design) | Module boundaries, complexity, interfaces, comments/naming strategy | Step-by-step refactoring moves (use Fowler) or product UX (use Norman) |

---

## Books

### design-of-everyday-things

**Book:** *The Design of Everyday Things* (Revised & Expanded) — Don Norman  
**Skill:** [skills/design-of-everyday-things](./skills/design-of-everyday-things/SKILL.md)

**About.** Why people fail with doors, stoves, and software — and why the fault is usually the design. Covers affordances, signifiers, mappings, feedback, conceptual models, gulfs of execution/evaluation, constraints, and human error as a design problem.

**Consult when**
- A UI, flow, or product behavior confuses users (or you)
- You need language for discoverability, feedback, modes, or error recovery
- You are diagnosing slips vs mistakes, or designing forcing functions
- You want a human-centered lens before implementing a feature

**Skip when**
- The question is about code structure, APIs, or refactoring mechanics
- You need visual brand polish without interaction problems
- The topic is outside Norman's interaction model (infra, algorithms, org process)

---

### fowler-refactoring

**Book:** *Refactoring: Improving the Design of Existing Code* (2nd ed.) — Martin Fowler (with Kent Beck)  
**Skill:** [skills/fowler-refactoring](./skills/fowler-refactoring/SKILL.md)

**About.** How to change internal structure without changing observable behavior. Smells, the two hats, small-step rhythm, and a catalog of 61 refactorings (extract/inline, move, encapsulate, simplify conditionals, reshape APIs, inheritance).

**Consult when**
- You smell duplication, long functions, feature envy, shotgun surgery, etc.
- You need the named move (e.g. Extract Function, Replace Conditional with Polymorphism)
- You are preparing code for a feature and want the change to be cheap
- You need rules for when to refactor vs leave it alone

**Skip when**
- There are no tests and you are not ready to add seams first
- The right answer is a rewrite, not behavior-preserving edits
- You want module-depth / complexity strategy (use Ousterhout) rather than a mechanic
- The problem is UX or product interaction (use Norman)

---

### philosophy-of-software-design

**Book:** *A Philosophy of Software Design* — John Ousterhout  
**Skill:** [skills/philosophy-of-software-design](./skills/philosophy-of-software-design/SKILL.md)

**About.** Complexity as the main enemy of software: change amplification, cognitive load, unknown unknowns. Deep vs shallow modules, information hiding, pulling complexity downward, defining errors out of existence, comments that capture design intent, strategic vs tactical programming.

**Consult when**
- APIs or module boundaries feel shallow, leaky, or hard to explain
- You are choosing where complexity should live (interface vs implementation)
- Comments, naming, or "is this obvious?" debates need a sharper rule
- You want a strategic design critique, not a catalog of micro-moves

**Skip when**
- You need a specific refactoring recipe (use Fowler)
- You are judging user-facing interaction design (use Norman)
- The issue is performance tuning without a design question (measure first; this book is secondary)

---

## Adding a book later

For each new skill, add one row to **Quick chooser** and one `###` section under **Books** with the same four fields: book/author, about, consult when, skip when. Keep the chooser scannable; put nuance in the book section.
