# Chapter 14: Larger Testing

## Core Idea
Larger tests exist to buy fidelity — confidence that the *whole system* works as production actually runs it — covering risks unit tests structurally cannot. Because they're slow, nonhermetic, and hard to own, they must be deliberately designed: smallest possible SUT, clear ownership, and a test strategy that maps each larger test to a named risk.

## Frameworks Introduced
- **The four-phase structure of a large test**: Every large test is a workflow: (1) obtain a System Under Test, (2) seed test data, (3) perform actions, (4) verify behaviors.
  - When to use: designing, reviewing, or debugging any test bigger than a unit test.
  - How: choose each phase deliberately — SUT form (single-process, single-machine, multimachine, shared staging/production, or hybrid), data source (handcrafted, copied from production, or smart-sampled), and verification mode (manual, assertions, or A/B diff comparison). The combination determines which risks the test mitigates and what it costs to run and maintain.
  - Why it works: it converts "write an integration test" from folklore into a design space with explicit trade-offs. Failure mode: unowned, unstandardized bespoke tests that rot and get skipped during large-scale changes.
- **SUT trade-off: hermeticity vs. fidelity**: Judge every SUT on two often-conflicting axes — isolation from outside interference (hermeticity) and resemblance to production (fidelity: same binaries, configs, topology).
  - When to use: choosing where a large test runs.
  - How: single-process SUT = cheapest, least faithful; single-machine SUT with production launch configs = the sweet spot for "medium" tests; multimachine = higher fidelity, more network/machine flakiness; shared staging/production = highest fidelity, lowest cost, but conflicts with other users, can't block releases (the SUT exists "too late"), and risks end users. Prefer the most hermetic SUT that still exercises the risk under test.
- **The Smallest Possible Test (chaining)**: Even for integration tests, smaller is better — several small large-tests beat one enormous one.
  - When to use: a user journey spans many internal systems.
  - How: shrink the SUT at painful boundaries (split UI tests from backend tests at the public API; never call real third-party APIs; swap databases for in-memory ones), then "chain" pairwise integration tests: persist the output of one test to a data repository and use it as input to the next, so the chain covers the journey without ever running it end-to-end at once.
  - Why it works: distinct end-to-end paths grow combinatorially with system nodes, and low-fidelity doubles compound — with two 10%-accurate doubles the chance of a hidden bug is 99% (1 − 0.1×0.1); many small high-fidelity tests scale where one giant one can't.
- **Record/replay proxies**: Google's answer to consumer-driven contract tests (Pact, Spring Cloud Contracts) for doubling entire services.
  - When to use: an SUT depends on external services you can't run in every test.
  - How: a large "Record Mode" test runs continuously post-submit against real dependencies and logs the traffic (it must pass for logs to be kept); fast "Replay Mode" tests run at development/presubmit time, matching requests against recorded traffic to choose responses. When client behavior changes and requests stop matching, rerun Record mode — so keep it easy, fast, and stable.
- **Test strategy / risk mapping**: Part of designing software is a test plan whose core is a strategy identifying the primary risk vectors and the testing approaches that mitigate each; at Google, outlining such a strategy is a defining skill of the Test Engineer role. The chapter's catalog of larger test types (functional multi-binary, browser/device, performance/load/stress, deployment-config smoke, exploratory/bug bash, A/B diff regression, UAT, probers/canary analysis, disaster recovery/chaos, user evaluation) is the palette to draw from.

## Key Concepts
- **Fidelity**: How well a test reflects the real behavior of the SUT — in environment (unit-test vacuum → production) and in data realism (handcrafted data carries author bias; production-copied data is faithful).
- **System Under Test (SUT)**: The set of running binaries a large test exercises; its scope drives the test's scope.
- **Hermeticity**: The SUT's isolation from interactions other than the test's own — the main lever against flakiness.
- **A/B diff (regression) test**: Send identical traffic to base and candidate versions and reconcile every output difference as intended or a regression; Google's most common larger test (variants: A-A to measure noise, A-B-C to see accumulated next-release impact).
- **Prober**: A functional test running deterministic read-only assertions against production — a production smoke test.
- **Canary analysis**: During a staged rollout, probing upgraded instances and diffing their health metrics against the baseline fleet.
- **Chaos engineering / DiRT**: Continuously injecting faults (Google's Catzilla; annual DiRT war games) to test resilience assumptions on production-grade systems.
- **Bug bash**: A scheduled session where the whole team manually exploratory-tests the product to surface questionable behavior.
- **UAT**: Automated tests exercising user journeys via public APIs to check "working as intended" vs. the unit test's "working as implemented."
- **Seeded data vs. test traffic**: State preloaded into the SUT at inception vs. data the test sends during execution.
- **Vacuum effect**: Unit tests deliberately exclude the chaos of real dependencies, networks, and data — great for speed, blind to emergent defects.

## Mental Models
- Think of the unit test as a physics problem in a vacuum: correct in isolation, silent about the messy world where the code actually runs.
- Use the five unit-test gap categories as a checklist for where larger tests are mandatory: unfaithful doubles (mocks written by non-owners go stale), configuration issues (Google's #1 cause of major outages — e.g., the untested 2013 network-config push that took Google down globally), behavior under load, unanticipated inputs (Hyrum's Law: the effective contract is all visible behavior), and emergent cross-component behavior.
- Match test types to code lifespan: minutes-lived scripts get manual testing; from hours up, unit tests; long-lived systems need the full pyramid — and must move toward it within the first days, or the prototype becomes "legacy code within days" (the time-based origin of the ice cream cone).
- Treat a diff that requires human blessing as a workflow object: presubmit approval of UI diffs as a code-review requirement, auto-filed release-blocking bugs for unresolved diffs.
- Engineers don't wait for slow tests: react like production users — poll at microsecond-ish frequency with a timeout, use event handlers or notifications — never sleep.

## Anti-patterns
- **Unowned larger tests**: Spanning teams with no named owner means nobody fixes or maintains them — the test rots. Assign project leads for intra-project integration tests, feature owners for cross-service tests; record ownership in OWNERS files or per-test annotations.
- **Testing across the UI/backend boundary by default**: UI tests are brittle (look-and-feel churn) and async-flaky; split at the public API and drive end-to-end from there.
- **Automated tests hitting real third-party APIs**: No test environment, real costs — always split at that seam.
- **Sleep/timeout-based waiting**: Fails en masse when the test fleet is loaded, triggering rerun spirals; also hides graceful-degradation failures (a timed-out ad server "fails" silently), so make internal timeouts tunable for tests.
- **Testing in production carelessly**: Issues found are already hurting users; mutable prober writes corrupt production state. The Webdriver Torso incident — YouTube upload-quality test videos on a public channel — became an international media mystery before Google owned up (with a Rickroll).
- **Giant shared staging environments with reservations**: Don't scale with engineers or services; conflicts grow with both.
- **Unintelligible failures**: "Assertion failed" plus a stack trace is useless across process boundaries — emit contextual messages, cross-process traces (Dapper-style request-ID correlation), and contact info.

## Worked Example
**Shrinking the social-network SUT.** The chapter's running example is a modest social network with ads: two user populations (users and advertisers), two UIs, three databases, an indexing pipeline, and six servers — 14 edges in the dependency graph. Testing every end-to-end path through even this "small" system is already impractical, and each added service multiplies the paths. Worse, replacing just the user server and ad server with 10%-accurate doubles drives the chance of a hidden integration bug to 99%. The remedy shown: cut the SUT at problem boundaries — replace the databases with in-memory equivalents and drop the server outside the scope of interest — until the SUT fits on one machine alongside regular compiles and unit tests, yielding the cheapest, most stable integration tests engineers can run. Journeys still needing broader coverage get chained pairwise tests (one test's persisted output feeding the next) instead of one monolithic end-to-end run.

## Key Takeaways
1. Write a test strategy that names your system's risk vectors and assigns a larger test type to each — larger tests are risk mitigation, not box-checking.
2. Keep every larger test as small as its risk allows: shrink the SUT, split at UI/API and third-party seams, chain pairwise tests over one giant journey test.
3. Prefer hermetic SUTs (ideally single-machine with production launch configs); use staging/production SUTs only where fidelity demands it, and guard against user-visible side effects.
4. Version-control configuration and smoke-test it — config, not code, is the leading cause of major outages.
5. Use record/replay (or contract tests) to keep service doubles honest; make Record mode easy to rerun so replays don't fossilize.
6. Integrate larger tests into the workflow: separate post-submit continuous builds, presubmit where tolerable, auto-filed blocking bugs for unresolved diffs.
7. Eliminate sleeps in favor of polling/events, make internal timeouts tunable, and treat flakiness elimination as a top priority — a flaky large test is unusable.
8. Give every larger test a documented, empowered owner and failure output a stranger can triage.

## Connects To
- **Ch 11 (Testing Overview)**: fills in the 5% top of the pyramid and explains the ice cream cone's time-based origin.
- **Ch 13 (Test Doubles)**: unfaithful doubles are the gap larger tests close; record/replay extends doubling to whole services.
- **Ch 22 (Large-Scale Changes)**: nonstandard larger tests get skipped during LSCs — the cost of no standardization.
- **Ch 23 (CI)**: TAP's hermeticity requirements are why larger tests live in separate continuous builds.
- **Hyrum's Law (Ch 1)**: the reason unanticipated-behavior testing (A/B diffs, exploratory) is necessary at all.
- **Chaos engineering (Netflix) / SRE practice**: probers, canary analysis, and DiRT are the testing–production-monitoring continuum.
