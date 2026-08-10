# Chapter 6: Session State

## Core Idea
The stateless-versus-stateful server debate hides the real issue: some sessions are *inherently* stateful (a shopping cart is a stateful business transaction), so the question is never whether to have session state but where to keep it — client, server memory, or database — each with distinct trade-offs.

## Frameworks Introduced
- **Client Session State (456)**: Store session data on the client — URL encoding, cookies, hidden form fields, or objects in a rich client.
  - When to use: Session IDs always (some client-held identifier is needed even with the other patterns), and full session data only when it's very small.
  - How: Serialize the state into the request/response cycle so every request carries it; encrypt or sign it, since a malicious user can otherwise edit it ("name your own price").
  - Why it works / failure mode: Abandoned sessions cost nothing — the user disappears and the state goes with them; survives server crashes. Fails on size: every request must transfer *all* state the server needs (one team's session was "three Shakespeare plays worth"), and it dies with a client crash.
- **Server Session State (458)**: Hold session data in server memory between requests, optionally serialized to a durable store (local file system or shared data source keyed by session ID).
  - When to use: Fowler's default preference — least development effort, state is immediately usable; best for sessions with lots of data per request (e.g., a leasing system).
  - How: Keep session objects in memory; for resilience, memento them to a remote store; implement automatic timeout to reap abandoned sessions.
  - Why it works / failure mode: Cheapest to build and fastest to use. Fails on clustering: only the machine holding the state can easily find it, forcing server affinity — which, with proxy-shared IPs, can dump all AOL traffic on one server.
- **Database Session State (462)**: Break session data into tables and fields and store it in the database like ordinary data.
  - When to use: Many mostly-idle users with little data each (public retail), or when you need failover and clustering and can't store remote mementos.
  - How: Persist working state to session-owned tables each request; the hard, ongoing cost is keeping session data *isolated* from record data so other sessions never see uncommitted work.
  - Why it works / failure mode: Survives client crash, server crash, and network loss. Fails on effort and latency — every request pays a database round trip plus transformation, and isolating pending data from record data is continuous work.

## Key Concepts
- **Stateless server**: Not an object without fields, but one that retains no state *between requests* — field values are undefined at each method invocation.
- **Session state**: Data relevant only to one session's in-flight business transaction; it must persist between requests for correct behavior.
- **Record data**: Long-term persistent data in the database, visible to all sessions; session state becomes record data only on commit.
- **Session cache**: Data a session holds purely for performance — losing it doesn't break correctness, so it is *not* session state.
- **Session migration**: Letting any server handle any request of a session (better load balancing, needs shareable state).
- **Server affinity**: Forcing all of a session's requests to one server — simpler for in-memory state, but can badly skew load behind proxies.
- **Stateful business transaction**: A user interaction (shopping cart, policy edit) whose meaning spans requests — the root cause forcing state somewhere.

## Mental Models
- Think of **statelessness as pooling leverage**: 100 users pondering pages need 100 stateful objects but only ~10 stateless ones — the more idle users, the more statelessness pays. That's why it rules high-traffic web sites.
- Think of **session state as an uncommitted business transaction**: it has quasi-ACID expectations, and it's *allowed* to violate validation rules mid-flight — it only has to be legal at commit.
- Use the **isolation lens from Chapter 5**: two people editing the same policy, or a risk value silently invalidated by someone else changing the customer's zip code mid-session, are the same offline-concurrency problems wearing session clothes.
- Decide by **workload shape**: many idle users + small state → Database Session State performs fine; heavy data per request → Server Session State avoids schlepping masses of data in and out of the database.

## Anti-patterns
- **Pretending everything can be stateless**: a stateful business transaction implies a stateful session — you can implement it on stateless servers, but you can't wish the state away ("we can't avoid the state unless we stay poor").
- **Unprotected Client Session State**: unencrypted client-held data is user-editable — a direct integrity and security hole.
- **Letting session data leak into record data**: with Database Session State, uncommitted, possibly invalid working data sitting in shared tables breaks session isolation unless you actively fence it off.
- **Ignoring the abandoned-session problem**: B2C users don't cancel, they vanish — server- and database-held state needs timeout-based cleanup or it accumulates forever.
- **Mixing all three stores casually**: combinations are legal but you're never sure which state lives where; keep the mix minimal (typically: session ID on client + one server-side store).

## Reference Tables

| Concern | Client Session State (456) | Server Session State (458) | Database Session State (462) |
|---|---|---|---|
| Bandwidth per request | All state every request — small state only | None | None |
| Security/integrity | User can tamper unless encrypted | Safe | Safe |
| Responsiveness | State present but needs re-forming | Immediately usable | DB fetch + transform each request |
| Clustering / migration | Trivial (state travels with request) | Hard — server affinity or remote mementos | Natural |
| User abandons session | Free — nothing to clean | Needs timeout reaping | Needs timeout reaping |
| Client crash | Lost | Survives | Survives |
| Server crash | Survives | Only if backed up off-box | Survives |
| Development effort | Transform code both ways | Lowest | Highest (mapping + isolation work) |

Fowler's preference: Server Session State with remotely stored mementos for crash survival; Client Session State for session IDs and tiny data; Database Session State only when you need failover/clustering and can't store remote mementos.

## Worked Example
The book-lookup server: a servlet takes an ISBN from a URL, pulls title and price from the database into fields, runs logic to pick reviews, renders HTML — then the field values become useless; the next ISBN is a fresh story. That's stateless: fields exist, but nothing survives between requests, so ten pooled objects serve a hundred slow-clicking users. Now add "track all ISBNs this client visited": the list must persist between requests, the object becomes stateful, and you need one object per user with 90% of them idle. Scale the same reasoning to the shopping cart — an inherently stateful business transaction — and you're forced into choosing one of the three storage patterns rather than avoiding state.

## Key Takeaways
1. Identify which interactions are inherently stateful business transactions first; only then debate storage — statefulness is a property of the interaction, not the server technology.
2. Default to Server Session State (with remote mementos if you need crash survival); it's the cheapest to build and fastest to use.
3. Keep a session ID in Client Session State no matter what; put full state there only when it's small, and always protect it from tampering.
4. Choose Database Session State when failover and clustering dominate — and budget real effort for isolating pending session data from record data.
5. Distinguish session state (needed for correctness) from session cache (droppable) — only the former constrains your architecture.
6. Plan for the user who silently disappears: automatic timeouts for any server-side store.
7. Session state legitimately violates business validation until commit — design validation to enforce rules at business-transaction commit, not on every intermediate request.

## Connects To
- **Ch 5**: Concurrency — session state is the data of an in-flight business transaction; its isolation problems (concurrent edits, inconsistent reads like the zip-code/risk-value case) are solved with that chapter's offline lock patterns.
- **Ch 7**: Distribution Strategies — clustering and session migration decisions here interact with where processes run and what crosses the wire.
- **Ch 17 (Session State patterns)**: Full write-ups of Client Session State (456), Server Session State (458), Database Session State (462).
