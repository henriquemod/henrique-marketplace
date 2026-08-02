# Chapter 13: Comments Should Describe Things that Aren't Obvious from the Code

## Core Idea
The guiding principle for comments is that **comments should describe things that aren't obvious from the code** — and good comments do this by working at a *different* level of detail than the code: lower (precision) or higher (intuition), never the same.

## Frameworks Introduced
- **The four comment categories**: interface, data structure member, implementation comment, cross-module comment.
  - When to use: deciding conventions — what you will comment and in what format (follow Javadoc/Doxygen/godoc where they exist).
  - How: (1) **Interface comment** — precedes a class/method declaration; defines the abstraction: overall behavior, each argument and return value, side effects, exceptions, preconditions. (2) **Data structure member** — comment on every instance/static variable. (3) **Implementation comment** — inside a method, explains what/why. (4) **Cross-module comment** — documents dependencies crossing module boundaries. The first two matter most: comment every class, every method, every class variable; it's easier to comment everything than to agonize over whether each one is needed.
  - Why it works / failure mode: categories tell you *what* to write so you don't default to writing nothing. Fails when interface and implementation comments blur — users then get exposed to internals, and the blur itself signals a shallow class.
- **Precision vs intuition (lower-level vs higher-level comments)**: comments augment code at a different level of detail.
  - When to use: lower-level for declarations (variables, arguments, return values); higher-level for code inside methods and for the abstraction sentence of interface comments.
  - How: lower-level comments answer — units? boundary conditions inclusive or exclusive? meaning of null? who frees/closes the resource? invariants? Higher-level comments answer — what is this code *trying* to do? what is the simplest statement that explains everything in it? what matters most about it?
  - Why it works / failure mode: same-level comments merely repeat the code. Failure mode: a "higher-level" comment that partially duplicates conditions from the code while still not stating the intent (the readRpc LOADING example).
- **The obviousness test**: after writing a comment, ask "could someone who has never seen the code write this comment just by looking at the code next to it?" If yes, the comment adds nothing.
- **designNotes file**: a central file for cross-module design decisions, split into labeled topic sections; each related code site carries a short pointer comment (`// See "Zombies" in designNotes.`).
  - When to use: cross-module decisions with no obvious central code location.
  - How: one copy of the documentation in the file; short references at every dependent site. Trade-off: easy to find, but distance from the code makes it harder to keep current.

## Key Concepts
- **Interface comment**: comment block preceding a module's declaration that defines its abstraction — what a caller needs, nothing about internals.
- **Implementation comment**: comment inside a method describing what a block of code does and why — not how.
- **Cross-module comment**: documentation of a design decision affecting multiple classes (e.g. a network protocol's sender and receiver).
- **Side effect**: any consequence of a method affecting future system behavior that is not part of the result; must appear in the interface comment.
- **Precondition**: a condition the caller must satisfy first (e.g. list sorted before binary search); minimize them, document the rest.
- **Nouns, not verbs**: document what a variable *represents*, not how code manipulates it.
- **Different-words rule**: use words in the comment different from those in the entity's name, adding meaning rather than restating it.
- **"How we get here" comment**: explains the conditions under which code executes — especially valuable for rarely-invoked paths.
- **Obvious (defined)**: from the perspective of a first-time reader — if a reviewer says it's not obvious, it's not obvious; don't argue, clarify.

## Mental Models
- Think of an interface comment as **the abstraction itself in prose**: a developer must be able to use a module reading only its externally visible declarations plus comments.
- Use the **level-shift check** on every comment: if it sits at the same level of detail as the adjacent code, it will repeat the code — push it down (precision) or up (intuition).
- Think of a good higher-level comment as a **conceptual framework** ("append to an existing RPC") that lets readers derive the details and judge whether the code is complete.
- When documenting a variable, ask **what missing facts a reader would otherwise mine from all uses of the variable** — units, boundaries, null meaning, ownership, invariants, and what an *absent* entry means.

## Anti-patterns
- **Red Flag: Comment Repeats Code**: if the information in a comment is already obvious from the code next to it, the comment isn't helpful; one example is a comment using the same words that make up the name of the thing it describes.
- **Red Flag: Implementation Documentation Contaminates Interface**: interface documentation describes implementation details that aren't needed to use the thing being documented — one of the most common interface-comment errors.
- **One-comment-per-line commenting**: comments at the code's own granularity (the ptr_copy example) carry near-zero information.
- **Vague variable comments**: "Current offset in resp Buffer" — what is "current"? Precision comments must eliminate such gaps.
- **Verb-style variable docs**: narrating every toggle site (receivedValidHeartbeat) instead of stating what true means.
- **Documenting the obvious**: "include IndexLookup.h", "by providing all necessary information" — content-free filler.

## Worked Example
The IndexLookup class (distributed storage: tables, indexes, range queries via `getNext()`). Original class comment leaked implementation: RPC names (LookupIndexKeys, IndexedRead), private config constants, plus obvious filler. Improved comment: "used by client applications to make range queries using indexes; each instance represents a single range query," then how getNext/getKey/getValue work together — no RPCs, no crashes (invisible to users since recovery is automatic). The five-question quiz on what belongs in it: message format — no; comparison function (int/float/string?) — yes, users need it; server index data structure — no; concurrent requests — possibly, as high-level performance info; crash handling — no, unless crashes were visible to callers. Same lesson at method level: `isReady()`'s comment described its DCFT rule-based implementation; the fix states what ready means (next getNext won't block) and the non-obvious contract that isReady must be invoked for the read to make progress.

## Key Takeaways
1. Adopt commenting conventions first (use Javadoc/Doxygen/godoc where available); conventions ensure consistency and ensure comments actually get written.
2. Comment every class, every method, every class variable — deciding case-by-case costs more than commenting all.
3. Apply the obviousness test to kill comments that repeat code; use different words than the name.
4. Lower-level comments add precision to declarations: units, boundaries, null semantics, ownership, invariants; think nouns, not verbs.
5. Higher-level comments add intuition inside methods: overall intent, and "how we get here."
6. Keep interface comments free of implementation; if you can't, the class or method is shallow — the comment is diagnosing your design (Ch15).
7. Put cross-module decisions in an obvious central place (e.g. the Status enum's "if you add a value, update these 7 places" list) or in a designNotes file with pointer comments.

## Connects To
- **Ch4**: interface comments are how you document the abstraction of a deep module.
- **Ch10**: the Buffer::copy comment shows range errors defined out of existence.
- **Ch12**: supplies the "how" behind Ch12's argument that comments enable abstraction.
- **Ch14**: precise names shrink what comments must say (numLinesWithLength vs lineWidths).
- **Ch15**: hard-to-write interface comments expose shallow designs; **Ch16**: avoiding duplication (bug-tracker references) and keeping docs updatable.
- External: Doxygen/Javadoc/godoc conventions; design-by-contract (preconditions, side effects, exceptions as part of the documented interface).
