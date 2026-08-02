# Chapter 2: A Pragmatic Approach

## Core Idea
One value underlies all good design — Easier to Change (ETC) — and every other principle in this chapter (DRY, orthogonality, reversibility, tracer bullets, prototypes, domain languages, disciplined estimating) is a concrete technique for keeping change cheap in a world where requirements, environments, and vendors never hold still.

## Frameworks Introduced

- **The Essence of Good Design — Tip 14 "Good Design Is Easier to Change Than Bad Design" (ETC)**: a thing is well designed if it adapts to the people who use it; for code, that means it adapts by changing. Every design principle is a special case of ETC — decoupling is good because isolated concerns are easier to change; single responsibility is good because a requirements change maps to one module; naming matters because you must read code to change it.
  - When to use: at every decision fork — save, test, bug fix — not as a rule but as a value floating behind conscious thought.
  - How:
    1. Spend a week or so deliberately asking "did the thing I just did make the overall system easier or harder to change?" on every file save, test, and fix, until the value becomes instinct.
    2. When you can't tell which path will be easier to change, fall back on the ultimate ETC path: make the code replaceable (decoupled, cohesive) so it can't become a roadblock whatever happens.
    3. Also treat uncertainty as instinct training: note the fork and your guesses in your engineering day book, leave a tag in the source, and score yourself when the code later changes.
  - Why it works / failure mode: ETC is a value, not a rule — it guides choices instead of dictating them. The failure mode is assuming you can always predict the axis of change; you can't, which is why replaceability is the permanent fallback.

- **DRY — Tip 15 "DRY—Don't Repeat Yourself"**: every piece of knowledge must have a single, unambiguous, authoritative representation within a system.
  - When to use: whenever one facet of the system changing would force edits in multiple places, possibly in multiple formats (code + docs, schema + struct, comment + body).
  - How:
    1. Apply the acid test: when a single facet changes, do you edit multiple places in multiple representations? If yes, you're not DRY.
    2. Hunt duplication in code (extract shared formatting/logic), in documentation (delete comments that restate the code — rename and restructure instead), in data (compute derivable fields like a line's length from its endpoints; if you must cache for performance, hide the violation behind accessors so only the class manages consistency).
    3. Mitigate representational duplication with external things you can't avoid knowing about: specify internal APIs in a neutral format that generates docs/mocks/clients; import OpenAPI specs for public APIs; generate containers from introspected data schemas, or hold external data in key/value structures plus a table-driven validation suite.
    4. Fight interdeveloper duplication with communication: standups, forums/Slack channels with searchable history, a project librarian, a central utility area in the source tree, and reading each other's code in reviews.
    5. Tip 16 "Make It Easy to Reuse": foster an environment where finding and reusing existing stuff is easier than writing it — if reuse isn't easy, people won't do it.
  - Why it works / failure mode: duplicated knowledge means it's not a question of whether you'll forget to update a copy, but when. Failure mode: reading DRY as "don't copy-paste lines" — DRY is about knowledge and intent, and identical code implementing two independently-changing rules (age vs. quantity validation) is a coincidence, not a violation.

- **Orthogonality — Tip 17 "Eliminate Effects Between Unrelated Things"**: two things are orthogonal when changes in one don't affect the other (DB code vs. UI). Design self-contained components with a single well-defined purpose (cohesion).
  - When to use: designing modules/layers, choosing toolkits, writing any code, structuring tests and docs.
  - How: apply the design test — "if I dramatically change the requirements behind one function, how many modules are affected?" (answer should be one); don't depend on properties you can't control (phone numbers, postal codes, government IDs as keys); reject toolkits that impose non-orthogonal changes on your code; write shy code (Law of Demeter), avoid global data (pass context explicitly; beware singletons-as-globals), replace families of similar functions (Strategy pattern); use unit-test buildability and bug-fix locality as ongoing orthogonality audits.
  - Why it works / failure mode: orthogonal components give M×N functionality for M+N effort, localize disease, and reduce vendor lock-in. Non-orthogonal systems are the helicopter: every control input has secondary effects, so there is no local fix.

- **Reversibility — Tip 18 "There Are No Final Decisions"** (and Tip 19 "Forgo Following Fads"): critical decisions (vendor, database, architecture, deployment) aren't easily reversible, so treat decisions as written in sand, not carved in stone.
  - When to use: any decision that commits the project to a vendor, architecture, or deployment model.
  - How: abstract third-party products to services ("provides persistence" rather than "vendor A's database"); break code into components even if deployed as one server — splitting a monolith later is far harder; hide third-party APIs behind your own abstraction layers. You can't plan for architectural volatility (big iron → clusters → VMs → containers → serverless → back again); you can only make change easy.

- **Tracer Bullets — Tip 20 "Use Tracer Bullets to Find the Target"**: get from a requirement to some aspect of the final system quickly, visibly, and repeatably — an end-to-end thread through all architectural layers that you refine under real conditions.
  - When to use: new territory — vague requirements, unfamiliar tech, shifting environments — where the alternative is specify-to-death dead reckoning.
  - How: first bullet is "create the project, hello world, compiles and runs"; identify the important/risky/doubtful requirements and build those first as a thin feature crossing every layer; then flesh out all components in parallel. Tracer code is not disposable — it carries full error checking, structure, and documentation; it's simply not yet fully functional. Expect early shots to miss; adjust aim — a small body of code has low inertia.
  - Why it works: users see progress early and steer; developers get a structure to hang code on; you integrate daily instead of big-bang; you always have a demo; progress is measured in completed use cases, not "95% done" blocks.

- **Prototypes — Tip 21 "Prototype to Learn"**: disposable experiments that answer a few specific questions about anything risky, unproven, or critical — architecture, new functionality, external data structure, third-party tools, performance, UI design.
  - When to use: reconnaissance before committing; the value is the lessons, never the code.
  - How: ignore correctness (dummy data), completeness (one input path), robustness (no error checking), and style; use a high-level scripting language or no code at all — whiteboards, Post-it notes for workflow, paint-program mock-ups for UI. For architecture prototypes, probe: responsibilities defined? collaborations clear? coupling minimized? duplication sources? and — the biggest surprise generator — does every module have an access path to the data it needs, when it needs it? Set expectations explicitly that the code is disposable and cannot be completed; if your culture will deploy the prototype anyway, use tracer bullets instead.

- **Domain Languages — Tip 22 "Program Close to the Problem Domain"**: write code in the vocabulary — sometimes the syntax and semantics — of the application domain (RSpec, Cucumber, Phoenix routes, Ansible).
  - When to use: only when the effort of building the language is less than what it saves.
  - How: internal languages (RSpec, Phoenix router) are host-language code — free power (e.g., generate 100 tests with a loop) but bound by host syntax; external languages (Cucumber, Ansible) need a parser but have no syntax limits. Decision rule: prefer off-the-shelf external formats (YAML, JSON, CSV); otherwise use an internal language; write a custom external language only when its authors will be your application's users. Cheap internal DSL: skip metaprogramming and just write functions.

- **Estimating — Tip 23 "Estimate to Avoid Surprises"** and **Tip 24 "Iterate the Schedule with the Code"**: estimation is a skill that yields an intuitive feel for feasibility and for what needs optimizing.
  - When to use: any "how long / how much / how fast" question — after first asking what accuracy the asker needs.
  - How: (1) ask someone who's done it before; (2) understand what's being asked and state your scope in the answer; (3) build a bare-bones model; (4) break it into components with parameters; (5) value the parameters, concentrating on multipliers over adders; (6) run multiple calculations varying the critical parameters and couch the answer in terms of them; (7) record every estimate and investigate misses. Quote units that match your confidence: 1–15 days in days, 3–6 weeks in weeks, 8–20 weeks in months, 20+ weeks — think hard before estimating at all. For schedules: PERT's optimistic/most-likely/pessimistic ranges beat padding, but formulas breed false confidence; prefer incremental development — check requirements, analyze risk (riskiest first), design/implement/integrate, validate with users — refining the iteration count from real experience each cycle.

## Key Concepts

- **ETC (Easier to Change)**: the value from which all design principles derive; a guide for choosing between paths, not a rule.
- **Knowledge duplication vs. code duplication**: DRY targets duplicated knowledge/intent; identical code serving independently-evolving rules is coincidence, not a DRY violation.
- **Representational duplication**: the unavoidable DRY violation at every boundary — your code and the external API/schema both know the interface's shape.
- **Uniform Access principle (Meyer)**: all services of a module should be available through a notation that doesn't betray whether they're storage or computation — why accessors beat exposed fields.
- **Orthogonality**: independence between components — changes in one don't affect the others; combined with DRY it yields flexible, testable, debuggable systems.
- **Shy code**: modules that reveal nothing unnecessary and rely on no other module's implementation.
- **Tracer code**: lean-but-complete end-to-end skeleton written for keeps; **prototype code**: disposable exploration written to be thrown away.
- **Internal vs. external domain language**: embedded in the host language (RSpec) vs. separately parsed (Cucumber, Ansible YAML).
- **PERT**: schedule estimation with optimistic/most-likely/pessimistic values per task over a dependency network.
- **Project librarian**: team member appointed to facilitate knowledge exchange and fight interdeveloper duplication.

## Mental Models

- **Think of every design question as "does this make the system easier or harder to change?"** — decoupling, SRP, naming, and the rest are all ETC in costume.
- **Think of critical decisions as written in the sand at the beach, not carved in stone** — a wave can wipe them out, so architect for changing horses in midstream.
- **Think of a non-orthogonal system as helicopter controls**: every input has secondary effects, so you're constantly compensating and there's no such thing as a local fix.
- **Use tracer bullets when you're shooting in the dark at a moving target; use prototypes as the reconnaissance before the first tracer round is fired.** Prototypes generate disposable code; tracer code is lean but complete.

## Anti-patterns

- **Treating identical code as automatically un-DRY**: age and quantity validation may share every line yet encode different knowledge; merging them couples rules that change independently.
- **Commenting every function**: intent stated twice (comment + code) guarantees drift; good names and layout make most such comments compensation for bad code.
- **Storing derivable data** (a Line with start, end, and length fields): change a point and the cached field lies; compute it, or encapsulate the cache behind accessors.
- **Using external identifiers you don't control as keys** (phone numbers, postal codes, SSNs, email domains): they can change at any time for any reason.
- **Global data and singletons-as-globals**: every reference couples you to everything sharing the data, and read-only globals still bite when you go multithreaded.
- **Specify-to-death then big-bang integration**: modules coded in a vacuum, combined at the end, tested as a whole only then — dead reckoning with one shot.
- **Letting a prototype ship**: sponsors misled by apparent completeness deploy balsa-wood-and-duct-tape cars into rush-hour traffic; set expectations or use tracer bullets.
- **Wall-sized PERT charts**: believing a formula makes an estimate accurate for a project you've never done before; only iteration experience does that.
- **Coffee-machine estimates**: numbers given on the spot come back to haunt you.

## Code Examples

```python
def validate_age(value):
    validate_type(value, :integer)
    validate_min_integer(value, 0)

def validate_quantity(value):
    validate_type(value, :integer)
    validate_min_integer(value, 0)
```
What it demonstrates: not all code duplication is knowledge duplication — the bodies are identical but validate two independent business rules that merely coincide today, so "fixing" this as a DRY violation would be wrong.

## Worked Example

**Tracer-bullet development of a client-server database marketing system.** The project: users specify and execute temporal queries; servers span relational and specialized databases; the client UI (language A) talks through libraries in a different language; queries are stored server-side in a Lisp-like notation and converted to optimized SQL just before execution. Many unknowns, many environments, nobody sure how the UI should behave — exactly the conditions for tracer code. First bullet: build the front-end framework, the query-representation libraries, and the stored-query-to-SQL converter, wire them together, and verify the thread. That initial build could only submit a query listing all rows of one table — but it proved the UI could talk to the libraries, the libraries could serialize and deserialize a query, and the server could generate SQL. Over the following months the team fleshed out that skeleton, growing each component in parallel: when the UI gained a query type, the library grew and SQL generation got more sophisticated. The framework stayed intact throughout, so the system kept behaving as it had since the first tracer round — and every demo, integration, and progress measure came for free.

## Key Takeaways

1. Judge every design decision by one question — easier or harder to change? — and when you can't predict the change, make the code replaceable.
2. DRY is about knowledge, not lines of code: one authoritative representation per fact, across code, comments, schemas, and APIs; and don't "fix" coincidental similarity between independent rules.
3. Keep components orthogonal — a dramatic requirements change behind one function should touch one module; audit with unit-test buildability and bug-fix locality.
4. No decision is final: abstract vendors and architectures behind your own interfaces, componentize even inside a monolith, and forgo chasing fads you can't predict anyway.
5. Fire tracer bullets on new ground — a thin, production-quality end-to-end thread through every layer, refined under real conditions — and reserve prototypes for disposable learning with expectations set loudly.
6. Program close to the problem domain, but don't spend more effort on a domain language than it saves; off-the-shelf external formats first, internal DSLs second, custom parsers only for user-authored languages.
7. Estimate with a model, quote units that match your confidence, keep a log of your accuracy, iterate the schedule with the code — and when asked for a number, say "I'll get back to you."

## Connects To

- **Ch1 (Topic 3 Software Entropy)**: a non-orthogonal system is a broken window generator — every change causing four failures elsewhere is entropy in action.
- **Ch1 (Topic 7 Communicate!)**: estimates are communication — units convey accuracy, and scope caveats belong in the answer.
- **Ch3 (Topic 17 Shell Games)**: scripting languages as glue for rapidly assembling prototype configurations.
- **Ch3 (Topic 19 Version Control)**: the safety net that makes decisions reversible and lets you tag bug fixes to measure orthogonality trends.
- **Ch4 (Topic 27 Don't Outrun Your Headlights)**: tracer bullets and prototypes are both ways to take small steps and gather feedback before committing.
- **Ch5 (Topic 28 Decoupling)**: the mechanics behind ETC, orthogonality, and reversibility — shy code and the Law of Demeter are detailed there.
- **Ch5 (Topic 30 Transforming Programming; Topic 31 Inheritance Tax)**: paradigm-level consequences of ETC and orthogonality; inheritance as coupling.
- **Ch5 (Topic 32 Configuration)**: externalizing values is DRY plus reversibility applied to environment-dependent knowledge.
- **Ch6 (Topics 33 Breaking Temporal Coupling, 34 Shared State Is Incorrect State, 36 Blackboards)**: orthogonality in time and in concurrent state.
- **Ch7 (Topic 37 Listen to Your Lizard Brain)**: prototyping as a way to give instinct a voice before committing.
- **Ch7 (Topic 38 Programming by Coincidence)**: relying on properties you don't control is coincidence-driven code.
- **Ch7 (Topic 39 Algorithm Speed)**: back-of-envelope estimation applied to code performance.
- **Ch7 (Topic 40 Refactoring)**: the corrective habit when ETC, DRY, or orthogonality has been violated.
- **Ch8 (Topic 45 The Requirements Pit)**: vague requirements are why tracer bullets and prototypes exist — users discover needs by playing with running code.
- **Ch9 (Topics 49 Pragmatic Teams, 50 Coconuts Don't Cut It, 51 Pragmatic Starter Kit, 52 Delight Your Users)**: team communication against interdeveloper duplication; tracer development's demo-early feedback loop with users.
