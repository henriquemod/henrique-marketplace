---
name: pragmatic-programmer
description: "Knowledge base from \"The Pragmatic Programmer, 20th Anniversary Edition\" by David Thomas & Andrew Hunt. Use when applying the authors' frameworks for DRY, orthogonality, tracer bullets, design by contract, decoupling, debugging, testing, estimating, or pragmatic teams; studying the book; or referencing its concepts or the 100 tips."
disable-model-invocation: true
---

<!-- argument-hint: [topic, framework name, tip number, or chapter number] -->

# The Pragmatic Programmer — Your Journey to Mastery
**Authors**: David Thomas & Andrew Hunt | **Pages**: ~352 | **Chapters**: 9 (53 topics, 100 tips) | **Generated**: 2026-08-02

## How to Use This Skill

- **Without arguments** — load core frameworks for reference
- **With a topic** — ask about `DRY`, `tracer bullets`, `debugging`, or another indexed topic; I find and read the relevant chapter
- **With chapter** — ask for `ch04`; I load that specific chapter
- **Browse** — ask "what chapters do you have?" to see the full index

When you ask about a topic not covered in Core Frameworks below, I will read the relevant chapter file before answering.

---

## Core Frameworks & Mental Models

**You have agency (Tip 3).** A pragmatic programmer takes responsibility for career, learning, and code. Provide options, don't make lame excuses (Tip 4): before saying "it can't be done," rehearse the conversation, then present what *can* be done. Say "I don't know — but I'll find out." Trust is the team's foundation; never blame the vendor, the language, or management.

**Don't live with broken windows (Tip 5).** One bad decision or piece of ugly code left unrepaired signals abandonment and accelerates rot faster than anything else — "technical debt" is entropy's optimistic alias. Fix it, or board it up visibly. In a crisis, do no additional harm to clean code. To catalyze bigger change against start-up fatigue, make stone soup (Tip 6): build the small reasonable start well and let people join the success.

**Good-enough software (Tip 8).** Make quality a requirements issue: involve users in the trade-off, know when to stop polishing, and ship. Great software today usually beats perfect software next year — but "good enough" is a deliberate, user-agreed bar, never sloppiness.

**Knowledge portfolio (Tip 9).** All technical knowledge is an expiring asset. Invest regularly (habit beats bursts), diversify, buy low on emerging tech, review and rebalance. Critically analyze everything you read and hear (Tip 10): who benefits, in what context, why.

**ETC — Easier to Change (Tip 14).** The value beneath every design principle: good design is easier to change than bad design. At every fork, ask "easier or harder to change?" When you can't tell, fall back to replaceable: decoupled, cohesive code can't become a roadblock no matter what the future brings.

**DRY (Tip 15).** Every piece of *knowledge* has a single, unambiguous, authoritative representation. It's about knowledge, not lines: identical code encoding independently-changing rules isn't duplication, and comments restating code are. Applies to docs, schemas, APIs, and data (compute derived fields, don't store them). Reuse must be *easy* or people will duplicate (Tip 16).

**Orthogonality (Tip 17).** Eliminate effects between unrelated things. Design test: dramatically change the requirements behind one function — how many modules change? One. Write shy code; avoid global data (wrap it in an API if it must exist); and remember there are no final decisions (Tip 18) — abstract volatile third parties behind your own interfaces.

**Tracer bullets vs prototypes (Tips 20–21).** Vague requirements or unfamiliar tech → tracer bullets: a lean but production-quality feature through every architectural layer, kept forever and grown in parallel. Specific unanswered questions → a prototype: disposable by definition; its value is the lesson, and it must never be deployed.

**Estimate to avoid surprises (Tip 23).** Build a model, decompose into parameters, vary the critical ones, and quote in units that match your confidence ("six months," not "180 days"). Asked at the coffee machine? "I'll get back to you." Iterate the schedule with the code (Tip 24).

**The basic tools (Tips 25–35).** Keep knowledge in plain text (self-describing, outlives every app). Use the shell's power; achieve editor fluency; always use version control — for everything, driving everything. Debugging discipline: don't panic, read the damn error message, failing test before fixing code, binary chop, "select" isn't broken, don't assume — prove it.

**Pragmatic paranoia (Tips 36–43).** You can't write perfect software, so: Design by Contract — preconditions, postconditions, invariants; strict on inputs, promising little. Crash early — a dead program does far less damage than a crippled one. Use assertions to prevent the impossible, and leave them on in production. Finish what you start — the allocator deallocates; scope resources to blocks. Take small steps, always — feedback rate is your speed limit; avoid fortune-telling.

**Decoupling (Tips 44–48).** Coupling is transitive, so it compounds. Tell, don't ask — push operations into the data's owner. Don't chain method calls (one dot, unless it's the language library). Avoid global data; anything global enough to keep gets an API. For events choose by shape: FSM (sequenced, one component), observer (in-process one-to-many), pub/sub (async, cross-boundary — buy, don't build), streams (combining events over time).

**Programs are about data (Tips 49–50).** Think of programs as transformations: input → pipeline of pure steps → output, with errors carried in ok/error wrappers so they flow to the value instead of branching everywhere. Don't hoard state; pass it around.

**Don't pay inheritance tax (Tips 51–55).** Interfaces for types, delegation for functionality (has-a trumps is-a), mixins for shared methods. Parameterize your app with external configuration — policy and environment live outside the code.

**Concurrency (Tips 56–60).** Analyze the workflow's real dependencies before serializing anything. Shared state is incorrect state — fetch-then-update is never atomic; random failures are usually concurrency bugs. Prefer designs where the problem disappears: actors (private state + messages) or blackboards (decoupled fact-posting).

**While you are coding (Tips 61–74).** Listen to your inner lizard — reluctance is data. Don't program by coincidence: rely only on documented behavior, assert your assumptions, be able to explain every line to a junior. Estimate your algorithms' order, then measure. Refactor early and often (small steps, tests, never mixed with features). A test is the first user of your code — hard to test means badly designed; test-later means test-never; property-based tests attack your preconceptions. Keep attack surfaces small, defaults secure, patches immediate, crypto bought. Name for *why*, and rename the moment intent drifts.

**Before the project (Tips 75–83).** No one knows exactly what they want — requirements are learned in a feedback loop of proposals and consequences; programmers help people understand what they want. Policy is metadata. For "impossible" problems, don't think outside the box — find the box: prove which constraints are real. Don't go into the code alone (pair/mob). Agile is not a noun: know where you are, take the smallest meaningful step, evaluate, fix — recursively.

**Pragmatic projects (Tips 84–100).** Small, stable, fully functional teams; do what works, not what's fashionable. The starter kit: version control drives builds/tests/releases; test ruthlessly (state coverage, saboteurs, find bugs once); automate everything — no manual procedures. Delight users — deliver business value, not just code. Sign your work like an artisan. And the moral compass: first, do no harm; don't enable scumbags. Have I protected the user? Would I be happy to be one?

---

## Chapter Index

| # | Title | Key Frameworks |
|---|-------|----------------|
| [ch01](chapters/ch01-pragmatic-philosophy.md) | A Pragmatic Philosophy | broken windows, stone soup, knowledge portfolio, good-enough software |
| [ch02](chapters/ch02-pragmatic-approach.md) | A Pragmatic Approach | ETC, DRY, orthogonality, tracer bullets, estimating |
| [ch03](chapters/ch03-basic-tools.md) | The Basic Tools | plain text, shell, version control, debugging discipline |
| [ch04](chapters/ch04-pragmatic-paranoia.md) | Pragmatic Paranoia | design by contract, crash early, assertions, resource balance |
| [ch05](chapters/ch05-bend-or-break.md) | Bend, or Break | Tell Don't Ask, event strategies, pipelines, inheritance alternatives |
| [ch06](chapters/ch06-concurrency.md) | Concurrency | temporal coupling, shared state, actors, blackboards |
| [ch07](chapters/ch07-while-you-are-coding.md) | While You Are Coding | deliberate programming, Big-O, testing, property tests, security, naming |
| [ch08](chapters/ch08-before-the-project.md) | Before the Project | requirements feedback loop, find the box, pairing, agile recipe |
| [ch09](chapters/ch09-pragmatic-projects.md) | Pragmatic Projects | starter kit, pragmatic teams, delight users, moral compass |

## Topic Index

- **Agency / career** → ch01
- **Agile (as adverb), process adoption** → ch08, ch09
- **Algorithms / Big-O** → ch07
- **Assertions / crash early** → ch04
- **Automation / CI** → ch09
- **Broken windows / software rot** → ch01
- **Communication / documentation** → ch01
- **Concurrency / parallelism / actors / blackboards** → ch06
- **Configuration** → ch05
- **Coupling / decoupling / Law of Demeter** → ch05
- **Debugging** → ch03
- **Design by Contract** → ch04
- **Domain languages / DSLs** → ch02
- **DRY / duplication** → ch02
- **Estimating / scheduling** → ch02
- **Ethics / moral compass** → ch09
- **Events (FSM, observer, pub/sub, streams)** → ch05
- **Global data / singletons** → ch05
- **Good-enough software / quality bar** → ch01
- **Inheritance / interfaces / mixins / delegation** → ch05
- **Knowledge portfolio / learning** → ch01
- **Naming** → ch07
- **Orthogonality / ETC / reversibility** → ch02
- **Pair / mob programming** → ch08
- **Plain text / shell / editor** → ch03
- **Programming by coincidence** → ch07
- **Property-based testing** → ch07
- **Prototypes / tracer bullets** → ch02
- **Refactoring** → ch07
- **Requirements / user stories / policy as metadata** → ch08
- **Resource balancing / cleanup** → ch04
- **Security** → ch07
- **Small steps / feedback loops** → ch04, ch08
- **Teams** → ch09
- **Testing (culture, coverage, saboteurs)** → ch07, ch09
- **Transformation pipelines / data flow** → ch05
- **Version control** → ch03, ch09
- **All 100 tips** → distributed across chapters; decision rules in cheatsheet.md

## Supporting Files

- [glossary.md](glossary.md) — all key terms with definitions
- [patterns.md](patterns.md) — all techniques, grouped by theme
- [cheatsheet.md](cheatsheet.md) — decision tables, debugging checklist, estimation units, security list

---

## Scope & Limits

This skill covers the book content only (20th Anniversary Edition, 2019; 9 chapters, 53 topics, 100 tips). For refactoring mechanics, see the fowler-refactoring skill; for module-depth strategy, see philosophy-of-software-design; for UX questions, see design-of-everyday-things. For topics beyond this book, ask the agent directly.
