# Chapter 4: Encoding and Evolution

## Core Idea
Rolling upgrades mean old and new code, and old and new data formats, *always coexist* — so every byte that crosses a process boundary (disk, network, queue) must be encoded with both **backward compatibility** (new code reads old data) and **forward compatibility** (old code reads new data).

## Frameworks Introduced
- **Backward / forward compatibility**: the central definition.
  - *Backward*: newer code can read data written by older code (usually easy — you know the old format).
  - *Forward*: older code can read data written by newer code (harder — old code must *ignore what it doesn't know without destroying it*).
  - When to use: every schema change, API change, message format change; the requirement follows from rolling upgrades and from databases where "data outlives code."
- **The encoding-format decision ladder**:
  1. *Language-built-in serialization* (Java Serializable, Ruby Marshal, Python pickle) — never for anything long-lived: language lock-in, security holes (decoding instantiates arbitrary classes), no versioning, bad performance.
  2. *Textual formats* (JSON, XML, CSV) — fine for interchange where human readability matters; beware: numbers (XML/CSV can't distinguish number from numeric string; JSON mangles integers > 2^53 — Twitter ships tweet IDs twice, as number and string), no binary strings (Base64 hack, +33% size), optional and complicated schema languages.
  3. *Binary schema-driven formats* (Thrift, Protocol Buffers, Avro) — compact, precise, with defined evolution semantics; the right choice for internal data flows.
- **Thrift/Protobuf evolution rules (field tags)**: each field has a numeric tag; names can change freely, **tags never can**.
  - Add a field: new tag; old code skips unknown tags (forward); new code reads old data lacking it (backward) — *therefore new fields after initial deployment cannot be `required`*.
  - Remove a field: only ever remove `optional` fields, and never reuse the tag number.
  - Datatype changes: risky (e.g. int32→int64 is backward- but not forward-safe — old code truncates).
- **Avro's writer's/reader's schema resolution**: no tags in the data at all — just concatenated values; instead, the *writer's schema* (what encoded it) and *reader's schema* (what the app expects) are **resolved at decode time** by field name; defaults fill gaps.
  - Rules: add/remove only fields *with default values*; changing a field name is backward- but not forward-compatible (use aliases).
  - Where the writer's schema lives: version-numbered in a schema registry (Kafka), once at the head of a big file (Hadoop), per-connection negotiation (RPC).
  - Why it exists: friendliest to *dynamically generated* schemas — dump a database to Avro by generating the schema from the current relational schema; no tag bookkeeping (contrast Thrift/Protobuf, where a schema generator would have to assign tags forever carefully).
- **The merits of schemas**: compactness (omit field names), documentation that *cannot drift* (it's required for decoding), a registry that checks compatibility *before* deployment, and codegen for static-typing benefits — "the same kind of flexibility as schema-on-read, plus better guarantees."
- **The three modes of dataflow**, each with its own compatibility geometry:
  - *Through databases*: "sending a message to your future self" — data outlives code; both compatibilities needed; beware old code rewriting a row and *dropping fields it didn't know* (preserve unknown fields). Migrations avoid rewrites: add nullable columns instead.
  - *Through services (REST/RPC)*: servers updated before clients (usually) → backward-compatible requests, forward-compatible responses. The chapter's verdict on RPC: the core flaw is pretending a network call is a local call — networks lose, delay, duplicate, and timeout; modern frameworks (gRPC with futures/streams, Finagle, Rest.li) at least make remoteness explicit. REST wins for public/cross-organizational APIs; RPC for internal service-to-service.
  - *Through asynchronous messages*: broker decouples sender from recipient (availability, redelivery, one-to-many, no reply coupling); encodings evolve independently if you preserve unknown fields.

## Key Concepts
- **Encoding / serialization / marshalling**: in-memory structures → byte sequence (decoding = parsing = deserialization = unmarshalling).
- **Rolling upgrade (staged rollout)**: deploying a new version a few nodes at a time — no downtime, rollback-friendly; the *reason* compatibility is non-negotiable.
- **Schema evolution**: the discipline of changing schemas while keeping both compatibilities — gives databases the appearance of a single current schema over data written across many versions.
- **Data outlives code**: five-year-old rows are still read by today's code; migrations are expensive, so formats must absorb history.
- **Service-oriented / microservices architecture**: decomposing by service, with the goal of *independently deployable and evolvable* teams and services.
- **Message broker**: queue-based middleman (RabbitMQ, Kafka); sender fires and forgets; delivery guaranteed by redelivery, order not necessarily preserved.
- **Actor model**: encapsulated state + async messages, location-transparent across nodes (Akka, Erlang OTP); still needs rolling-upgrade-safe message encodings.
- **MIME sniffing / BER / schema registry**: places schema-version metadata hides.

## Mental Models
- Treat every byte boundary as a *contract between two versions of your own system* — the peer isn't another team's code, it's your own code from last month or next month.
- Field tags/names are the *identity* of data; human-readable names are decoration. Never recycle identity.
- Think of Avro as "schema diff at read time," Thrift/Protobuf as "schema baked into bytes as numbers."
- Forward compatibility = humility in old code: skip what you don't understand, and *keep it when writing back*.

## Anti-patterns
- **Language-native serialization for persistence or APIs** — CWE-502-class vulnerabilities, no cross-language future, no evolution story.
- **`required` on a field added after first deployment** (Thrift/Protobuf) — old writers never send it; every decode fails.
- **Reusing a removed field's tag number** — old data with that tag decodes as garbage of the new meaning.
- **Old code round-tripping records and silently dropping unknown fields** — the database-dataflow bug: a Ch-4-naive ORM reads a row, writes it back, and deletes the new column's data.
- **Distributed objects / making RPC look local** (the book's verdict on CORBA/EJB/RMI): "a network request is fundamentally different from a local function call" — hide that and every failure mode surprises you.

## Reference Tables
| Format | Schema | Evolution mechanism | Best fit |
|---|---|---|---|
| JSON/XML/CSV | Optional, awkward | Convention only | Public interchange, human-readable |
| Thrift / Protocol Buffers | Required, code-genned | Numeric field tags; optional/required | Internal services, static languages |
| Avro | Required, two schemas | Name-based writer/reader resolution + defaults | Dynamic schemas, Hadoop files, Kafka + registry |

Example sizes for the same record: JSON ~81 bytes; Thrift BinaryProtocol 59; Thrift CompactProtocol 34; Protobuf 33; Avro 32.

## Worked Example
Evolving `Person` without downtime. V1 schema: `userName` (tag 1), `favoriteNumber` (2), `interests` (3). Mid-rolling-upgrade, three flows exist at once: (a) new server writes a record with new field `photoUrl` (tag 4); an old server reads it — hits tag 4, doesn't recognize it, uses the wire-type annotation to skip the right number of bytes, keeps going: forward compatibility. (b) Old server writes a record without tag 4; new code reads it, finds no photoUrl, applies the default: backward compatibility. (c) The trap: the record passes through an old service that decodes into its model (no photoUrl field), updates favoriteNumber, and re-encodes — photoUrl is gone unless unknown fields are explicitly preserved. Same scenario in Avro: no tags — instead the registry stores writer's schema v2; an old reader with schema v1 resolves by field name, ignores `photoUrl`, fills nothing; a v2 reader of v1 data fills `photoUrl: null` from its default. The rules ("only add/remove fields with defaults"; "never touch tags") stop being arbitrary — each one exactly blocks one of these failure cases.

## Key Takeaways
1. Rolling upgrades make version coexistence permanent: design every format for backward *and* forward compatibility from day one.
2. Use binary schema-driven formats (Avro/Protobuf/Thrift) internally; JSON at public edges; language-native serialization never.
3. Tags and defaults are the levers of safe evolution: never reuse tags, never add required fields, only add/remove fields with defaults (Avro).
4. Preserve unknown fields when reading-and-rewriting records — forward compatibility dies at the first lossy round-trip.
5. Data outlives code: in database dataflow you are always writing "messages to your future self."
6. Make remote calls look remote; async messaging via brokers decouples evolution best of all three dataflow modes.

## Connects To
- **Ch 1**: this is *evolvability* made concrete at the byte level.
- **Ch 2**: schema-on-read's flexibility, now with guarantees.
- **Ch 11**: message-passing dataflow becomes event streams; the schema registry pattern is Kafka's.
- **Ch 12**: dataflow thinking (derived data through logs) grows from these three modes.
