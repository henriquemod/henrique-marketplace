# Chapter 18: Adaptation

## Core Idea
A system's true birth is launch day — "a system that cannot adapt to its environment is stillborn." Since 40–90% of a system's lifetime cost comes after release 1.0, design at every scale (objects, schemas, protocols, enterprise) to lower the activation energy of change, and make releases so cheap and routine that each change is *exoeconomic* — releasing more cash than it consumes.

## Frameworks Introduced

- **Zero-Downtime Deployment (Expansion → Rollout → Cleanup)** — break a release into phases so versions N and N+1 coexist safely instead of taking "planned downtime" (which at $10,000/hour of downtime cost makes a four-hour deployment a $40,000 event, on the calendar or not).
  - When to use: any redundant, always-on system — redundancy is ironically *why* releases seem to need downtime, because during rollout some servers run old code and some new, and external references (database, web services, search engines, URLs to CSS/JS/media) create version conflicts.
  - How:
    1. **Expansion** — add new stuff early, forward-compatible with the old code. Version your static-asset URLs (`/static/1.1/styles.css` → deploying `/static/1.2/styles.css` conflicts with nothing). Give each web-service revision a new endpoint name and each remote-object revision a new interface name (numeral suffix); one implementation class can serve multiple interfaces if changes only add/remove methods — semantic changes need an adapter or extracted superclass. Socket protocols carry a version identifier; update receivers before senders, and receivers support multiple versions (or run separate load-balancer service pools on different ports per version). Database: add new tables and columns now; columns destined to be NOT NULL are added *nullable* (old code can't fill them); do **not** add referential-integrity constraints yet (old code would violate them); use **bridging triggers** to fill new structures from old-version writes and old structures from new-version writes (the forward migration script shows how); update stored procedures to fill new data when invoked by old code. Precondition: every INSERT/UPDATE names its columns explicitly and nothing does `SELECT *` — trivial if consistent from the beginning (ORMs generate this), hopeless to retrofit at release time.
    2. **Rollout** — with expansion done, deploying the new code is trivial and unhurried: hours to days, letting a couple of servers "bake" on the new code a day or more; optionally keep two load-balancer service pools so session failover stays within the same code version; no time pressure means orderly clean shutdown and start-up.
    3. **Cleanup** — after the release is accepted: remove bridging triggers, extra service pools, old static files; drop unused columns/tables; convert columns to NOT NULL and add referential-integrity constraints (warning: DB-enforced constraints can cause problems for the ORM layer).
  - Why it works: it requires only a small bit of up-front architecture plus dev/ops collaboration (the rarity of which is why it seldom happens), and it removes the pressure that makes releases arduous, unique, and therefore rare — the vicious cycle where painful releases discourage frequency, and infrequency makes each one more painful.

- **Protocol Versioning (independent endpoint change)** — design every inter-system protocol so either endpoint can change independently.
  - When to use: any interface — raw sockets, CORBA/DCOM/RMI, XML over HTTPS, or file exchange. The language will inevitably change; simultaneous upgrade of both endpoints means downtime for both, and once a system develops the usual spiderweb of integrations, the change calendar becomes untenable — a two-week agile team gets throttled to the slowest partner's quarterly cycle (Goldratt's Boy Scout hike from *The Goal*).
  - How: support an overlap window in which one side speaks and understands both version N and N+1 until the other side upgrades. Sockets: version in the early handshake — and keep the handshake so simple it never needs to change, because changing *how* the version is sent is next to impossible. Remote objects: expose multiple interface definitions bound to different names. XML: carry the version in the document (harder internally, especially with XML-to-object mappers like JAXB — a reason to avoid them). File formats: no handshake exists, so accept and generate old formats on demand and auto-detect format on input; when semantics change, define how old versions are *interpreted*, not just mapped. Use a Test Harness to verify every supported version combination.

- **Form Follows Failure** — Petroski's rule of design evolution (*The Evolution of Useful Things*): designs change because of what early versions do *poorly*, not what they do well; each release fills gaps (features) or files down bumps (defects). Pair with the activation-energy economics: if the cost of a change (design + development + testing + **release**) exceeds its value, the rational choice is not to make it — so drive release cost toward zero.

## Key Concepts
- **Activation energy of change**: total cost to change the system — implementation cost plus the hidden, routinely unbudgeted cost of releasing; the chapter's target for reduction.
- **Exoeconomic change**: by analogy to exothermic reactions — a change that releases more money than it consumes.
- **Dependency injection**: components interact through interfaces and never instantiate each other; an external agency wires the application from loosely coupled parts — enabling localized change and unit testing (distinct from general Inversion of Control, which is the framework-calls-application property).
- **Interface width**: the number of behaviors one class requires of another — the modern, behavioral measure of coupling; the more distinct the subsets of a class's public methods used by different callers, the easier the class is to change later.
- **Crystal (of objects)**: a cluster of objects that can exist only in tight collaboration; small crystals = malleable software, large crystals encourage cracks, and an object playing roles in multiple design patterns bridges crystals into a bigger one — at the limit, a "crystal palace" where nothing can move: beautiful, baroque, and dead.
- **Agile database**: a schema designed to change — because if it won't, programmers will invent around it (overloaded columns, type indicators, XML packed into CLOBs, code-only relationships with no referential integrity, enum-only reference tables), spreading semantic pollution to every consumer.
- **Schema version table**: a single-row, one-column table holding the structure revision; apps check it at start-up and, per Fail Fast, refuse to start on a mismatch; bump it for changes in *interpretation* too, not just structure (also triggers automated migrations, à la Rails).
- **Loose clustering**: the loss of one instance matters no more than one tree in a forest — no differentiated roles, no start-up ordering requirements, members ignorant of each other's identities.
- **Core four**: the resources operations expects every new release to demand more of — CPU, memory, storage, bandwidth.
- **Assume positive intent**: an ops manager's rule for release-frequency conflicts — sponsors see revenue, developers see improvement, operations sees new failure modes and risk; all are correct about the same release.

## Mental Models
- **Think of objects as bricks vs jigsaw pieces**: a 2D `Point` needs no external context — a brick, stackable anywhere; a `Customer` collaborating with `Account`, `Address`, `CreditCard`, and a `PersistenceManager` is a many-dimensional puzzle piece whose knobs and sockets must match exactly. Coupling affects adaptation more than cohesion; extract responsibilities (e.g., persistence) to shrink the crystal.
- **Think of the enterprise as an ecosystem, not a machine**: mechanistic top-down architectures (Zachman, TOGAF) rest on two flawed assumptions — that the architecture can ever be finished and that the organization can hold back time while it's defined. Ecosystems (e.g., seven partially interoperable SAP ERPs, each with its own food sources and symbionts) are inefficient but robust, and each inhabitant adapts independently. Any monoculture strategy — one integration technology, one corporate-standard language — is doomed to be a costly failure.
- **Judge every architecture by one criterion**: "Does it make IT better at responding to its users' needs?" Let enterprise architecture *emerge* from patterns of interaction among systems, resolved from forces in tension (budget, schedule, features, costs, mastery, friction) — not anarchy, but not the matrix-filling utopia either.
- **Releases should be as big an event as getting a haircut**: frequent releases force you to get good at deployments and speed the feedback loop; slowing the release calendar because releases hurt is going to the dentist less because it hurts.
- **To a user, down is down**: computing availability on unplanned downtime only is a dodge — 99.5% "availability" can hide five hours of change windows; users know only their own calendars.

## Anti-patterns
- **Integration databases**: "don't do it! Seriously! Not even with views. Not even with stored procedures." Other systems reaching into your database violate encapsulation, bypass vital application logic (illegal/unreachable states), leave the owner unable to trust its own rows, and make the schema a nexus of rigidity that every consumer must upgrade around simultaneously — so it simply never changes. Instead: wrap a web service around the data, make it redundant behind a virtual IP, and test-harness its failure modes. For bulk needs, question the immediacy (analysis latency usually makes an hourly snapshot just as timely), then use ETL under a quota with a select-only ID, materialized views, or SAN-level business-continuance volumes.
- **Version-locked systems / the big-bang ESB**: tight coupling means every system must change when any counterpart changes; an ESB protocol change requiring simultaneous upgrade of every mission-critical system will never happen — the ESB ossifies or gets subverted, just like the frozen schema at smaller scale.
- **Unique cluster-manager nodes**: WebLogic and WebSphere both violate loose clustering with differentiated nodes whose loss damages the whole service.
- **Member-to-member knowledge in clusters**: knowing every peer's identity creates an O(N²) change requirement and one-to-many communication patterns that are capacity killers — broadcast (e.g., cache invalidation) belongs on a publish/subscribe topic or command queue.
- **Crystal palaces / pattern-count-as-quality**: measuring design quality by how many patterns it employs (against Gamma et al.'s explicit caution) overloads pattern roles onto single objects until the code base is one giant rigid rock that developers tiptoe through.
- **Rushing an arbitrary release date**: a 4 p.m. go/no-go that votes thumbs-up while QA says testing hasn't passed jeopardizes customers for a date picked months earlier — customers don't know your release calendar and care only that the system works.
- **Skipping unit tests on hard-to-test objects**: difficulty testing signals excessive external context; the fix is to reduce the context (making the object more malleable), not to stop testing.

## Reference Tables
Direct release costs routinely missing from budgets (labor in the run-up, besides testing):

| Area | Tasks |
|---|---|
| Configuration management | release branch, labeling the code base, release build |
| Documentation | release notes, new/updated training materials |
| Marketing communications | updated materials, internal/external announcements |
| Deployment | planning, executing, verifying |
| Support | emergency bug fixes, monitoring updates, run-book updates |

Largest *indirect* cost: downtime during the release itself.

## Worked Example
**Zero-downtime schema change, end to end.** Release N+1 needs a new NOT NULL column with referential integrity, populated from existing data. *Expansion (days before rollout)*: add the column as nullable, no constraints; write the forward migration script to backfill it; install a trigger that fills the new column whenever old-version code INSERTs a row, and a mirror trigger filling the old structure when new-version code writes — both versions now produce data both can read. This only works because every statement already names its columns (ORM-generated SQL, no `SELECT *`). *Rollout (hours to days)*: deploy new code gradually; let two servers bake for a day; two load-balancer pools keep sessions failing over within their own version; shut old servers down cleanly — no pressure, no downtime. *Cleanup (after acceptance)*: drop the triggers and the extra pool, convert the column to NOT NULL, add the referential-integrity constraint (watching for ORM conflicts), drop superseded columns and old `/static/1.1/` assets. Contrast case: Nygard's favorite retailer's release "rivals a NASA launch sequence" — afternoon to the wee hours, originally 20+ people with active roles — so they release a handful of times a year, each release unique, each needing fresh planning, each more painful: the cycle zero-downtime phasing exists to break.

## Key Takeaways
1. Launch is the beginning: systems either adapt to their environment or decay until costs outweigh benefits and they die; budget for the 40–90% of cost that comes after 1.0.
2. Lower the activation energy of change at every level — DI through interfaces, small object crystals, refactoring + unit tests + TDD/YAGNI, schemas designed to migrate — so changes stay exoeconomic.
3. Put a version number in every schema (and bump it for semantic changes); Fail Fast at start-up on mismatch rather than corrupting data at runtime.
4. Cluster loosely: depend on service names/virtual IPs, never on individual instances; no unique roles, no start-up ordering, no peer rosters; broadcast via pub/sub.
5. Version every protocol and file format so either endpoint upgrades independently; keep the version-handshake itself frozen-simple; never integrate through another system's database.
6. Judge enterprise architecture solely by whether it makes IT respond better to users' needs; distrust top-down monoculture utopias — ecosystems beat machines.
7. Make releases haircut-sized: automate, standardize, remove people from the process, and use expansion/rollout/cleanup phasing to deploy with zero downtime — never risk customers for an arbitrary date.

## Connects To
- **Ch17 (Transparency)**: the closed feedback loop demands frequent releases, and its improvements are only accurate when the loop runs fast — adaptation is what you do when transparency reveals the need.
- **Ch5 (Stability Patterns)**: Fail Fast governs schema-version checks; Test Harness verifies protocol-version combinations; Steady State thinking applies to old assets and columns awaiting cleanup.
- **Ch14 (Operations / start-up and shutdown)**: unhurried rollout depends on clean shutdown and start-up practices.
- **Ch4 (Stability Antipatterns)**: integration databases and version-locked systems are enterprise-scale tight coupling — the same disease as blocked threads, at organizational scale.
- **Modern equivalent**: expansion/rollout/cleanup is today's expand/contract (parallel change) migration pattern; versioned URLs are asset fingerprinting/CDN cache-busting; the release argument became continuous delivery, blue-green and canary deployments; "integration databases — don't do it" became a founding rule of microservices (database-per-service).
