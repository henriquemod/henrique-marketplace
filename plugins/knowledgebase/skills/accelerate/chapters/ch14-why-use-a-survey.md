# Chapter 14: Why Use a Survey

## Core Idea
Surveys aren't a poor substitute for system data — they're often the better instrument: faster to collect, able to see the whole system including what's outside it, resistant to bad actors at scale, and the only way to measure perceptions and feelings.

## Frameworks Introduced
- **The five reasons to use survey data**:
  1. **Speed of collection and analysis** — thousands of respondents worldwide in 4–6 weeks; the equivalent system-data collection across organizations would be legally and logistically impossible, and shared survey wording sidesteps every organization defining "lead time" differently.
  2. **Measuring the full stack with system data is difficult** — instrumentation captures what you thought to instrument; people see what the instruments miss.
  3. **Measuring completely with system data is difficult** — systems only see inside their own boundaries (e.g. version control can count files checked in, but not files *not* checked in; only people can report "everything is in VCS").
  4. **You can trust survey data** — with psychometric discipline and scale, surveys resist manipulation better than most log pipelines.
  5. **Some things can only be measured through surveys** — perceptions, feelings, opinions: culture, satisfaction, pain.
- **The three-question trust exercise**: Do you trust survey data? (few hands) Do you trust your system/log data? (many hands) Have you ever seen bad data come from your system? (every hand) — the asymmetry of trust is habit, not logic.

## Key Concepts
- **Lead time vs cycle time confusion**: lead time = commit to deployable; cycle time = work-start to deployable; organizations use the terms interchangeably, which poisons cross-org system-data comparisons — surveys fix this by fixing the wording.
- **Bad-actor math**: one person with root access (or one uncaught bug) can silently corrupt the few log-derived numbers a business watches, possibly for years; skewing a 23,000-respondent pooled survey requires hundreds of coordinated liars answering every construct item consistently in the same direction. Anonymity further encourages honesty.
- **Turnover as culture proxy — mostly broken**: departures happen for pay, relocation, career change (sometimes *because* the culture is supportively great); managers game the number (preemptive layoffs, blocked transfers). If you want to know how people feel, ask them.

## Mental Models
- **Systems see inside; people see around**: instrument the system for what it can see, survey the people for boundaries, interfaces, and context.
- **If you want to know *why* people behave as observed, you must ask**: network traffic and semantic analysis show communication patterns; only surveys reveal whether the environment feels supportive.

## Anti-patterns
- **Dismissing user reports because dashboards are green**: instrumented internals can all pass while the experienced system fails.
- **Proxying feelings with HR metrics**: retention/turnover as "culture score."
- **Coerced positivity**: collecting survey data while signaling that only good answers are acceptable — "beatings will continue until morale improves" data is worthless; anonymize collection.

## Worked Example
The IBM storage box story: a performance-engineering team instrumented every level of an enterprise disk array — read, write, cache, RAID rebuild across workloads — and the logs proved the box fast, so early customer complaints of slowness were dismissed. Complaint reports accumulated with a consistent pattern (minute-level precision vs the logs' milliseconds, but a clear signal). Investigation revealed the box itself was fine; the *interface* — how customers interacted with the box — was degrading performance, a layer nobody had instrumented because it was outside "the box." A small group fixed the interaction path and the full system hit peak performance. Moral: periodic human assessment finds the bottlenecks your instrumentation was never pointed at.

## Key Takeaways
1. Use surveys for speed, cross-boundary visibility, comparability, and anything perceptual.
2. Trust well-constructed survey data at scale at least as much as log data — both can go bad; surveys degrade more loudly.
3. Never measure culture by turnover; ask validated questions anonymously.
4. Treat consistent human reports that contradict dashboards as signal, not noise.
5. Standardized wording is the cure for every-org-defines-metrics-differently.

## Connects To
- **Ch 13**: the psychometric machinery that makes survey data trustworthy.
- **Ch 2**: the four key metrics collected via survey buckets.
- **Ch 3**: culture as the flagship only-measurable-by-survey construct.
