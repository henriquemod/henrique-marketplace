# Chapter 13: Introduction to Psychometrics

## Core Idea
Survey data is trustworthy when measures are built as latent constructs — multiple carefully written items per concept, statistically tested for validity and reliability — a discipline that also protects system metrics from rogue data.

## Frameworks Introduced
- **Latent constructs**: measuring what can't be measured directly (e.g. organizational culture) via its component parts (manifest variables), each captured by a survey item.
  - When to use: measuring culture, satisfaction, identity, or any conceptual property of teams/systems.
  - How: (1) define the concept precisely first; (2) write one item per aspect (like a Venn diagram covering the concept); (3) collect data; (4) statistically verify the items measure one thing; (5) average item scores into a single measure.
- **The three psychometric tests**:
  - **Discriminant validity** — items *not* supposed to be related are actually unrelated.
  - **Convergent validity** — items supposed to be related actually are.
  - **Reliability (internal consistency)** — items are read and interpreted similarly by respondents.
  - Passing all three = "exhibits good psychometric properties"; retest periodically, especially after environmental change.
- **Survey-writing failure catalog**: leading questions ("Was Napoleon short?" vs "How would you describe Napoleon's height?"); loaded questions (forcing untrue premises); double-barreled questions ("customers and the NOC?"); unclear language. Push polls weaponize all of these.
- **Three defenses latent constructs provide** (surveys *and* system data): force careful definition of what you measure; give several views so rogue data stands out; make it hard for one bad source/actor to skew results.

## Key Concepts
- **Manifest variable**: a directly measurable component of a latent construct.
- **Survey items**: technically statements, not questions, rated on Likert scales.
- **All measures are proxies**: response time proxies "performance" whether or not you acknowledge it — true for system data as much as surveys.
- **The Westrum culture items** (validated, team-level): information actively sought; messengers not punished; responsibilities shared; cross-functional collaboration encouraged and rewarded; failure causes inquiry; new ideas welcomed; failures treated as opportunities to improve the system. (Asked of teams, not organizations — people answer more accurately about their team, and large orgs contain multiple cultures.)

## Mental Models
- **One metric = one point of failure**: if a single measure is the barometer and it goes bad, you'll never know; multiple related measures let statistical checks catch behavior changes.
- **Constructs split when reality splits**: statistics can reveal that what you thought was one concept is actually two — listen when they do.

## Anti-patterns
- **Single-question measurement of rich concepts**: "Is your culture good?" — undefined terms, incomparable interpretations.
- **Quick surveys over-interpreted**: single-item instruments (even good ones like NPS) support only narrow conclusions.
- **Set-and-forget constructs**: never retesting psychometric properties after the system or environment changes.

## Worked Example
The failure-notification construct that split: five pilot-tested items about how teams learn of failures loaded together with ~20 professionals, but the full dataset revealed two distinct constructs — (a) notifications from outside automated processes ("primarily notified by customer reports"; "primarily notified by the NOC") and (b) proactive failure notification from systems ("failure alerts from logging and monitoring"; "threshold warnings, e.g. CPU > 90%"; "rate-of-change warnings, e.g. CPU +25% in 10 minutes"). The statistics forced the split — and the second construct, proactive failure notification, turned out to be a technical capability predictive of software delivery performance. A single "do you monitor for failures?" question would have missed the distinction entirely.

## Key Takeaways
1. Define the concept before writing any measure; every measure is a proxy for an idea.
2. Use multiple items per concept and test discriminant validity, convergent validity, and reliability.
3. Write neutral, single-purpose, plainly worded items; strong statements suit Likert scales.
4. Reuse the validated constructs in this book (culture, identity, etc.) rather than inventing your own.
5. Apply the same multi-measure discipline to system metrics to catch rogue data.

## Connects To
- **Ch 3**: the Westrum culture construct this machinery validates.
- **Ch 14**: why surveys at all; **Appendix C**: the statistical tests themselves.
- **Ch 7/13**: proactive monitoring (threshold + rate-of-change health checks) as capability #17.
