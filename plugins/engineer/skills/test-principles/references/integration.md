# Integration Tests

Read before writing or judging an integration test. The laws in [`../SKILL.md`](../SKILL.md) still apply — this file only adds what is specific to the level.

---

## The purpose: verify the seams the unit tests faked

Unit tests deliberately replaced things. Every one of those replacements is an assumption, and an integration test exists to check the assumptions that could be wrong:

- the query returns what the code thinks it returns, against the real schema and the real dialect
- the migration and the model agree about columns, nullability, types, and defaults
- the transaction actually rolls back the whole unit of work
- serialization round-trips — dates, decimals, enums, nulls, unicode
- the route is wired, the middleware runs, auth rejects what it should
- the HTTP contract is what the consumer expects: status codes, envelope shape, error format
- the ORM does what you believe it does about lazy loading, cascades, and unique constraints

**Test the wiring, not the logic.** Business rules already pinned by unit tests do not get re-tested here at ten times the cost. If a rule can only be verified with the database present, it belongs here; if it cannot, it does not.

## Real dependencies, or it is not an integration test

**Use the real infrastructure.** A containerized instance of the actual database, the actual message broker, the actual cache. The value of this level is *entirely* in the realism — remove it and you have paid the startup cost for nothing.

**The substitution trap:** swapping the production database for an in-memory one because it is faster. SQLite standing in for Postgres has different types, different constraint enforcement, different transaction semantics, different date handling, and different SQL. Every difference is a bug this level exists to catch and now cannot. If the suite is too slow, fix the setup — reuse the container, run in parallel, roll back instead of re-seeding — not the realism.

**Fake only what is outside your deployment boundary and not under your control:** third-party APIs, payment gateways, external identity providers. Prefer a fake at the transport layer (an HTTP-level stub) over a mocked client class, so serialization and error handling still run. When the external contract matters, back the stub with a contract test against the real service, or the stub becomes a shared fiction that drifts.

**An "integration test" where every collaborator is doubled is not one.** It is a unit test carrying a framework's boot time. Tag it `overmocked:` and either delete it or make it real.

## Cross the seam to assert

Write through one path, read through a different one. If the test both writes and reads through the same repository method, a bug in that method cancels itself out and the test is a Rule 1 tautology at a different level.

- created via the HTTP endpoint → assert with a direct query
- written with the ORM → read back in a fresh session so identity-map caching cannot answer from memory
- published an event → assert on what the broker actually holds

The point of the level is to prove the data survived the crossing. Asserting on the value still sitting in the object you just saved proves nothing crossed anything.

## State isolation is the hard part

Every test builds the state it needs and leaves nothing behind. The failure modes here are all the same shape — a test that passes only because of something outside itself:

- **Order dependence.** Passes in the suite, fails alone, or vice versa. It is broken in both cases.
- **Shared seed data.** A test asserting "3 active users" breaks the day someone adds a fixture. Create the users the test is about, and assert about those users only.
- **Environment leakage.** A test that only passes against a developer's local database contents.
- **Leftovers.** State that survives a test and changes the next one. Roll back in a transaction, truncate between tests, or use a fresh schema per worker — pick one and apply it everywhere.

Isolation is also what makes the suite parallelizable, which is usually the real fix for a slow integration suite.

## Scope and budget

An integration test covers **one seam crossing**, not a user journey. "POST /orders persists the order and returns 201 with the id" is one. Walking a five-step checkout through the API is an [E2E test](./e2e.md) that has crept down a level, and it will fail vaguely.

Cover the happy path plus the failures that only exist because of the boundary: constraint violations, deadlocks and lock timeouts, the dependency being down, a timeout, a duplicate insert on a unique index, a partial write that must roll back. These are what integration tests are uniquely able to see — and the error paths at a boundary are where real incidents come from, so they are worth more than another happy-path variant.

Seconds, not minutes. When it is slower than that, the container is being rebuilt when it could be reused, or the app is being booted per test when it could be booted per suite.

## Contract tests at service boundaries

When another team consumes your API, or you consume theirs, an integration test against your own stub proves only that you agree with yourself.

A contract test pins the shape both sides rely on and runs against both. Without one, the consumer's mocks encode a version of the provider that quietly stops being true, and every test on both sides stays green through the outage. Define the contract independently of either implementation — it is the shared oracle, and Rule 1 applies to it exactly as it applies to a unit test.
