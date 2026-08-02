# Chapter 5: Bend, or Break

## Core Idea
Code survives an uncertain world only by staying flexible: minimize coupling (the enemy of change), structure applications around events and data transformations rather than chattering objects, replace inheritance with cheaper alternatives, and move volatile values out of the code entirely into external configuration.

## Frameworks Introduced

- **Tell, Don't Ask (Tip 45)**: never make decisions based on the internal state of an object and then update that object — tell the object what you want done and let it act on its own state.
  - When to use: whenever you catch code reaching into another object, reading its fields, computing, and writing results back (the applyDiscount-on-totals shape).
  - How:
    1. Spot the responsibility leak: if `totals` is "really just a container for a bunch of fields anyone can query and update," the totals object isn't doing its job.
    2. Push the operation down: replace `getTotals()` + arithmetic + setters with `applyDiscount(discount)` on the object that owns the data.
    3. Repeat up the chain: `customer.orders.find(id)` becomes `customer.findOrder(id)` — don't fetch a collection and search it yourself.
    4. Stop pragmatically. TDA "is not a law of nature; it's just a pattern to help us recognize problems." Top-level universal concepts (customers, orders) may legitimately appear in APIs; you need not hide orders inside customers.
  - Why it works: a new business rule ("no discount over 40%") gets one enforcement point instead of being unenforceable because any code anywhere can set the fields. Failure mode: applied slavishly it breeds absurd pass-through methods (`customer.applyDiscountToOrder(order_id)`) that hide genuinely public concepts.

- **Don't Chain Method Calls (Tip 46)** — the authors' modern replacement for the **Law of Demeter** (Ian Holland, late '80s: a method in class C should only call methods on C itself, its parameters, objects it creates, and globals). The LoD is sound but "like having to parse a legal document whenever you call a method," so simplify:
  - When to use: any access expression — and intermediate variables don't launder a chain; five assignments in a row is the same train wreck.
  - How: try not to have more than one `.` when you access something. Exception: chaining is fine when the chained things are really, really unlikely to change — in practice that means language-supplied libraries only. Anything in your application is likely to change; anything in a third-party library is volatile.
  - Why it works: each dot is implicit knowledge of an implementation, and each piece of knowledge is a thing that can never change without breaking you.

- **Four strategies for juggling real-world events** (Topic 29): pick by how events must combine.
  1. **Finite State Machines**: a specification of how to handle events — a set of states (one current), and for each state, the significant events and the resulting next state. Express it purely as data (a transition table), drive it with a two-line lookup loop, add actions on transitions when parsing isn't enough. Often just a couple of lines of code; needs no library and no hardware background. Persist the state externally to drive multi-step workflows (signup, email validation).
  2. **Observer Pattern**: observers register callbacks with an observable; on the event it calls each one. Trivial to hand-roll ("a good example of when not to use a library") — but registration couples observers to the observable, and synchronous inline callbacks can bottleneck.
  3. **Publish/Subscribe**: publishers and subscribers connected by named channels implemented outside your code (library, process, or distributed infrastructure); communication is potentially asynchronous. Solves observer's coupling and performance problems; lets you add or replace handlers while running. Downside: you can't look at a publisher and see which subscribers handle a message.
  4. **Reactive Programming and Streams**: treat events as asynchronous collections (spreadsheet cells reacting to each other is the intuition; reactivex.io is the de facto baseline). Streams can be zipped, merged, filtered like any collection, mixing event sources with static data; time stops being something you manage.
  - Why the ladder works: each rung buys more decoupling and more time-dimension power. FSMs handle sequenced events in one component; observer handles one-to-many in-process; pubsub decouples across an application boundary; streams handle combinations of events over time.

- **Transforming Programming (Topic 30, Tips 49–50)**: design programs as pipelines of transformations from input to output, like `find . -type f | xargs wc -l | sort -n | tail -5`.
  - When to use: whenever you catch yourself designing with classes and modules before you've asked what data comes in and what data goes out.
  - How: start with the requirement, name its input and output — that's the top-level function. Find the steps between them (top-down). Any step too big becomes its own pipeline of sub-transformations. Implement each step as a function; join with the pipeline operator `|>` (Elixir/Elm/F#/Swift; `->` in Clojure, `%>%` in R), which inserts the left value as the first argument of the right function. No pipeline operator in your language? A series of `const` assignments expresses the same design — it's a philosophy, not syntax.
  - Error handling: never pass raw values between transformations; wrap them (`Maybe` in Haskell, `Option` in F#/Scala, `{:ok, value}`/`{:error, reason}` tuples in Elixir). Either each transformation pattern-matches and forwards errors untouched, or you lift the plumbing into an `and_then` **bind function** that only calls the next step on success — an error anywhere immediately becomes the value of the whole pipeline.
  - Why it works: OO reflexes hide data in objects that "chatter back and forth, changing each other's state" — that's the coupling that makes OO systems hard to change. In the transformational model data is not tied to a class; a function can be reused anywhere its input matches some output. Pipelines still couple on data format, but far more loosely than train wrecks, and a type checker flags mismatches at compile time.

- **Inheritance Tax and its three alternatives (Topic 31, Tips 51–54)**: inheritance is coupling — child to all ancestors, and *users* of the child to all ancestors too (rename `Vehicle#move_at` and top-level code using `Car` breaks). You should never need inheritance again:
  - **Interfaces and protocols (Tip 52)**: declare that `Car implements Drivable, Locatable` — no code inherited, but the interface is usable as a type. Polymorphism without inheritance. Use when the goal is sharing type information.
  - **Delegation (Tip 53 — Delegate to Services: Has-A Trumps Is-A)**: instead of `Account < PersistenceBaseClass` (which bolts the framework's entire API onto your class), hold a `@repo` and forward the calls you choose; better yet, split `Account` (business rules only) from `AccountRecord` (wraps an account with fetch/store). You control the whole interface. Use when the goal is adding functionality.
  - **Mixins and traits (Tip 54)**: extend classes with named sets of functions without inheritance — a `CommonFinders` mixin gives every record class `find`/`findAll`, killing delegation's boilerplate. Compose specialized classes per situation (e.g., `AccountForCustomer` = Account + shared validations + customer validations; `AccountForAdmin` swaps in admin validations) instead of one god-object with validation flags. Use when the goal is sharing methods.

- **External Configuration (Tip 55 — Parameterize Your App Using External Configuration)**: when code relies on values that may change after go-live, or per environment/customer, keep those values outside the app.
  - What goes in: external-service credentials, logging levels and destinations, ports/IPs/cluster names, environment-specific validation parameters, externally set parameters like tax rates, site formatting, license keys.
  - How: static config in flat files (YAML/JSON) or DB tables (DB when structured and customer-editable) — but don't make the parsed structure a global; wrap it behind a thin API. Preferred: **configuration-as-a-service** — config behind a service API, giving sharing across applications with access control, global changes, a specialized maintenance UI, and above all *dynamic* config: components register for update notifications, and no parameter change ever requires stop-and-restart.
  - Failure mode: overconfiguration. One client made every field configurable — 40,000 configuration variables and weeks per small change. And don't push decisions to config out of laziness: if a design choice is genuinely debated, try one way and get feedback.

## Key Concepts

- **Coupling**: any link between things that must then change in parallel; it is transitive, so A coupled to B and C inherits every coupling B and C have.
- **Train wreck**: a chained traversal (`customer.orders.find(id).getTotals().grandTotal = ...`) crossing several levels of abstraction, freezing every hop's implementation.
- **Shy code**: code that only deals with things it directly knows about — the summary property of decoupled systems.
- **Global data**: anything reachable from everywhere — including singletons with instance variables ("it's still just global data; it just has a longer name") and any mutable external resource (database, file system, API); wrap each behind an API you control (Tips 47–48).
- **Event**: a representation that information is available, external (click, stock quote) or internal (search finished, next list element).
- **Stream**: an event sequence treated as an asynchronous collection, unifying synchronous and asynchronous processing behind one API.
- **Bind function**: a function (`and_then`) that unwraps a value-or-error, applies the next transformation only on success, and rewraps — the pipeline's error plumbing.
- **Prefix class**: Simula 67's original inheritance (link CLASS car), one root of the two inheritance schools — Simula's "combining types" (C++/Java) vs Smalltalk's "differential behavior" (Ruby/JS).
- **Dodo-code**: code with hard-wired values that cannot adapt to its environment — and like the dodo, goes extinct.

## Mental Models

- **Think of rigidity as a design axis you're on the wrong end of**: bridges need coupled links to hold shape; software wants the chain-link fence, where any individual link can change and neighbors just accommodate.
- **Think of data as a river, not as little pools**: in a pipeline, data is a peer to functionality (code → data → code → data), free to represent the unfolding progress of the program instead of being locked inside class definitions.
- **Think of an FSM as a table, not a framework**: rows are states, columns are events, cells are next-states — the entire machine is a data structure plus a two-line lookup loop.
- **Use the gorilla test on inheritance**: "you wanted a banana but what you got was a gorilla holding the banana and the entire jungle" (Joe Armstrong) — subclassing drags every ancestor along for the ride.

## Anti-patterns

- **Train wrecks**: each dot bakes implementation knowledge into callers and makes a one-place policy (max 40% discount) impossible to enforce.
- **Singleton laundering**: wrapping globals in `Config.getLogLevel()` adds a little intelligence but you still have exactly one set of data coupling everything; the real fix is Tip 48's API wrap.
- **Naked external resources**: treating the database/file system/API as freely accessible global state — the tell is unit tests that need piles of environment setup code.
- **Inheritance to save typing** (`User < ActiveRecord::Base`) **or to build taxonomies**: the first couples clients to ancestors' internals; the second grows wall-covering hierarchies and dies on multiple inheritance, which most languages won't give you anyway.
- **Framework base-class mandates**: subclassing a supplied persistence/UI base class hands your interface to the framework; delegate instead.
- **One validation god-class with mode flags**: bundle all validations into the business object and flag-control them, and every context pays for every rule; compose per-situation classes from validation mixins.
- **Heavy pubsub without discipline**: you lose the ability to see which subscribers handle a message — the price of the decoupling.
- **Everything-configurable**: 40,000 config variables is a coding nightmare, not flexibility; and config as a dumping ground for decisions you were too lazy to make.

## Code Examples

```java
// Train wreck — five levels of abstraction, anyone can poke totals:
totals = customer.orders.find(order_id).getTotals();
totals.grandTotal = totals.grandTotal - discount;
totals.discount = discount;

// Tell, Don't Ask — one dot of knowledge, one enforcement point:
customer.findOrder(order_id).applyDiscount(discount);
```
What it demonstrates: delegating decisions to the data's owner collapses implicit knowledge and gives business rules a single home.

## Worked Example

**The anagram finder as transformations all the way down.** Requirement: given letters, list all words they can form, grouped by length. Input `"ylvin"` → output `3 => ivy, lin, nil, yin; 4 => inly, liny, viny; 5 => vinyl`.

1. Decompose top-down into four transformations: (1) all letter combinations of three or more letters; (2) the signature of each combination (signature = sorted letters, so all anagrams share one); (3) all dictionary words matching any signature; (4) words grouped by length.
2. Step 1 is itself a pipeline: string → characters → all subsets → keep those with ≥3 elements → back to strings. In Elixir: `word |> String.codepoints() |> Comb.subsets() |> Stream.filter(...) |> Stream.map(&List.to_string(&1))`.
3. Each remaining step is one short function (map to signatures; look up, reject nils, flatten; sort and group_by length), and the main function is nothing but the chain: `word |> all_subsets_longer_than_three_characters() |> as_unique_signatures() |> find_in_dictionary() |> group_by_length()` — "about as close to literate code as you can get."
4. Add reality with the grep variant: `File.read(file_name) |> find_matching_lines(pattern) |> truncate_lines()` where every function passes `{:ok, value}` or `{:error, reason}`. Each transformation pattern-matches: an `:ok` tuple gets processed, anything else is returned untouched — so `Grep.find_all "/etc/koala", ~r/www/` yields `{:error, :enoent}` from the first step with no explicit error checks anywhere downstream.
5. To get the plumbing out of the transformations, define `and_then({:ok, value}, func)` → `func.(value)`, anything else → passed through, and pipe with `|> and_then(&...)`. The transformations become simple value-in, wrapped-value-out functions.

## Key Takeaways

1. Decoupled code is easier to change; coupling is transitive, so audit for its symptoms — wacky cross-module dependencies, "simple" changes that break unrelated things, developers afraid to touch code, meetings everyone must attend.
2. Tell, don't ask, and keep to one dot per access — but exempt genuinely stable things (language libraries) and genuinely top-level concepts (a customer exposing orders).
3. Treat singletons and external resources as the globals they are: if it's important enough to be global, wrap it in an API you control.
4. Reach for a state machine far more often than you do — a transition table plus a lookup loop untangles most event-sequencing messes; escalate to observer, pubsub, then streams as events must cross boundaries and combine over time.
5. Design programs as input → transformations → output before thinking about classes; wrap values in ok/error carriers so failures flow through pipelines without conditional scaffolding.
6. Never pay inheritance tax: interfaces for type polymorphism, delegation for functionality (has-a trumps is-a), mixins for shared methods — pick by intent.
7. Parameterize with external configuration, preferably dynamic behind a service API — but don't make everything configurable, and don't outsource real design decisions to config.

## Connects To

- **Ch2 (Topic 8 The Essence of Good Design)**: ETC is the criterion all five topics here serve; every technique is justified as "easier to change."
- **Ch2 (Topic 9 DRY—The Evils of Duplication)**: train wrecks spread implementation knowledge — the knowledge-duplication DRY forbids; config externalizes single-source facts.
- **Ch2 (Topic 10 Orthogonality)**: decoupling and inheritance alternatives are how you keep components independent in practice.
- **Ch2 (Topic 11 Reversibility)**: this whole chapter is the how-to for the reversible decisions Topic 11 demands.
- **Ch2 (Topic 14 Domain Languages)** and **Ch3 (Topic 16 The Power of Plain Text)**: config formats (YAML/JSON, special-purpose files) are applications of both.
- **Ch3 (Topic 17 Shell Games)**: the Unix pipeline (`find | wc | sort | tail`) is transformation thinking native to the shell.
- **Ch4 (Topic 26 How to Balance Resources)**: transformations that own their open/close steps keep resource balance visible.
- **Ch6 (Topic 33 Breaking Temporal Coupling; Topic 34 Shared State Is Incorrect State; Topic 35 Actors and Processes; Topic 36 Blackboards)**: concurrency escalates this chapter's coupling story — shared state is the global-data problem under parallelism, and actors/blackboards extend event strategies across processes.
