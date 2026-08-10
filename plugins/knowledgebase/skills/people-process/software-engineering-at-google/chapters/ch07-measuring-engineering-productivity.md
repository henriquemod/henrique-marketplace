# Chapter 7: Measuring Engineering Productivity

## Core Idea
You can't scale a business linearly with headcount (communication costs grow quadratically), so make each engineer more productive — but only measure productivity when a concrete decision hinges on the result, and derive metrics through Goals → Signals → Metrics rather than grabbing whatever's easy to count.

## Frameworks Introduced
- **Triage questions ("Is it even worth measuring?")**: a gate applied before any productivity measurement.
  - When to use: any time someone requests measurement of a tool or process.
  - How: force a concrete question, then ask: (1) What result do you expect, and why? (surfaces bias up front); (2) If the data supports your expectation, what action will be taken? (3) If the result is negative, will appropriate action be taken? (this kills most projects); (4) Who decides, when, and what form of evidence convinces them (stories, surveys, logs)?
  - Why it works / failure mode: measurement succeeds only when it feeds a real decision by an empowered decider; failure mode is producing "vanity metrics" for a decision already made.
- **Goals/Signals/Metrics (GSM)**: the metric-derivation pipeline.
  - When to use: after triage says measurement is worthwhile.
  - How: write **goals** (desired end results, no measurement references), then **signals** (how you'd know the goal was achieved — may be unmeasurable), then **metrics** (measurable proxies for signals, possibly several per signal to triangulate). Keep traceability from every metric back to its signal and goal.
  - Why it works / failure mode: prevents the streetlight effect, metrics creep, and post-hoc metric shopping by stakeholders, and exposes coverage gaps; failure mode is skipping goals and measuring only what's easy.
- **QUANTS — the five components of productivity**: Quality of the code, Attention from engineers, iNtellectual complexity, Tempo and velocity, Satisfaction.
  - When to use: while writing goals, to catch forgotten trade-offs.
  - How: consider a goal in each of the five trade-off components (not all must apply); this stops you from, e.g., maximizing review velocity by deleting code review while quality silently drops.
- **Mixed-methods triangulation**: pair quantitative logs data with qualitative surveys/interviews.
  - When to use: whenever a metric might not capture the intended signal.
  - How: run both; if quantitative and qualitative disagree, suspect the quantitative metric (Google's routine experience) and refine it — as with build-latency metrics that counted tool-triggered builds engineers never waited on.

## Key Concepts
- **Streetlight effect**: measuring what's easy to see instead of what answers the question ("looking for your keys under the streetlight").
- **Goal**: a desired end result phrased without reference to how it's measured.
- **Signal**: how you'd know a goal is achieved; desirable to measure but possibly unmeasurable.
- **Metric**: the measurable proxy for a signal — never the signal itself.
- **Vanity metric**: measurement requested to decorate a decision that will happen regardless of the result.
- **Recall / recency / sampling bias**: the memory and selection biases survey timing introduces (immediate post-process surveys trade recall bias for recency and sampling bias).
- **Readability process**: Google's per-language certification via human review of code style/best practices — the chapter's running measurement subject.
- **Experience sampling**: interrupting engineers in-context (e.g., right after starting a build) with a short survey to validate a metric against lived experience.

## Mental Models
- Think of metrics as "lines spent, not lines produced" (Dijkstra on LOC): a metric booked on the wrong side of the ledger encourages exactly the wrong behavior.
- Use "success = a stakeholder makes a decision with the data" — not "hypothesis proven"; if the stakeholder won't act on the data, the project failed before it began.
- Treat anecdotes as context, not evidence: structured interviews and case studies explain the *why* behind numbers that logs alone can't.
- Measure aggregates, never individuals: the moment productivity metrics feed performance reviews, engineers game them and the metrics die.

## Anti-patterns
- **Measuring without an action commitment**: if neither a positive nor negative result changes anything, the measurement wastes everyone's time.
- **Using imprecise available metrics (e.g., LOC)**: results are uninterpretable and just launder preexisting beliefs.
- **Optimizing one QUANTS component blind to the others**: "I can make review velocity fast: remove code reviews entirely."
- **Letting stakeholders pick replacement metrics after seeing results**: without a principled up-front selection, you can't argue they're wrong.
- **Using productivity metrics for individual performance evaluation**: gaming follows instantly; only aggregate measurement stays honest.
- **Recommending process/mindset changes without tool support**: recommendations should be tool-driven and built into daily workflow, or change won't stick.

## Worked Example
The C++ and Java language teams asked: is the expensive human-run readability process still worth it now that autoformatters and linters exist, or is it a hazing ritual? Triage passed: teams committed to kill the process (per language) if costs outweighed benefits, and to publicize the data if not — with clear deciders who trusted self-reports for happiness/learning but demanded logs data for velocity and quality. GSM produced goals across QUANTS (better/more consistent code, learning and mentoring, faster task completion, positive sentiment; no attention goal — fine), signals for each, then metrics from three sources: a post-process readability survey, a quarterly engineering survey, and fine-grained tool logs (median review time, shepherding time, and time-to-submit for CLs by authors with vs. without readability). Code quality itself was judged unmeasurable quantitatively, so it was acknowledged as a gap and captured only by self-rating. Result: readability was worthwhile — certified engineers were satisfied, reported learning, and their CLs were reviewed and submitted faster even with fewer reviewers needed. The surveys also surfaced pain points, and the language teams improved tooling and transparency rather than killing the process.

## Key Takeaways
1. Before measuring, demand a concrete question plus commitments: what action follows a positive result, and — the harder one — a negative result. No action, no measurement.
2. Derive metrics top-down with GSM; every metric must trace back to a signal and a goal, agreed before data collection.
3. Cover all five QUANTS components when setting goals so you don't buy velocity with quality (or vice versa).
4. Qualitative data are metrics too — and when quantitative and qualitative disagree, the quantitative metric is usually the broken one.
5. Accept unmeasurable signals explicitly (like code quality) instead of substituting a poor proxy that will be misread.
6. Know your decision maker's evidence diet — stories, surveys, or logs — and if they only trust methods unsuited to the problem, don't do the study.
7. Ship recommendations as tooling and workflow changes, not exhortations; engineers make good trade-offs when the data and tools are in their hands.

## Connects To
- **Ch 3 (Knowledge Sharing)**: the readability process being measured is the certification mechanism Ch 3 describes.
- **Ch 6 (Leading at Scale)**: supplies the data-driven decision machinery leaders need for "Always Be Deciding" trade-off calls.
- **Ch 8 (Style Guides and Rules) & Ch 9 (Code Review)**: autoformatters and submit-blocking linters are exactly what cast doubt on readability's continued value.
- **The Mythical Man-Month (Brooks)**: the quadratic-communication-cost argument motivating productivity investment.
- **Goodhart's Law**: the footnote on individuals gaming performance-linked metrics is this law in practice.
