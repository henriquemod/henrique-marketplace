# Chapter 6: Concurrency

## Core Idea
Concurrency (code that acts as if it runs at the same time) is no longer exotic — every real-world system is asynchronous — and the reliable way to exploit it is to break unnecessary orderings out of your design and then avoid shared mutable state entirely, preferring share-nothing architectures (actors, blackboards) over hand-managed mutual exclusion.

## Frameworks Introduced

- **Breaking Temporal Coupling (Topic 33; Tip 56 — Analyze Workflow to Improve Concurrency)**: temporal coupling is coupling in time — code that imposes a sequence ("tick before tock", "A must be called before B") that the problem itself doesn't require.
  - When to use: during workflow analysis, architecture, design, and deployment — any time you're about to write "do this, then that" linearly.
  - How:
    1. Capture the workflow as a UML-style activity diagram: actions as rounded boxes, arrows to successor actions, thick synchronization bars that release once all incoming actions complete. Any action with no incoming arrows can start at any time.
    2. Read the diagram for activities that *could* run in parallel but currently don't — the diagram shows potential; design judgment decides what's worth exploiting.
    3. Hunt specifically for activities that take wall-clock time but not CPU time in your code: database queries, external service calls, waiting on user input. Those stalls are the prime concurrency opportunities.
    4. For parallelism (a hardware concern — genuinely simultaneous execution), find relatively independent chunks: split a large job, process pieces in parallel, combine results (the Elixir compiler compiles modules in parallel, pausing only where one module depends on another).
  - Why it works: serial designs feel sluggish and waste hardware; decoupling time dependencies yields systems that are easier to reason about and respond faster and more reliably. Failure mode: identifying opportunities is the easy part — exploiting them naively introduces shared-state bugs (the authors found concurrency errors in their own parallelized book-build pipeline).

- **Shared State Is Incorrect State (Topic 34; Tip 57)**: any time two or more chunks of code hold references to the same mutable data — not just globals — you have shared state, and reads become stale the moment another party writes.
  - When to use: whenever concurrent code fetches a value, decides on it, then updates — the fetch-then-update is nonatomic and the value can change in the middle.
  - How (escalating discipline):
    1. *Semaphore by convention*: only the holder of the semaphore may touch the resource (lock before check-and-take, unlock after). Fragile — it only works if every accessor honors the convention; one forgetful developer restores chaos.
    2. *Make the resource transactional*: centralize protection in the resource itself — change the API so check-and-take is a single call (`get_pie_if_available`). The resource still needs its own internal semaphore (centralizing access doesn't remove concurrent callers), and the unlock must sit in an `ensure`/`finally` (or a library `protect` block) or an exception leaves the lock held forever.
    3. *Multiple resources*: claiming resource A then failing to get resource B leaves you holding A, unavailable to others. Don't bolt give-back-and-rescue housekeeping onto clients — treat the composite ("apple pie à la mode") as its own resource with its own module, or generalize to a menu-item structure plus a generic `get_menu_item` that does the resource dance over components.
  - Why it works / failure mode: the fix targets the real problem — inconsistent views of memory, not simultaneous writes per se. But every workaround is error prone; the punchline is "Doctor, it hurts when I do this" — "Then don't do that": prefer the share-nothing designs of Topics 35–36 over managing exclusion yourself.

- **Actors and Processes (Topic 35; Tip 59 — Use Actors For Concurrency Without Shared State)**: an actor is an independent virtual processor with private local state and a mailbox; idle actors wake to process one message at a time, to completion, and may create actors, send messages to actors they know, and produce the state used for the next message. A process here means an OS-level virtual processor constrained by convention to behave like an actor.
  - When to use: whenever you want concurrency's benefits without synchronizing shared memory — and the same code runs unchanged on one core, many cores, or networked machines.
  - How: no central controller or scheduler; all state lives in messages and per-actor local state; messages are one-way (for a reply, include your own mailbox address and the response arrives as just another message).
  - Why it works: with nothing shared, there's no concurrency code to write and no end-to-end orchestration logic — behavior emerges from message flows. Erlang proves it at scale: millions of lightweight isolated processes, supervision trees restarting failures, hot code loading, nine-nines availability.

- **Blackboards (Topic 36; Tip 60 — Use Blackboards to Coordinate Workflow)**: a blackboard is a shared workspace — part object store, part smart publish/subscribe broker — where independent agents post facts and consume them, none needing to know the others exist (the detectives-solving-a-murder image: contributions accumulate across shifts, disciplines, and precincts until the case closes).
  - When to use: workflows where data arrives in any order, from many parties or systems, asynchronously, with dependencies and feedback (new facts raising new requirements) — e.g., loan/mortgage processing under layered regulations.
  - How: pair the blackboard with a rules engine encapsulating the policy; posted facts trigger applicable rules, and rule output posted back triggers more rules. Lineage: Linda (typed tuples, pattern-match queries), then JavaSpaces/T Spaces (active objects retrieved by template/subtype matching). Modern messaging systems (Kafka, NATS) with persistence and pattern-matched retrieval give you blackboard semantics and an actor platform.
  - Failure mode: laissez-faire concurrency is harder to reason about because action is indirect — mitigate with a central repository of message formats/APIs (ideally code-generating), tooling to trace messages, and a unique trace id propagated from each business-function initiation through every participant.

## Key Concepts

- **Concurrency**: two or more pieces of code acting *as if* they run at the same time — a software mechanism (fibers, threads, processes).
- **Parallelism**: code that *does* run at the same time — a hardware concern (multiple cores, CPUs, machines).
- **Temporal coupling**: an imposed time/order dependency the problem doesn't require.
- **Shared state**: two or more chunks of code holding references to the same mutable data — memory, files, databases, external services, even the process-wide current directory.
- **Atomic operation**: one that cannot be interleaved mid-way; fetch-then-update is not atomic unless made so.
- **Semaphore**: a thing only one owner can hold at a time, used by convention to guard a resource (classically P/V; today lock/unlock, claim/release).
- **Transactional resource**: a resource whose API bundles check-and-take into one protected call, centralizing exclusion instead of delegating it to clients.
- **Actor**: an independent virtual processor with a mailbox and private state, processing one message at a time to completion.
- **Supervision (Erlang)**: a runtime system managing process lifetimes, restarting processes or groups on failure.
- **Blackboard**: shared workspace where decoupled agents post and consume facts via pattern matching; no agent knows the others.

## Mental Models

- **Think of time as a design element, not just a schedule**: concurrency (simultaneity) and ordering (relative position in time) belong in your architecture the way coupling and cohesion do.
- **Look for the bartender's idle minute**: the liquify step takes a minute of wall-clock, zero of the bartender's hands — every database query, service call, or user-input wait is that minute; fill it instead of thumb-twiddling.
- **Think of a read of shared state as a photocopy**: the moment a waiter reads the pie count into his head, it's a stale copy the world is free to invalidate; decisions on copies are decisions on fiction.
- **Use "then don't do that" as an architecture rule**: if managing shared-resource exclusion hurts — and it always does — stop doing it; move to actors or blackboards rather than sharpening your locks.

## Anti-patterns

- **Unnecessary serialization**: writing steps in the order you thought of them ("recipe order") forfeits responsiveness and hardware; a bartender who followed the piña colada steps literally would be fired.
- **Convention-only locking**: a semaphore everyone must remember to take fails the first time one developer forgets; protection belongs inside the resource, not in the goodwill of its callers.
- **Check-then-act on shared data**: `if count > 0` followed by `take()` is the diner bug in every language; the value can change between the two.
- **Lock without ensure**: an exception between lock and unlock hangs every future accessor forever; always release in `ensure`/`finally`, preferably via a library `protect` block.
- **Piecemeal multi-resource claiming**: grabbing pie, then failing on ice cream, strands the pie; client-side give-back/rescue code buries business logic in housekeeping — model the composite as one transactional resource.
- **Dismissing "random" failures**: Tip 58 — **Random Failures Are Often Concurrency Issues**. Bizarre, nonreproducible errors in random places (the authors' parallel build failing on files that plainly existed, caused by threads sharing the current working directory) are a concurrency smell, not gremlins.
- **Assuming immutability solves everything**: functional languages ease concurrency, but at some point they step into the real, mutable world and face the same challenges.

## Code Examples

```ruby
def get_pie_if_available()
  @case_semaphore.protect() {
    if @slices.size > 0
      update_sales_data(:pie)
      return @slices.shift
    else
      false
    end
  }
end
```
What it demonstrates: the resource-in-transaction endpoint — check-and-take as one call inside the resource, guarded by its own semaphore, with release guaranteed even on exception via the `protect` block.

## Worked Example

**The pie-case diner, fixed progressively.** Two waiters each glance at the display case, see one slice, and promise it to their customer — one customer goes home disappointed. Swap the case for a joint bank account and the waiters for point-of-sale devices and it's your phone purchase double-spending. As code: each waiter runs `if display_case.pie_count > 0` then promises, takes, serves. The bug isn't simultaneous writes — it's that neither party's *view* is guaranteed consistent: reading `pie_count` copies the value, and the copy goes stale mid-decision because fetch-then-update isn't atomic.

Fix 1 — *semaphore by convention*: a plastic Leprechaun on the case; no waiter sells pie without holding it, returning it only after the slice reaches the table. In code, `case_semaphore.lock()` before the check. Works — the losing waiter blocks, then correctly sees zero slices and apologizes — but only while every accessor remembers the convention.

Fix 2 — *transactional resource*: move protection into the case with `slice = display_case.get_pie_if_available()`. First attempt is still wrong: centralizing the code doesn't stop concurrent callers, so the method needs its own internal semaphore. Second attempt is still wrong: if `update_sales_data` raises, the lock is never released and the pie case hangs forever — the unlock must live in an `ensure`, or better, a library `protect` block.

Fix 3 — *composite resources*: add a freezer and "pie à la mode" and sequential claiming breaks — holding pie you can't serve while a purist goes without. The pragmatic answer: make the composite its own resource/module (generalizing to menu items plus a generic `get_menu_item`).

Final move — *dissolve the problem*: reimplement the diner as three actors (customer, waiter, pie case) exchanging one-way messages — hungry customer asks waiter, waiter asks case, case either sends the slice to the customer and a bill line to the waiter (returning a state with one less slice) or an error the waiter turns into an apology. Two greedy customers ordering five slices against three produces correct interleaved results with *no* locks, no concurrency code, and no orchestrator — and runs unchanged on one core or a cluster.

## Key Takeaways

1. Analyze workflows with activity diagrams before coding; serial order on the page is rarely required order in the problem (Tip 56).
2. Target the waits: the best concurrency wins come from time spent outside your code — I/O, services, users — not from CPU-bound cleverness.
3. Treat any fetch-then-decide-then-update on shared mutable data as broken until made atomic — and remember shared state includes files, databases, services, and the current directory, not just memory (Tip 57).
4. If you must lock: put exclusion inside the resource, release in `ensure`/`protect`, and model composites as single transactional resources.
5. When failures are random and unreproducible, suspect concurrency first (Tip 58).
6. Prefer actors for concurrency without shared state — no locks, no orchestration, deployment-topology-independent (Tip 59).
7. Use blackboards plus rules engines when facts arrive in any order from many parties (Tip 60) — and pay the indirect-architecture tax with message-format registries and propagated trace ids.

## Connects To

- **Ch2 (Topic 10 Orthogonality)**: temporal decoupling and share-nothing designs are orthogonality applied to the time axis — independent activities shouldn't affect each other.
- **Ch4 (Topic 26 How to Balance Resources)**: the semaphore-leak and pie-stranding bugs are balance failures — whoever claims a resource must guarantee its release, exceptions included.
- **Ch5 (Topic 28 Decoupling)**: actors and blackboards are the extreme end of the decoupling spectrum — components that don't even know each other exist.
- **Ch5 (Topic 29 Juggling the Real World)**: blackboards absorb the asynchronous, any-order events that real-world-driven systems must handle.
- **Ch5 (Topic 30 Transforming Programming)**: actor pipelines are transformations whose stages happen to run concurrently, as in the book's own build pipeline.
- **Ch7 (Topic 38 Programming by Coincidence)**: code that works only because a particular interleaving happened to occur is coincidence programming — concurrency is where it dies loudest.
