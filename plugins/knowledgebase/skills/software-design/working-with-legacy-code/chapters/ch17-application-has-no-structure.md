# Chapter 17: My Application Has No Structure

## Core Idea
Architecture degrades when a team stops being aware of it — so the cure is not an architect's document but practices that keep architectural concerns alive in everyone's head: telling the story of the system, Naked CRC, and scrutinizing whether conversation concepts match code concepts.

## Frameworks Introduced
- **Telling the Story of the System**: A two-person exercise where one asks "What is the architecture of the system?" and the other must answer using only a few concepts.
  - When to use: Regularly on a team, to share a common view; also when choosing between two ways of implementing a change.
  - How: (1) Explain the architecture as if the listener knows nothing, in only a few sentences and two-or-three concepts. (2) Accept that the simple telling feels like lying — you're abstracting away detail. (3) Add the next most important things in successive passes until everything essential is said. (4) List the simplifications explicitly; each is a candidate question ("why does the gateway get rule sets from two places — wouldn't one be simpler?"). (5) Retell it often, in different ways, trading off which concepts matter most.
- **Naked CRC**: CRC cards without writing — blank index cards laid down, moved, and pointed at to describe instances and interactions.
  - When to use: Explaining an architecture or an involved runtime scenario in a way that's vivid and memorable.
  - How: Lay down a blank card per object as you narrate; place, overlap, and gesture between cards to show creation, containment, and message flow. Only two guidelines: (1) Cards represent instances, not classes. (2) Overlap cards to show a collection of them.
- **Conversation Scrutiny**: Listen to how the team talks about the design and check whether those concepts exist in the code.
  - When to use: Any design discussion on legacy code — especially when someone starts writing policy-like logic inline.
  - How: When conversation keeps naming a concept (e.g., "a locking policy") that has no class, ask why not make it one (`LockingPolicy` with intention-revealing method names instead of count-bumping in arrays). Weak overlap between talk and code means either the code hasn't been allowed to adapt to the team's understanding, or the team needs to understand it differently.

## Key Concepts
- **Hack points**: The recently-hacked areas of a sprawling system where people add features simply because those are the parts they know.
- **Architecture awareness**: The team-wide shared big picture; when only 3 of 20 people have it, the other 17 make unfamiliarity-driven mistakes.
- **Lie of omission**: A simplification in the system story that glosses over real behavior; good changes make the story less of a lie, bad ones add new lies.
- **CRC**: Class, Responsibility, and Collaborations — Ward Cunningham and Kent Beck's index-card design technique that Naked CRC descends from.
- **System story**: The briefest true-enough narrative of how the system works; serves as a roadmap for where features belong.
- **Design is never "over"**: Once a team feels design has ended, new code lands in poor places and classes bloat because no one feels entitled to introduce abstraction.

## Mental Models
- Use the system story as a change compass: when choosing between two implementations, prefer the one that keeps the brief story substantially true.
- Think of forced brevity as abstraction-discovery: ripping away detail to tell a two-sentence story surfaces the abstractions the system wants to have.
- Treat the architect role with suspicion when it's remote: an architect who isn't in the code day to day ends up with a different system in their head than the one that exists.
- Think of large procedural chunks as mesmerizing — they "beg for more" inline code; conversation scrutiny is the interrupt that spots the missing class.

## Anti-patterns
- **Architecture left exclusively to a few people**: Communication breaks down; the brutal truth is architecture is too important for that — everyone touching the code must know it and have a stake in it.
- **Adding features at hack points**: Going where you know best rather than where the feature belongs accelerates sprawl.
- **Notation-as-method**: Believing UML diagrams up front *are* the design process; notation documents systems, it doesn't develop them.
- **Declaring design finished**: The surest way to make a legacy system worse — new code appears in poor places and classes bloat.
- **Resisting abstraction in legacy code**: Staring at five thousand-line classes makes you stop thinking about new classes at all; that's exactly when a spoken concept (a "policy") should become code.

## Worked Example
Feathers tells the story of JUnit, then uses it to evaluate a feature placement.

**Briefest story**: "JUnit has two primary classes, `Test` and `TestResult`. Users create tests and run them, passing a `TestResult`. When a test fails, it tells the `TestResult` about it. People can then ask the `TestResult` for all of the failures."

**Named simplifications**: (1) other classes exist — `Test`/`TestResult` primacy is a judgment; (2) test objects are actually created via reflection from test case classes; (3) `Test` is an interface, implemented by `TestCase`; (4) people register listeners on `TestResult` rather than asking it for failures; (5) tests also report errors and counts, not just failures. Successive retellings add suites, and the reflection-based `TestSuite` mechanics.

**Using the story**: Proposed feature — report tests that call no assertions. Option A: add `buildUsageReport` to `TestCase`. That adds a bold new lie: `Test`s would have a whole reporting responsibility the story never mentions. Option B: have tests report assertion counts to `TestResult` and register a report-building listener. The story only generalizes slightly ("when a test runs, it passes information about the run to the `TestResult`") and stays substantially true. Option B falls more in line with the architecture — that's the decision procedure.

## Key Takeaways
1. Keep architecture alive by talking about it often — it's hard to pay attention to something you never think about.
2. Tell the story of the system in a few concepts; the discomfort of simplifying is the point, and the simplifications you list are design questions.
3. Judge candidate changes by whether they make the system story less of a lie or a bolder one.
4. Use Naked CRC (instances, motion, overlapping cards) to make interactions tangible and memorable.
5. Ensure the concepts in team conversation exist in the code; name spoken policies as classes.
6. Never let design be "over" — that's how legacy systems get worse.

## Connects To
- **Ch16 (I Don't Understand the Code...)**: Local sketching there scales up to these whole-system techniques.
- **Ch20 (This Class Is Too Big...)**: Class-level responsibility discovery is the small-scale twin of system storytelling.
- **Object-Oriented Reengineering Patterns (Demeyer, Ducasse, Nierstrasz)**: The book's catalog of big-picture recovery techniques Feathers points to.
- **Ubiquitous Language (DDD, Evans)**: Conversation Scrutiny is the same force — code should carry the concepts the team speaks in.
