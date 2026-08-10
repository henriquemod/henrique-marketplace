# Patterns — Software Engineering at Google

## Beyoncé Rule
**When to use**: deciding who owes whom when an infra change breaks a downstream team.
**How**: infra changes are only accountable for breakage visible in CI; if you liked a behavior, you should have put a test on it.
**Trade-offs**: requires near-universal CI adoption; untested behavior becomes explicitly unprotected. (Ch 1, Ch 11)

## Churn Rule
**When to use**: any infra migration touching many teams.
**How**: the expert infra team does the migration for its users (ideally via tooling), instead of broadcasting "please migrate by X".
**Trade-offs**: concentrates cost in one team — but scales sublinearly instead of per-customer. (Ch 1)

## Shift Left
**When to use**: choosing where to invest in defect detection.
**How**: layer checks so problems fire as early as possible: IDE > static analysis > presubmit > review > post-submit > production.
**Trade-offs**: earlier checks need higher precision; noisy early checks breed alert fatigue. (Ch 1, Ch 20, Ch 23)

## Blameless Postmortem
**When to use**: after any significant failure or outage.
**How**: document what happened, root causes, and prevention; name no culprits; publish and index it.
**Trade-offs**: only works atop psychological safety — one blameful postmortem poisons the well. (Ch 2)

## Readability Certification
**When to use**: propagating language best practices across a large org.
**How**: every change needs approval from someone certified in that language; certification is earned through mentored review.
**Trade-offs**: adds review latency; pays off as standardized mentorship at scale. (Ch 3, Ch 9)

## Goals/Signals/Metrics (GSM)
**When to use**: creating any productivity or process metric.
**How**: state the goal (no measurement words), define signals that would show it, only then pick measurable metric proxies; validate with qualitative data.
**Trade-offs**: slower than grabbing available data — which is exactly the streetlight effect it prevents. (Ch 7)

## Formatter + Presubmit Enforcement
**When to use**: any rule that is mechanically checkable (style, imports, formatting).
**How**: adopt one formatter from day one; block submission on nonconformance; never spend review time on it.
**Trade-offs**: none worth naming — having a decision beats any particular decision. (Ch 8)

## Small Changes (~200 lines)
**When to use**: all authored changes.
**How**: keep changes to one bug/feature plus its test; split anything larger.
**Trade-offs**: more review round-trips, but each is faster; bisection and rollback stay cheap. (Ch 9)

## Docs as Code
**When to use**: documentation that must survive team growth and time.
**How**: docs live beside source, get owners, reviews, freshness dates, and canonical locations (go/ links).
**Trade-offs**: process overhead per doc; kills authoritative-looking rot. (Ch 10)

## Smallest Possible Test
**When to use**: every new test.
**How**: write the smallest size (small > medium > large) and narrowest scope that actually validates the behavior; aim for ~80% unit, ~15% integration, ~5% end-to-end.
**Trade-offs**: small tests miss emergent behavior — that's what the 20% is for. (Ch 11, Ch 14)

## Given/When/Then Behavior Tests
**When to use**: structuring every unit test.
**How**: one behavior per test; name it as a sentence; make the body complete (all relevant values visible) and concise (nothing else); prefer DAMP over DRY.
**Trade-offs**: some duplication across tests — accepted deliberately for readability. (Ch 12)

## Double-Decision Hierarchy
**When to use**: a dependency makes a test slow or nondeterministic.
**How**: prefer the real implementation; else a contract-tested fake; else stubbing (sparingly); interaction testing last, for state-changing calls only.
**Trade-offs**: fakes cost their owners maintenance; buy back fidelity with occasional larger tests. (Ch 13)

## Record/Replay Proxies
**When to use**: hermetic presubmit tests over multi-service stacks.
**How**: a continuous Record-mode run captures real traffic; fast Replay-mode presubmits use the logs as stubs.
**Trade-offs**: cache misses vs. staleness tuning; recordings drift from reality. (Ch 14, Ch 23)

## Escalating Planned Outages
**When to use**: before turning down a system with unknown dependents.
**How**: schedule outages of growing duration months ahead of removal; each outage shakes loose dependents you didn't know about.
**Trade-offs**: deliberate short-term pain; far cheaper than discovering dependents at turndown. (Ch 14, Ch 15)

## Feature Flags over Dev Branches
**When to use**: incomplete work that would otherwise live on a long-lived branch.
**How**: commit to trunk with the feature disabled at runtime; flip flags to launch, staged by population.
**Trade-offs**: flag hygiene/cleanup debt; eliminates merge-hell entirely. (Ch 16, Ch 24)

## Graduate to Compiler Error
**When to use**: an antipattern check is mature and near-zero false positives.
**How**: auto-fix all existing instances codebase-wide, then promote the check to a hard error; never leave it a warning — developers provably ignore warnings.
**Trade-offs**: cleanup cost up front; permanent prevention after. (Ch 20)

## LSC via Sharding (Rosie model)
**When to use**: a mechanical change exceeding ~500 edits.
**How**: authorize once, generate changes with tooling, shard into independently testable/committable pieces, route to a global approver, prevent backsliding with review-time checks.
**Trade-offs**: needs investment in change-generation and batch-test infra (TAP train). (Ch 22)

## Release Train + Change-Neutral Releases
**When to use**: releases are costly, slipping, or feared.
**How**: fix a frequent cadence with hard deadlines; features that miss it catch the next train; occasionally ship all-flags-off releases to verify deployment alone.
**Trade-offs**: cadence discipline over completeness; reduces per-release risk compounding. (Ch 24)

## Cattle, Not Pets
**When to use**: any fleet beyond a handful of machines — or commits in an LSC.
**How**: make every instance replaceable and automated; keep durable state in replicated external storage; design batch work as resumable chunks.
**Trade-offs**: idempotency and state discipline required everywhere. (Ch 22, Ch 25)
