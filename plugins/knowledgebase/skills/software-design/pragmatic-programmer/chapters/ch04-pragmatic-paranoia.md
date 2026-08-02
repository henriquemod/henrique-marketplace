# Chapter 4: Pragmatic Paranoia

## Core Idea
No one — including you — writes perfect software (Tip 36: **You Can't Write Perfect Software**), so build defenses against your own mistakes: agree on contracts between modules, verify assumptions constantly, crash the moment the "impossible" happens, balance every resource you claim, and never take a step bigger than your feedback can confirm.

## Frameworks Introduced

- **Design by Contract (DBC)** — Bertrand Meyer's technique from Eiffel; Tip 37: **Design with Contracts**. A correct program does no more and no less than it claims to do; DBC documents and verifies that claim through three kinds of clauses.
  - When to use: at the design of every function, method, and module — even in languages with no DBC support, where the contract lives in comments, unit tests, or assertions.
  - How:
    1. **Preconditions** — what must be true for the routine to be called; the caller's responsibility to satisfy. A routine should never be called with violated preconditions.
    2. **Postconditions** — what the routine guarantees when done; implies it terminates (no infinite loops).
    3. **Class invariants** — conditions always true from the caller's perspective; may be broken mid-routine but must hold on exit. No unrestricted write access to data participating in the invariant.
    4. The contract reads: if the caller meets all preconditions, the routine guarantees all postconditions and invariants on completion. Either side failing is a *bug* — invoke the agreed remedy (raise, terminate). Never use preconditions for user-input validation; contract violations are things that should never happen.
    5. Write "lazy" code: be strict in what you accept before you begin, and promise as little as possible in return. Accept-anything/promise-the-world contracts mean enormous amounts of code.
    6. Enumerate the input domain, boundary conditions, and what the routine promises — and, more importantly, what it *doesn't* promise — before writing the code. Skipping this is programming by coincidence.
  - Why it works: it shifts the burden of correctness to the caller, where it belongs (the routine can be designed knowing input is in range), and it forces you to think. Versus testing: DBC needs no setup or mocking, defines success/failure for all cases rather than one case at a time, stays active forever (design through maintenance, not just test time), checks internal invariants where TDD is black-box, and is DRY-er than defensive programming where everyone validates in case no one else does. Failure mode of assertion-only emulation: assertions don't propagate down inheritance hierarchies, can be globally disabled, lack `old` (entry-time) values, and library boundaries go unchecked.

- **Crash Early** — Tip 38, from Topic 24, *Dead Programs Tell No Lies*.
  - When to use: the moment your code detects that something "impossible" has happened.
  - How:
    1. Treat every error as information; never tell yourself "it can't happen" and ignore it. If there is an error, something very, very bad has occurred.
    2. Don't catch-log-and-reraise every exception ("catch and release is for fish"): prefer the bare call and let exceptions propagate. The verbose version eclipses application logic and couples you to the callee's exception list, going silently stale when new exceptions are added.
    3. When the impossible happens, the program is no longer viable — anything it does from that point is suspect. Terminate as soon as possible rather than write corrupted data onward. Where outright exit is inappropriate (unreleased resources, open transactions), still stop normal execution as soon as possible.
    4. Give every case/switch a default clause — you want to know when the "impossible" has happened.
  - Why it works: **a dead program normally does a lot less damage than a crippled one.** Erlang/Elixir institutionalize this — Joe Armstrong's "Defensive programming is a waste of time. Let it crash!" — with supervisors (and supervisor trees) that clean up and restart failed code, powering high-availability fault-tolerant systems.

- **Assertive Programming** — Tip 39: **Use Assertions to Prevent the Impossible** (Topic 25).
  - When to use: whenever you catch yourself thinking "but of course that could never happen" — add code to check it.
  - How: assert conditions that should never occur (`result != null`, post-check that `my_sort`'s output is sorted); in Java add a descriptive message string and run with `-enableassertions`. Never use assertions in place of real error handling (e.g., checking user keyboard input is error handling, not an assertion). Keep assertion conditions side-effect free. If you must clean up on assertion failure, trap it — but the handler must not rely on the data that triggered the failure.
  - Why it works / failure mode: testing exercises only a minuscule fraction of real permutations, and production is a dangerous world (full disks, exhausted memory, gnawed cables). **Leave assertions turned on in production** — turning them off for delivery is crossing a high wire without a net because you made it across once in practice. If performance genuinely hurts, disable only the specific costly checks (e.g., an extra pass over sorted data) and leave the rest on. Andy's neighbor's startup shipped assertions in production with rich failure reports, plugged obscure hard-to-reproduce bugs from real-user feedback, and was acquired for hundreds of millions.

- **How to Balance Resources** — Tip 40: **Finish What You Start**, plus Tip 41: **Act Locally** (Topic 26).
  - When to use: any allocate–use–deallocate resource: memory, transactions, threads, network connections, files, timers, windows.
  - How:
    1. The function or object that allocates a resource is responsible for deallocating it — open and close in the same routine so the balance is visible.
    2. Better: scope the resource's lifetime to a block (Ruby `File.open do |file| ... end`, C++/Rust stack variables whose destructors/Drop close the resource) so release is guaranteed, even under exceptions. When in doubt, reduce scope.
    3. Nested allocations: deallocate in reverse order of allocation (no orphaned inter-referencing resources); always acquire shared resource sets in the same order everywhere (prevents A-holds-1-wants-2 / B-holds-2-wants-1 deadlock).
    4. With exceptions, use scope-based cleanup or `finally` — but allocate *before* the `try`: `thing = allocate; begin process(thing); finally deallocate(thing); end`. Allocating inside the protected block means a failed allocation reaches a `finally` that deallocates something never allocated.
    5. When strict balancing can't apply (data linked into long-lived dynamic structures), establish a semantic invariant for memory ownership: on top-level deallocation, either (a) the top level recursively frees substructures, (b) substructures are orphaned, or (c) it refuses to deallocate while it contains substructures — choose per structure, make it explicit, implement consistently. In C, wrap each major structure in a module providing standard alloc/dealloc.
    6. Trust no one, including yourself: build wrappers per resource type that track allocations/deallocations and check the balance at known quiet points (e.g., top of a server's main request loop); add leak-checking tools below that.
    7. Balance over time too: rotate logs, expire debug files and database log records — anything you create that consumes a finite resource needs a balancing plan.

- **Don't Outrun Your Headlights** — Tip 42: **Take Small Steps — Always**, plus Tip 43: **Avoid Fortune-Telling** (Topic 27).
  - When to use: always — it's the chapter's "most importantly."
  - How: take small, deliberate steps; check for feedback and adjust before proceeding. **The rate of feedback is your speed limit.** Feedback = anything that independently confirms or disproves your action: REPL results (API/algorithm understanding), unit tests (last code change), user demos and conversation (features and usability). A task is "too big" when it requires fortune telling: estimating completion months out, designing for future maintenance/extendability, guessing users' future needs or future tech. You can see one or two steps ahead — hours or days, not more.
  - Why it works / failure mode: headlights have limited throw (about 160 ft on low beams) and only shine straight ahead, but stopping distance at 40 mph is 189 ft — outrunning them is easy. Instead of designing for an uncertain future, design code to be *replaceable* — easy to throw out and swap for something better — which also improves cohesion, coupling, and DRY. Black swans (Taleb): the significant events are rare, hard to predict, and disproportionate; the Motif-vs-OpenLook GUI-wars debate was the wrong question — the web won. Much of the time tomorrow looks like today. Don't count on it.

## Key Concepts

- **Precondition**: what must be true for a routine to be called; satisfying it is the caller's responsibility.
- **Postcondition**: the state of the world the routine guarantees on completion — which implies it completes.
- **Class invariant**: a condition on state that always holds from the caller's perspective, however broken it gets mid-routine; generalizes beyond OO to any passed-and-returned state in functional languages.
- **Semantic invariant**: an inviolate requirement central to the meaning of the system — a "philosophical contract" — as opposed to a policy that changes with management.
- **Supervisor / supervisor tree**: Erlang/Elixir construct that runs code, handles its failure (cleanup, restart), and is itself supervised — failure management instead of failure prevention.
- **Heisenbug**: debugging code that changes the behavior of the system being debugged, e.g., an assertion whose condition has side effects.
- **Throw distance**: how far your headlights reach — the metaphor for how far ahead of feedback you can safely act.
- **Black swan**: Taleb's rare, hard-to-predict, disproportionately impactful event that normal expectations (and your roadmap) miss.
- **Guard clause**: language-level dispatch (Elixir `when amount > 0`) that makes out-of-contract calls impossible rather than merely checked.
- **Catch and release**: catching every exception just to log and re-raise — noise that couples your code to the callee's exception list.

## Mental Models

- **Drive defensively — against yourself**: you distrust other people's code and inputs; extend the same distrust to your own. Every defense in this chapter is aimed inward as much as outward.
- **Think of a contract as lazy plain dealing**: be strict about what you accept before starting, promise as little as possible in return. The narrower the contract, the less code you owe.
- **Use "dead, not crippled" when deciding whether to limp on**: once an impossibility has occurred, every subsequent action is suspect; a crash at the site of the problem beats a NaN surfacing in surprising math millions of instructions later.
- **Treat feedback rate as your speed limit**: never take a step your headlights don't reach; when a plan requires predicting months ahead, you've left educated guessing for fortune telling — design for replaceability instead.

## Anti-patterns

- **Using preconditions for user-input validation**: contract violations are bugs — things that should never happen; validating console input is normal error handling, a different job.
- **"It can't happen" self-deception**: unchecked file closes, ignored error codes, switch statements without default clauses — errors give you information you're choosing to discard.
- **Catch-and-release exception handling**: log-and-reraise blocks eclipse the application logic and silently go stale when the callee adds a new exception type.
- **Turning assertions off in production**: assumes testing found all bugs and production is as safe as the lab; both assumptions are patently wrong.
- **Assertions with side effects**: `assert(iter.nextElement() != null)` advances the iterator — the error-detecting code creates the bug (a Heisenbug).
- **Coupling routines through a shared resource variable**: `read_customer`/`write_customer` sharing `@customer_file` worked until a maintainer's innocent conditional skipped the close and production died of "too many open files"; patching the special case couples a third routine and accelerates the mess.
- **Allocating inside the `try` of a `try/finally`**: if allocation raises, `finally` deallocates a thing never allocated.
- **Designing for imagined futures**: extendability plans, month-scale estimates, and tech bets are fortune telling; the Motif-vs-OpenLook debate was settled by a web neither side saw coming.

## Code Examples

Clojure pre/postconditions on a deposit function (DBC in a supported language):

```clojure
(defn accept-deposit [account-id amount]
  {:pre  [(> amount 0.00) (account-open? account-id)]
   :post [(contains? (account-transactions account-id) %)]}
  ;; processing... returns the newly created transaction
  )
```

What it demonstrates: the caller must supply a positive amount and an open account (preconditions); the function guarantees the returned transaction (`%`) is recorded against the account (postcondition) — violations raise an `AssertionError` at the call site, at the moment of the bug.

## Worked Example

**The file-handle balancing walkthrough (Topic 26).** A Ruby program updates a customer record: `read_customer` opens the file and stashes the handle in `@customer_file`; `write_customer` uses that stashed handle and closes it; `update_customer` calls read, adjusts `@balance`, calls write. It looks tidy — but the two routines are tightly coupled through a shared variable that `update_customer` never even mentions. Then a spec change: only update the balance if the transaction amount is non-negative. The maintainer wraps the add-and-write in an `if`. Tests pass; hours into production the program collapses with "too many open files" — on the negative path `write_customer` never runs, so the file never closes. The tempting fix — an `else @customer_file.close` inside `update_customer` — closes the leak but now couples *three* routines through the shared handle, and tracking open/closed state starts going downhill fast. The balanced fix applies Finish What You Start: `update_customer` opens the file, passes the handle as a parameter to `read_customer(file)` and `write_customer(file)`, and closes it itself — open and close in one routine, visibly paired, shared variable gone. The final improvement is Act Locally: use Ruby's block form of `File.open ... do |file| ... end`, so the handle goes out of scope at block end and closing is guaranteed, exceptions included. When in doubt, reduce scope.

## Key Takeaways

1. Accept that you can't write perfect software, then weaponize the fact: code defensively against your own bugs, not just everyone else's.
2. Design the contract before the code — preconditions, postconditions, invariants, and especially what you *don't* promise; even as comments or tests, it beats programming by coincidence.
3. Put the burden of correctness on the caller via preconditions, then implement the routine secure that inputs are in range; prefer language mechanisms (guards, `:pre`/`:post`) that make bad calls impossible over manual checks.
4. Crash early at the site of the problem: a dead program does far less damage than a crippled one writing corrupt data with each passing second.
5. Whenever you think "that could never happen," assert it — and leave the assertions on in production, disabling only the individually expensive ones.
6. The routine that allocates a resource frees it; prefer block/scope-based lifetimes, deallocate in reverse order, acquire in consistent order, and build wrappers that audit the balance at quiet points.
7. Take small steps — always; let feedback rate set your speed, and when the future is dark, design for replaceability rather than predict.

## Connects To

- **Ch2 (Topic 10 Orthogonality)**: DBC's "lazy" code is the contract-side complement of Topic 10's "shy" code.
- **Ch2 (Topic 12 Tracer Bullets)** and **Ch2 (Topic 13 Prototypes and Post-it Notes)**: the feedback-generating step styles that keep you inside your headlights.
- **Ch3 (Topic 20 Debugging)**: crashing early with accurate context is what makes "Read the Damn Error Message" pay off.
- **Ch5 (Topic 28 Decoupling)** and **Ch5 (Topic 30 Transforming Programming)**: the shared-file-handle trap is a coupling problem; transformation pipelines make resource flow explicit.
- **Ch6 (Topic 33 Breaking Temporal Coupling)**: allocation ordering and deadlock avoidance are temporal-coupling concerns.
- **Ch7 (Topic 38 Programming by Coincidence)**: not stating your contract is exactly how projects start, finish, and fail by coincidence.
- **Ch7 (Topic 40 Refactoring)** and **Ch7 (Topic 41 Test to Code)**: the small-steps discipline applied to changing and verifying code.
- **Ch7 (Topic 42 Property-Based Testing)**: mechanically explores the contract space assertions and DBC declare.
- **Ch7 (Topic 43 Stay Safe Out There)**: paranoia extended to attackers; contract violations are also attack surface.
- **Ch8 (Topic 45 The Requirements Pit)**: semantic invariants ("Err in favor of the consumer") come straight from requirements.
- **Ch8 (Topic 48 The Essence of Agility)**: feedback-limited small steps are agility's core loop.
- **Ch9 (Topic 50 Coconuts Don't Cut It)**: copying yesterday's context is fortune telling in reverse.
