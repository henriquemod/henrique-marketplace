# Patterns & Techniques — The Pragmatic Programmer

## Working on yourself and the team

**Provide options, don't make lame excuses** — reporting late/broken/impossible → rehearse the conversation (rubber duck it), anticipate "have you tried…?", then present what *can* be done: refactor, prototype, ask for resources.
**Stone soup** — start-up fatigue blocks a big idea → build the small reasonable start well, show it, let people ask for the rest. Check you're not making frog soup (gradual deception).
**Board up the window** — a broken window you can't fix now → comment it out, show "Not Implemented", stub data; visible action stops the decay signal.
**Portfolio investment routine** — career learning → invest regularly (habit), diversify, buy low on emerging tech, review and rebalance; new language yearly, technical book monthly.
**Critical-analysis battery** — any claim → Five Whys, who benefits, what context, when/where it works, why is it a problem.
**Daybook** — continuous paper journal for notes, debug values, parked ideas; doubles as a rubber duck.

## Design

**DRY acid test** — when one facet changes, do you edit multiple places in multiple formats? If yes, not DRY. Applies to code, docs, data, schemas, and APIs — but identical code encoding *different* knowledge is not duplication.
**Cache-behind-accessors** — deliberate DRY violation for performance → keep the cached/derived field private, expose only accessors (Uniform Access).
**Neutral API specification** — API duplication across teams → spec once in OpenAPI-style format; generate docs, mocks, tests, clients from it.
**Orthogonality design test** — dramatically change requirements behind one function; count affected modules. Answer should be one. Unit-test import weight and bug-fix file-spread are the runtime versions of the test.
**Vendor abstraction layer** — reversibility → hide third-party products behind your own interfaces so vendor/persistence/deployment can change midstream.
**Tracer bullet development** — vague requirements or unfamiliar tech → build a thin *production-quality* feature through every architectural layer first; grow all components in parallel from that skeleton.
**Architectural prototyping** — disposable whiteboard/Post-it/code probes answering specific questions about coupling, responsibilities, data paths. Never let a prototype get deployed — use tracer code if that risk exists.
**Estimation modeling** — understand scope → build a model → decompose into parameters → value the multipliers → vary the critical ones → present in confidence-matched units. Log every estimate; investigate every miss.

## Paranoia

**Design by Contract** — state preconditions, postconditions, invariants (and what you *don't* promise) before coding; enforce via language support, assertions, or tests. Be strict on inputs, promise little.
**Crash Early** — the "impossible" happened → terminate immediately; a dead program does less damage than a crippled one. Supervisor trees make this an architecture, not a failure.
**Assertive Programming** — "that can't happen" → assert it; side-effect-free conditions; leave assertions on in production.
**Finish What You Start / Act Locally** — the allocator deallocates; scope resources to blocks so release survives exceptions; deallocate in reverse order; acquire in the same order everywhere (no deadlock).
**Resource-balance auditing** — long-running programs → wrap resources to count alloc/dealloc; check the balance at quiet points.

## Flexibility

**Tell, Don't Ask** — don't read state, decide, and write back; push the operation into the owner of the data.
**One-dot rule** — break method chains that cross your app or third-party code; chain only truly stable (language-library) interfaces.
**API-wrap globals** — any singleton or external mutable resource → hide behind a thin API you control.
**Event strategy chooser** — sequenced events in one component → table-driven FSM; in-process one-to-many → hand-rolled observer; cross-boundary async → pub/sub (buy, don't build); combining events over time → streams.
**Transformation pipeline** — name input and output, find the steps between, implement each as a function joined by `|>`; wrap fallible steps in ok/error carriers so failures flow to the value.
**Inheritance alternatives** — type sharing → interfaces/protocols; functionality → delegation (has-a trumps is-a); method sharing → mixins. Don't pay inheritance tax.
**External configuration** — values that change post-deploy or per customer → flat file/DB behind a thin API; highly available systems → config service with change notifications.

## Concurrency

**Activity-diagram workflow analysis** — before serializing steps, chart what truly depends on what; exploit stalls that cost wall-clock but not CPU.
**Resource-in-transaction** — move check-and-take into one internally locked resource method; release in ensure/finally; model multi-resource transactions as one composite resource.
**Actor model** — concurrency without shared state: private-state actors, one-way messages, replies via included mailbox address.
**Blackboard + rules engine** — facts arriving in any order from many parties → post to a board; posted facts trigger rules that post more facts.
**Trace-id propagation** — debugging indirect systems → attach an id at business-function start; propagate through every participant.

## Coding

**Deliberate-programming checklist** — can you explain it to a junior? Rely only on documented behavior; assert your assumptions; prioritize, don't be a slave to history.
**Common-sense Big-O** — simple loop O(n); nested O(n×m); halving O(log n); divide-and-conquer O(n log n). Then measure: plot runtimes at 3–4 input sizes and read the curve.
**Test-first API discovery** — imagine testing the function before writing it; dependencies become parameters, ambiguity surfaces early.
**Property-based testing** — state contracts and invariants; let the framework generate inputs free of your preconceptions; freeze any falsifying example into a plain unit test.
**Binary chop debugging** — failing dataset, deep stack, or regression range → probe the midpoint, keep the failing half, repeat; VCS can automate release bisection.
**Single-command reproduction** — reduce any bug to one command, capture as a failing test *before* fixing.
**Security basics** — minimize attack surface, least privilege for the shortest time, secure defaults, sanitize input, patch immediately, never roll your own crypto.
**Role-based naming** — name things for *why* they exist, not what they do; rename the moment intent drifts; if renaming is hard, you have an ETC problem.

## Projects

**Requirements feedback loop** — probe edge cases, feed back consequences, let the client decide, iterate; mockups/prototypes carry the loop when words fail. Policy is metadata: implement the general case, configure the specifics.
**Find the box** — "impossible" problem → enumerate all avenues including stupid ones; prove which constraints are absolute; satisfy the most restrictive first.
**Pragmatic Starter Kit** — version control drives builds, tests, and releases; ruthless continuous regression testing; full automation — no manual steps, ever.
**Saboteur testing** — inject a deliberate bug and confirm the suite alarms; chaos-monkey it at service level.
**Find bugs once** — every human-found bug gets a permanent automated test, no exceptions.
**Pilot-then-adopt** — evaluate any methodology by small-team trial; keep what demonstrably works, discard the rest as overhead.
**Expectation surfacing** — at kickoff ask "how will you know we've all succeeded a month after delivery?"; steer by the answer — delight, don't just deliver code.
