# Chapter 17: Session State Patterns

## Core Idea
Session state has to live somewhere — on the client, in server memory/serialized form, or as committed rows in the database — and each home trades off scalability, failover, security, and programming effort differently. Pick by data volume, clustering needs, and how much your platform does for free.

## Frameworks Introduced

- **Client Session State**: Stores session state on the client.
  - When to use: Small amounts of session data (a few fields), or when you want fully stateless servers for maximal clustering and failover resiliency. Almost always used at least for the session ID, even in server-oriented designs.
  - How: Rich client — hold state in nonvisual objects (a Data Transfer Object or domain model), not UI fields. HTML client — three mechanisms: (1) URL parameters (easiest for tiny data; size-limited; breaks bookmarks), (2) hidden fields (`<input type="hidden">`; serialize state into it per response, read back per request; XML or a text encoding; visible in page source; lost if you navigate to pages that don't carry it), (3) cookies (automatic round-trip; size-limited; can be disabled; single-domain only). Ship complex data via *Data Transfer Object (401)*.
  - Why it works / failure mode: It reacts perfectly to server failure — nothing server-side to lose. But its costs grow exponentially with data volume (transfer time every request), and everything sent to the client can be read and altered: encrypt or send nothing sensitive, and completely revalidate whatever comes back.

- **Server Session State**: Keeps the session state on a server system in a serialized form.
  - When to use: When simplicity wins — often zero programming, especially if in-memory sessions suffice or your app server handles persistence/clustering for you. Prefer it when session data doesn't convert easily to tabular form.
  - How: Simplest form — an in-memory map of session objects keyed by session ID. To handle memory pressure, serialize the session as a memento to persistent storage: binary serialization (easy, compact, but not human-readable and fragile across class-version changes) or text/XML (wordier, needs code). Store on the app server (file system or local DB — no clustering/failover) or somewhere shared — ironically often a database session table holding a *Serialized LOB (272)* keyed by session ID. Reap abandoned sessions with a daemon, or use Kai Yu's rotation trick: partition the session table into twelve segments, rotate every two hours, wipe the oldest.
  - Why it works / failure mode: Its whole appeal is programming simplicity; the failure mode is basic in-memory form loses everything on server crash and forces server affinity. The boundary with Database Session State is exactly the point where you convert the data to tabular form.

- **Database Session State**: Stores session data as committed data in the database.
  - When to use: When you want stateless server objects (pooling, easy clustering) and straightforward failover, and can afford a DB read/write per request. Obvious choice if you can treat all data as record data — then you lose nothing in effort or performance (with server-object caching).
  - How: Each request pulls session data by session ID (client holds just the ID/keys), works, saves back. Separate pending from record data: (1) a pending field per row — session ID as the pending marker beats a boolean, but every query needs a `sessionID is not null` filter or a view (invasive); (2) separate pending tables — exact clones of the real tables plus a session ID column, promoting rows to real tables on commit (less invasive, but mapping code needs table-selection logic). Skip integrity/validation rules on pending data, enforce on commit. Clean up canceled/abandoned sessions via session ID plus a timeout daemon tracking last-interaction time.

## Key Concepts

- **Session state**: Data local to one user's interaction that shouldn't affect the rest of the system until the session commits.
- **Pending vs. record data**: Pending data is session-local (an in-progress order); record data is committed and visible to all queries (revenue reports must not see pending orders).
- **Server affinity**: When session data lives in one server's memory, every request in that session must route to that server — the enemy of clustering.
- **Session ID**: The minimal Client Session State; make it random (or hash it) to resist session stealing.
- **Session stealing**: A malicious user altering their session ID hoping to grab someone else's session.
- **Passivation**: Serializing a session out of memory to persistent storage to free resources, reactivating on demand.
- **Serialized LOB (272)**: A blob column holding a serialized object graph — the storage form for persisted Server Session State.
- **Statelessness**: Servers that hold no per-session state pool and cluster trivially; the state has to go to the client or the database instead.
- **Pending tables**: Clone tables (same field names + session ID) that hold in-progress data until promoted to the real tables.

## Mental Models

- **Follow the data volume**: Client Session State's costs grow exponentially with data size — a few fields ride free in a cookie; a shopping cart's worth does not.
- **The boundary is tabularization**: Serialized blob in a session table = Server Session State; data converted to real tabular form = Database Session State. The line is arbitrary but that's where Fowler draws it.
- **Treat the client as hostile storage**: Anything you send out can be read and altered — hidden fields are hidden from the page, not from view-source. Revalidate everything that comes back.
- **The best session state is none**: If you can design so all data is record data committed each request, Database Session State costs you nothing extra. Explicit pending data is the fallback, not the goal.

## Anti-patterns

- **"Always use stateless session beans, they're faster"**: Fowler calls this hogwash — load-test first; ThoughtWorks found no stateful-bean problems at a couple hundred concurrent users. If stateful is easier and fast enough, use it.
- **Storing rich-client state in UI fields**: Fowler would "drink Budweiser rather than do that" — use nonvisual objects (DTO or domain model).
- **Trusting round-tripped client data**: Assuming what came back equals what went out; fingers pry as well as eyes.
- **Boolean isPending flag**: Works, but a session-ID pending field is strictly better — it finds all of a session's data; still invasive either way since every consumer must filter it.
- **Cleanup daemon hammering the session table**: Aged-session sweeps cause contention; prefer the rotating-segment scheme.
- **Guessable session IDs**: Invites session stealing; randomize or hash.

## Reference Tables

| Concern | Client Session State | Server Session State | Database Session State |
|---|---|---|---|
| Server statelessness / clustering | Excellent — server fully stateless | Poor by default (server affinity); needs shared storage or vendor support | Good — stateless server objects, easy pooling |
| Failover | Nothing to lose server-side (client crash loses all, users expect that) | Lost on crash unless passivated to shared store | Straightforward — state survives in DB |
| Performance | Transfer cost every request; prohibitive as data grows | Fast in memory; activation cost when passivated | DB read/write per request; caching cuts reads, writes remain |
| Security | Worst — client data readable and alterable; encrypt or revalidate | Server-side, safer | Server-side, safer |
| Programming effort | Low for small data; serialization + revalidation otherwise | Lowest — often zero, platform does it | Highest — pending-data handling, cleanup, rollback |
| Size limits | URL/cookie/hidden-field limits | Server memory / disk | Effectively none |

Platform notes: Java — http session (simple, server affinity unless vendor shares it) vs. stateful session bean (EJB container handles passivation; WebSphere can serialize to a DB2 BLOB for cross-server access) vs. entity bean holding a Serialized LOB. .NET — built-in session state; switch in-process ↔ state service (any machine on the network) purely in the configuration file, no code change.

## Worked Example
An order-entry session against orders/order-lines tables under Database Session State: an in-progress order must not appear in book-availability or daily-revenue queries. Option one, add a sessionID pending field to the orders row — now every query in every application touching that table needs `sessionID is not null` (or a view). Option two, create pending_orders/pending_order_lines as exact clones plus a session ID column; save in-progress work there, promote to the real tables on confirmation, skip integrity rules until promotion. Rollback of *updates* to existing records is the hard part — either declare updates immediately committed (simple, often matches users' mental model) or copy modifiable rows into pending tables and commit back at session end. If the pending tables end up read only by session-handling objects, stop tabularizing and use a Serialized LOB — you've crossed back into Server Session State.

## Key Takeaways
1. Every design uses at least a sliver of Client Session State — the session ID — so secure it (random or hashed).
2. Choose by data volume and platform help: tiny data → client; simple apps with vendor-supported clustering → server; heavy clustering/failover needs or naturally tabular data → database.
3. Server Session State's simplicity evaporates exactly when you roll your own clustering/failover — check what your app server gives you before committing.
4. The Server/Database boundary is whether the persisted form is a serialized blob or real tables; let how the data is *read* decide (only session objects read it → blob).
5. Never trust data that round-tripped through the client; encrypt or revalidate completely.
6. Don't cargo-cult "stateless beans are faster" — measure under your real load before paying the complexity.
7. The cheapest session-state strategy is designing it away: commit everything as record data each request when you can.

## Connects To
- **Ch 6 (Session State)**: The narrative companion — the stateless-vs-stateful discussion and how to choose among these three patterns.
- **Ch 12 (O-R Structural Patterns)**: *Serialized LOB (272)* is the storage vehicle for persisted Server Session State and blob-form pending data.
- **Ch 15 (Distribution Patterns)**: *Data Transfer Object (401)* carries Client Session State over the wire.
- **Ch 9 (Domain Logic)**: Stateless server objects enabled by Client/Database Session State pair naturally with Transaction Script and pooled service layers.
