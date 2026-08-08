# End-to-End Tests

Read before writing or judging an E2E test. The laws in [`../SKILL.md`](../SKILL.md) still apply — this file only adds what is specific to the level.

---

## The purpose: prove the assembled system serves a journey

E2E answers one question no other level can: **does the whole thing, wired together and deployed, actually let a user do the thing the business gets paid for?** Frontend, backend, database, auth, third-party integrations, configuration, infrastructure — all real, exercised the way a user exercises them.

That is the only question it answers well. It is slow, it is the flakiest level by construction, and when it fails it tells you *something* in a hundred files broke. Every other question should have been answered lower.

## The budget: name the consequence or do not write it

E2E tests are counted, not accumulated. A handful of named journeys, each tied to something that costs money or safety when it breaks:

- sign up, log in, recover access
- the core transaction — checkout, place order, submit the claim, publish
- payment succeeding, and payment being declined
- the one flow whose outage triggers a phone call at 3am

**The admission test:** state the business consequence of this journey silently breaking in production. Cannot state one → it is not an E2E test. Push it down.

**A feature is not a journey.** Growing the suite one test per feature is the standard way an E2E suite becomes a twenty-minute pipeline that everyone re-runs on red and nobody reads. The suite's value peaks early and declines from there; each added test costs wall-clock on every push and adds a new way to fail spuriously.

**E2E is not a substitute for the tests that were never written.** A validation rule tested through a browser is a twenty-second way to learn what a two-millisecond unit test says better and more precisely. If the missing coverage is at a lower level, write it at the lower level.

**Prefer the API over the UI** for anything the UI is not the subject of. Reserve browser-driven tests for what genuinely requires a rendered page and real user interaction.

## Determinism is the whole game

At this level, non-determinism is the default state and must be actively fought. A suite that goes red for reasons unrelated to the code is worse than no suite: it teaches the team that red means nothing, and that habit is how a real regression reaches production.

**Wait on state, never on time.** No fixed sleeps. Wait for the element, the response, the row, the condition. A `sleep(2000)` is simultaneously too slow on a fast machine and too short on a loaded CI runner.

**No conditionals in the test.** `if (banner.isVisible()) dismiss()` means the test does not know what the application does, so it can no longer prove anything about it. Make the state deterministic through setup instead.

**Each test owns its data.** Create the account, the order, the fixture it needs — through an API or a seeding hook, not by clicking through another journey. Never depend on data that already exists in the environment, and never depend on what another test left behind. Tests must pass alone, in any order, in parallel, and on a freshly provisioned environment.

**Log in through the fastest legitimate path.** Authenticating through the UI at the start of every test triples the runtime and adds a shared failure point to every journey. Set the session directly and let the one dedicated login journey cover the login UI.

**Stable selectors.** Dedicated test attributes (`data-testid`) only. CSS classes change with a restyle, text changes with i18n and copy edits, and structural XPath breaks on any layout change — each of those is a red build caused by a change that broke nothing.

**Control third parties.** External sandboxes have downtime, rate limits, and their own flakiness, which becomes yours. Use provider-supplied test modes, or stub at the network boundary, and accept the small realism loss as the price of a signal you can trust.

## Flake policy

**A flaky test is a failing test.** Not a lower-priority one — a failing one.

- Automatic retries are not a fix. `retries: 3` converts a real intermittent bug into a green build, which is the most expensive outcome available. Retries are acceptable only as a temporary, visible, tracked measure while the cause is being fixed.
- Quarantine immediately: out of the blocking pipeline, into a named list, with an owner and a date.
- Fixed by the date or deleted. A quarantined test nobody fixed is a test nobody trusts; it is producing no value and consuming maintenance.
- Look for the cause in the usual places first: a wait on time instead of state, shared data, order dependence, an animation, a real third party.

**Deleting a flaky E2E test is a legitimate, often correct outcome.** The behavior is usually still covered lower down, and a smaller suite everyone actually reads is safer than a large one everyone ignores.

## Assertions

Assert what the **user** can observe: the confirmation shown, the amount charged, the email queued, the order visible in the account, the state persisted and still there after a reload. Never internal state, never framework internals, never that a request happened.

Assert the outcome, not the steps. That a button was clicked is not a result. That the order exists and shows the right total is.

Assert on each step's *precondition* — that the page is genuinely ready — rather than sprinkling the journey with incidental checks that turn one failure into an ambiguous one. Every non-essential assertion inside a journey is another way for the test to go red without meaning anything.

## When it goes red

An E2E failure names a symptom across the entire system, and its most valuable output is usually a question: *why did no lower-level test catch this?*

Answer it first. The fix is usually a unit or integration test at the level where the bug actually lives, and once that test exists, the E2E test has done its whole job — pointing at a hole in the layers beneath it.
