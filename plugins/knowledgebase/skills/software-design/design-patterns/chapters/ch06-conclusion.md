# Chapter 6: Conclusion

## Core Idea
"Cataloging design patterns is important. It gives us standard names and definitions for the techniques we use." The book's lasting contribution isn't new algorithms — it documents existing designs so they can be studied, criticized, and improved. The chapter states what patterns do for you, where they came from, and how they relate to Christopher Alexander's pattern languages.

## Frameworks Introduced
- **What to expect from design patterns** — four payoffs:
  1. *A common design vocabulary* — expert knowledge is organized in "larger conceptual structures," not syntax; patterns let you design and discuss "at a higher level of abstraction." "You'll find yourself saying things like, 'Let's use an Observer here.'"
  2. *A documentation and learning aid* — most large OO systems use these patterns; convoluted inheritance and hard-to-follow control flow usually mean the reader doesn't know the patterns yet. Naming a pattern beats reverse-engineering the design; describing a system by its patterns is compressed documentation.
  3. *An adjunct to existing methods* — design methods capture notation and rules but not expert experience; patterns supply the missing "why" of a design, and are "especially useful in turning an analysis model into an implementation model" (a reusable design contains objects that aren't in the analysis model).
  4. *A target for refactoring* — patterns capture many structures that result from refactoring; "using these patterns early in the life of a design prevents later refactorings," and applied late, they show you how to reorganize.
- **Foote's software lifecycle phases** — *prototyping* (rapid growth, class hierarchies mirroring the problem domain, white-box reuse by inheritance) → *expansionary* (new requirements pile on classes and operations until the software is "too inflexible and arthritic for further change") → *consolidating* (refactoring: tearing classes into general- and special-purpose components, replacing inheritance with composition — black-box reuse replaces white-box; frameworks emerge here). The cycle of expansion and consolidation is unavoidable; good design is being robust to the changes that prompt it.
- **Alexander comparison** — shared: patterns observed from existing systems, templates, natural language, examples, rationales. Different: buildings have millennia of classics, software few; Alexander orders pattern application, GoF doesn't; his patterns emphasize problems, GoF's detail solutions; he claims patterns *generate* complete buildings — GoF explicitly doesn't claim their catalog generates programs, or even that it forms a pattern language ("our catalog is just a collection of related patterns").
- **The invitation** — use patterns and develop your vocabulary; be a critical consumer ("patterns move design decisions out of the realm of vague intuition… easier to see what is wrong with them and to argue with them"); find and write down your own patterns — "finding relevant patterns is nearly impossible if you don't have practical experience."

## Key Concepts
- **Original pattern names**: "Wrapper" → Decorator, "Glue" → Facade, "Solitaire" → Singleton, "Walker" → Visitor — the catalog began in Erich Gamma's Ph.D. thesis and stabilized by end of 1992.
- **Why "design" patterns**: they address the analysis-to-implementation gap — the transition "is anything but smooth," and flexible designs contain objects the analysis model never had.
- **Pattern community**: Alexander's *A Pattern Language*, Coplien's C++ idioms, Beck's Smalltalk patterns, the first PLoP conference (1994) — the book situates itself as "only a start."

## Mental Models
- Patterns are a *shared compression codec* for design: name it and the whole structure, trade-offs included, transfers.
- Read messy inheritance-heavy code as pattern-illiterate reading, not (necessarily) bad code: learn the patterns, and the system's flow snaps into focus.
- Treat every consolidation phase as pattern-application time: the structures refactoring converges on are largely this catalog.

## Anti-patterns
- **Expecting patterns to generate the design** — GoF explicitly rejects Alexander-style generativity for software; patterns inform judgment, they don't replace it.
- **Treating the catalog as complete or settled** — the authors demand criticism and expect the catalog to grow; patterns are explicit precisely so they can be argued with.

## Key Takeaways
1. The vocabulary payoff alone justifies the catalog — teams that share pattern names design at a higher level.
2. Patterns pull double duty across the lifecycle: early, they prevent refactorings; late, they are the target refactorings aim at.
3. Expansion → consolidation is unavoidable; patterns are how consolidation knows where to go (inheritance → composition, white-box → black-box).
4. The catalog is a collection, not a pattern language — apply patterns with judgment, in any order, where the flexibility is actually needed.

## Connects To
- **Ch 1**: closes the loop on "how to select/use a pattern" — with experience, selection becomes vocabulary-driven.
- **Fowler's Refactoring**: the "target for refactoring" idea became Fowler's book; composing methods toward patterns is its core move.
- **Alexander, *A Pattern Language***: the intellectual ancestor, and the closing quote — patterns "overlap in the same physical space… and through this density, it becomes profound."
