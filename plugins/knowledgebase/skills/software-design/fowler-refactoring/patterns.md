# Patterns — The Refactoring Catalog (2nd ed.)

All 61 refactorings, grouped by home chapter. Full mechanics, caveats, and worked examples live in each chapter file. Inverse pairs marked ⇄.

## Process patterns (Ch 2, 4)

- **Preparatory refactoring** — before a feature/bugfix, reshape code so the change becomes easy, then make the easy change.
- **Comprehension refactoring** — when you must think hard to understand code, move that understanding into the code (rename, split).
- **Litter-pickup refactoring** — fix needlessly bad code you pass; if not quick, note it and return after the current task.
- **Long-term refactoring / Branch by abstraction** — weeks-scale change via an abstraction fronting old and new; everyone nudges, build never breaks.
- **Parallel change (expand-contract)** — add new, write both, migrate readers, remove old; every step deployable.
- **Bug-report-first test** — expose every bug with a failing unit test before fixing it.
- **90% performance approach** — write clear code; profile; optimize only measured hotspots in tested small steps.

## Ch 6 — A First Set of Refactorings

| Refactoring | Use when | Core mechanic |
|---|---|---|
| Extract Function ⇄ Inline Function | fragment takes effort to understand; name by intent | new named fn; read-only locals→params, one mutated local→return |
| Inline Function | body as clear as name; over-delegation | replace each call with body, test, delete |
| Extract Variable ⇄ Inline Variable | unreadable sub-expression | `const` named for meaning, substitute occurrences |
| Inline Variable | name adds nothing / blocks refactoring | substitute expression at each use, delete |
| Change Function Declaration | wrong name or parameters | simple: edit+update callers; hard: extract-new, inline-old per caller |
| Encapsulate Variable | widely used mutable data must move/change | getter/setter, migrate refs, restrict raw visibility |
| Rename Variable | name lags understanding | change all refs (encapsulate first if widespread) |
| Introduce Parameter Object | same data clump across signatures | value-object class, add param, migrate elements |
| Combine Functions into Class | function group over shared updatable data | Encapsulate Record + Move Function each in |
| Combine Functions into Transform | repeated derivations over read-only data | deep-copy enrich fn adding derived fields |
| Split Phase | one block, two sequential concerns | extract phase 2, intermediate data structure, migrate field by field |

## Ch 7 — Encapsulation

| Refactoring | Use when | Core mechanic |
|---|---|---|
| Encapsulate Record | mutable record used widely | Encapsulate Variable → wrapper class → migrate accessors |
| Encapsulate Collection | getter leaks mutable collection | add/remove methods; getter returns copy or read-only proxy |
| Replace Primitive with Object | simple value accumulates behavior | value class with toString; accessors wrap/unwrap |
| Replace Temp with Query | compute-once temp blocks extraction | prove const → extract getter → Inline Variable |
| Extract Class ⇄ Inline Class | class too large; data+methods clump | new linked class, Move Field/Function one at a time |
| Inline Class | class no longer earns its keep | delegate publics, redirect callers, move all, delete |
| Hide Delegate ⇄ Remove Middle Man | clients coupled to delegate chains | forwarding method per feature, hide accessor |
| Remove Middle Man | server is mostly forwarding | expose delegate getter, chain calls, delete forwarders |
| Substitute Algorithm | clearer whole replacement exists | isolate as one fn, pin with tests, swap, compare |

## Ch 8 — Moving Features

| Refactoring | Use when | Core mechanic |
|---|---|---|
| Move Function | references another context more than its own | copy, adapt, delegate from original, optionally inline |
| Move Field | data belongs with another record | encapsulate, target field+accessors, redirect, remove |
| Move Statements into Function ⇄ Move Statements to Callers | same statements at every call site | extract statements+call, convert callers, inline |
| Move Statements to Callers | shared behavior must vary per site | extract what stays, inline original at callers |
| Replace Inline Code with Function Call | inline code duplicates existing fn | replace with call — only if the name fits the site |
| Slide Statements | related lines interleaved with unrelated | interference-check, move fragment, test |
| Split Loop | one loop does two jobs | copy loop, strip each copy to one job, extract each |
| Replace Loop with Pipeline | loop is filter/map/reduce in disguise | migrate behaviors top-down into chained ops |
| Remove Dead Code | code never executed | check refs, delete; version control is the backup |

## Ch 9 — Organizing Data

| Refactoring | Use when | Core mechanic |
|---|---|---|
| Split Variable | one variable, two purposes (not accumulators) | one `const` per responsibility, migrate per assignment |
| Rename Field | field name lags understanding | Encapsulate Record, rename inside, migrate accessors |
| Replace Derived Variable with Query | stored value computable from mutating sources | write query, assert equality, swap reads, delete |
| Change Reference to Value ⇄ Change Value to Reference | inner object should be a copyable value | make immutable, replace whole on update, add equality |
| Change Value to Reference | shared-entity copies drift out of sync | repository keyed by ID; constructors look up, not `new` |

## Ch 10 — Simplifying Conditional Logic

| Refactoring | Use when | Core mechanic |
|---|---|---|
| Decompose Conditional | condition/branches obscure why | Extract Function on condition and each branch |
| Consolidate Conditional Expression | different checks, same result, one concept | combine with and/or, extract result |
| Replace Nested Conditional with Guard Clauses | one normal path, several abnormal | outermost condition → check-and-return, repeat inward |
| Replace Conditional with Polymorphism | same type-switch repeated across functions | classes + factory; move each branch to a subclass override |
| Introduce Special Case | many callers null/sentinel-check identically | special object carrying common responses; migrate sites one at a time |
| Introduce Assertion | code silently assumes an invariant | assert where the bad value would enter — programmer errors only |

## Ch 11 — Refactoring APIs

| Refactoring | Use when | Core mechanic |
|---|---|---|
| Separate Query from Modifier | value return + observable side effect | copy as pure query; callers call query then modifier |
| Parameterize Function | siblings differ only in literals | literals become parameters, fold siblings in |
| Remove Flag Argument | callers pass literal flags | explicit intention-named function per behavior |
| Preserve Whole Object | values unpacked just to pass on | new fn takes record, delegates, migrate, inline |
| Replace Parameter with Query ⇄ Replace Query with Parameter | callee can easily derive the value | replace body refs with query, drop param |
| Replace Query with Parameter | body must decouple from a reference | Extract Variable + Extract Function, inline old |
| Remove Setting Method | field is construction-only | set in constructor, replace setter calls, delete |
| Replace Constructor with Factory Function | constructor limits hurt callers | factory delegates to constructor, migrate, hide |
| Replace Function with Command ⇄ Replace Command with Function | monster fn needs field-based decomposition, undo, hooks | class + execute; args→fields, locals→fields, extract freely |
| Replace Command with Function | command's power unused | inline helpers, params onto execute, collapse to fn |

## Ch 12 — Dealing with Inheritance

| Refactoring | Use when | Core mechanic |
|---|---|---|
| Pull Up Method ⇄ Push Down Method | identical sibling methods | unify bodies, copy to superclass, delete below |
| Pull Up Field ⇄ Push Down Field | duplicated sibling fields | rename to match, declare above, delete below |
| Pull Up Constructor Body | common constructor statements | slide common code after super(), move into super |
| Push Down Method / Field | feature matters to one subclass | copy to needing subclasses, remove above |
| Replace Type Code with Subclasses ⇄ Remove Subclass | type code drives conditionals or type-specific members | self-encapsulate code, subclass per value via factory |
| Remove Subclass | subclass below comprehension cost | factory + encapsulated type tests, fold into a field |
| Extract Superclass ⇄ Collapse Hierarchy | two classes share behavior | empty parent, pull up constructor/methods/fields |
| Collapse Hierarchy | parent and child barely differ | pull up/push down all, delete one, keep better name |
| Replace Subclass with Delegate | second variation axis or runtime category change | delegate class + host back-reference, guarded dispatch |
| Replace Superclass with Delegate | superclass doesn't truly apply | field holding instance + forwarding methods, cut extends |
