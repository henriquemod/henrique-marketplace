# Chapter 7: Distribution Strategies

## Core Idea
Fowler's First Law of Distributed Object Design — **Don't distribute your objects!** — because an in-process call is orders of magnitude faster than an inter-process one; scale by clustering whole applications across nodes, and where a process boundary is unavoidable, cross it through a deliberately coarse-grained facade.

## Frameworks Introduced
- **First Law of Distributed Object Design ("Don't distribute your objects")**: Never scatter an application's fine-grained classes across processing nodes for "performance."
  - When to use: Every time an architect proposes putting customers, orders, products, and deliveries on separate boxes so components can be load-balanced independently.
  - How: (1) Put all classes in a single process. (2) Run multiple copies of that whole process on different nodes (clustering). (3) Keep fine-grained interfaces internally. (4) Fight "like a cornered rat" to eliminate every proposed process boundary; minimize and explicitly mark the ones that remain.
  - Why it works / failure mode: Local calls stay fast and the programming model stays simple, while clustering delivers the multi-processor utilization the distributed design falsely promised. The failure mode of ignoring it: a chatty system that's slow, hard to build and deploy, and awkward to modify.
- **Remote Facade (388)**: A coarse-grained object at the distribution boundary whose sole job is to provide a remote interface over fine-grained objects — it does no real work itself.
  - When to use: At every unavoidable process boundary around your domain layer.
  - How: Design bulk methods (get-address-details / update-address-details instead of per-field accessors) that minimize round trips; keep it a mere facade so in-process callers can still use the fine-grained objects directly. Never make a remote call transparent — developers must see they're paying that cost.
- **Data Transfer Object (401)**: A bundle of all the data the client needs for one call, since you can't send domain objects tangled in a web of fine-grained local references.
  - When to use: Hand in hand with Remote Facade — coarse-grained methods need coarse-grained payloads.
  - How: Copy the needed data into an object that appears on both sides of the wire and references only other DTOs and fundamentals (strings, etc.). (The Java community's "value object" term for this clashes with Fowler's Value Object (486).)
- **Object migration via Lazy Load (200)**: A broker moves objects across the wire on demand instead of lazy-reading from a database.
  - When to use: Rarely in application code; some O/R tools (e.g., TopLink) offer it with reportedly good results.
  - How: Same trigger mechanics as Lazy Load, with the risk being an explosion of hidden remote calls.

## Key Concepts
- **Fine-grained interface**: Many small methods (getCity, setState) — the right OO style *inside* a process, where calls are cheap and flexibility wins.
- **Coarse-grained interface**: Few bulk methods designed to minimize call count — awkward to program against, mandatory across process boundaries.
- **Transparency**: Middleware letting callers ignore whether a callee is local or remote — valuable for many things, but performance can never be made transparent.
- **Clustering**: Running several copies of the same complete application on different nodes — the right way to use multiple processors.
- **Distribution boundary**: A place where separate processes must talk; each one reshapes the surrounding design to minimize remote calls ("every remote call travels on the cyber equivalent of a horse and carriage").
- **"Parsimonious with object distribution"** (Colleen Roe): the overriding theme — sell your favorite grandma before adding a distribution boundary.
- **XML over HTTP / SOAP**: Cross-platform, firewall-friendly remote interface carrying lots of structured data per round trip — at a real marshalling cost versus binary mechanisms.

## Mental Models
- Think of **every remote call as two orders of magnitude slower than a local call** (more across the network) — interface granularity must follow call cost, so an object's *location possibilities* dictate its interface design.
- Think of **clustering as the answer to "how do I use multiple processors?"** — copy the whole process, don't slice the object model.
- Use **explicit boundaries over transparent ones**: keeping Remote Facade as the only coarse-grained surface makes the distribution policy visible; anyone in-process uses fine-grained objects and knows it.
- Prefer **the platform's binary remoting when both ends share a platform, XML web services only across platforms, and asynchronous messaging over synchronous RPC wherever you can** — Fowler's stated preference for the future of web services.

## Anti-patterns
- **Distribution by class**: separate remote components for Customer, Order, Product, Delivery "so we can load-balance" — the recurring design-review presentation that "sucks like an inverted hurricane"; it multiplies remote calls and cripples the very performance it promises.
- **Trusting vendor transparency**: "you only pay for remote calls when you need one" dodges the real issue — any *possibly*-remote object needs a coarse-grained interface, poisoning the programming model everywhere.
- **Coarse-graining everything as a fix**: even with coarse interfaces on every remotable class you still get too many remote calls plus a system that's awkward to modify — the boundary count is the problem, not just the interface style.
- **DTOs referencing domain objects**: a Data Transfer Object crossing the wire must not reference anything unshared — only other DTOs and fundamentals.
- **XML interfaces between same-platform systems**: marshalling everything into XML structures and strings adds real overhead for nothing but "a jazzier set of acronyms" — use the native remoting mechanism instead.

## Reference Tables

Unavoidable distribution boundaries (minimize everything else):

| Boundary | Why it's forced | Mitigation |
|---|---|---|
| Client ↔ server | Desktops and shared data repositories are different machines | Classic client-server protocols |
| Application server ↔ database | Stored-procedure-only apps are usually impractical | SQL is already a remote interface designed to minimize cost |
| Web server ↔ application server | Best avoided (run in one process), but "all things aren't always equal" | Keep them co-processed when possible |
| Vendor package boundary | Third-party software runs in its own process | Hope for (or demand) a coarse-grained interface |
| Splitting your own app server | Genuine cases exist — after selling every grandparent | Remote Facade + Data Transfer Object, coarse-grained components |

Remote interface style selection:

| Situation | Choice |
|---|---|
| Same platform both sides | Platform's native binary remoting — XML buys you nothing |
| Different platforms | XML over HTTP (SOAP): structured bulk data, universal parsers, firewall-friendly |
| Need HTTP for browsers *and* rich remote API | Layer HTTP interface over an OO interface — extra complexity, only if needed |
| You can choose the interaction style | Asynchronous, message-based over synchronous RPC — the best use of web services |

## Worked Example
The design-review vignette: a proud architect presents an ordering system with customers, orders, products, and deliveries as separate remote components on separate nodes — "Performance, of course: if one component gets too busy we add boxes and load-balance." Fowler's dissection: fine-grained inter-object collaboration now crosses process boundaries, where each call is orders of magnitude slower; making it tolerable demands rewriting every interface into awkward bulk operations, and even then the call volume kills performance. The fix inverts the picture — cluster the *whole* application on all those nodes, keep every call local and fine-grained, and if a web/app split is truly required, wrap the domain layer in a Remote Facade shipping Data Transfer Objects.

## Key Takeaways
1. Don't distribute your objects — cluster whole-application processes instead.
2. Interface granularity follows call cost: fine-grained inside a process, coarse-grained across any boundary that could be remote.
3. Enumerate your forced boundaries (client/server, app/database, package, occasionally web/app) and eliminate every optional one — be parsimonious with object distribution.
4. At each surviving boundary, pair Remote Facade with Data Transfer Object, and keep the facade thin so in-process code retains fine-grained access.
5. Never let middleware make remote calls invisible — the one thing you don't want transparent is a potential remote call.
6. Reserve XML web services for cross-platform integration, not for decomposing one application; prefer asynchronous messaging where possible.

## Connects To
- **Ch 5/Ch 6**: Clustering choices here interact with session migration and server affinity from Session State, and with application-server concurrency models.
- **Ch 8**: Putting It All Together — "run everything in one process if you can; otherwise Remote Facade + Data Transfer Object" is the distribution advice repeated in the decision guide, including the First Law's warning against slicing apps into web services.
- **Ch 15 (Distribution patterns)**: Full write-ups of Remote Facade (388) and Data Transfer Object (401).
- **Ch 11 (O/R Behavior)**: Lazy Load (200) — reused here as the mechanism for object migration across the wire.
