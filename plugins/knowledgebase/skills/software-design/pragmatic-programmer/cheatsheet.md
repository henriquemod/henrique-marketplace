# Cheatsheet — Pragmatic Judgment

## The reflexes

1. **ETC test at every fork**: did that just make the code easier or harder to change? Can't tell → make it replaceable.
2. **One broken window starts the rot**: fix it, board it up, or visibly schedule it — never live with it.
3. **Small steps, always**: your feedback rate (REPL, tests, demos) is your speed limit. A step that needs fortune-telling is too big.
4. **You can't write perfect software**: so contract it, assert it, crash early, and test it.
5. **It's both what you say and the way you say it**: no artifact ships without knowing its audience.

## Design decisions

| Situation | Do | Because |
|---|---|---|
| Same knowledge in two places | DRY it — one authoritative representation | edits must never fan out |
| Identical code, different business rules | Leave it duplicated | coincidental similarity isn't knowledge duplication |
| Can't predict the axis of change | Decouple + make replaceable | replaceable code can't block you |
| Requirements vague / tech unfamiliar | Tracer bullets (production-quality skeleton) | real feedback beats dead reckoning |
| Question answerable by throwaway code | Prototype — then throw it away | the lesson is the value; never deploy it |
| Tempted to subclass | Interface (type), delegation (function), mixin (methods) | inheritance couples you to every ancestor |
| Value may change post-deploy | External config behind a thin API | config change is safer than code change |
| Requirement embeds business policy | Generalize; policy is metadata | policy always changes |
| Chained calls (`a.b().c().d()`) | Max one dot, unless language-library stable | every hop freezes an implementation |
| Anything global (incl. singletons, DBs) | Wrap in an API you control | one set of it couples the whole system |

## Events & concurrency chooser

- Sequenced events, one component → **table-driven FSM**
- One-to-many, in-process → **observer** (hand-roll it)
- Cross-boundary, async → **pub/sub** (buy, don't build)
- Combining events over time → **streams / reactive**
- Shared mutable anything → make it **atomic inside the resource**, or better: **actors** (no shared state) or a **blackboard**
- Random, unreproducible failures → suspect **concurrency**

## Debugging checklist

1. Don't panic; fix the problem, not the blame.
2. Read the damn error message. Warnings-clean build first.
3. Failing test before fixing code — one-command reproduction.
4. Binary chop: stack, dataset, or release range.
5. "select" isn't broken — it's your code. You changed one thing? It's that thing.
6. Don't assume it — prove it, in this context, with this data.
7. Fixed? Ask why tests missed it, find the sibling bugs, tighten the net.

## Testing rules

- Test first or test during — **test later = test never**.
- A test is the **first user** of your code: hard to test = bad design.
- **State coverage, not code coverage** — 100% lines can still hide `a+b==0`.
- Property tests for invariants; freeze falsifying cases as unit tests.
- Sabotage your suite to prove it alarms. No bug gets found twice by a human.

## Estimation

| Duration | Quote in |
|---|---|
| 1–15 days | days |
| 3–8 weeks | weeks |
| 8–30 weeks | months |
| 30+ weeks | think hard before starting |

Asked for an estimate? **"I'll get back to you."** Model → parameters → vary the critical ones. Iterate the schedule with the code.

## Security checklist

Minimize attack surface · least privilege, shortest time · secure defaults · sanitize all input · patch immediately · never roll your own crypto.

## The gates

- **Good enough?** Users helped choose the quality bar and it's in the requirements → ship; don't gold-plate.
- **Sign your work**: would an artisan be proud of this?
- **First, do no harm; don't enable scumbags**: have I protected the user? Would I be happy to be one?
