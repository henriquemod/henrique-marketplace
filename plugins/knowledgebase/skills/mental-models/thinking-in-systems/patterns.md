# Patterns & Techniques — Thinking in Systems

## Stock-and-Flow Analysis
**When to use**: Any accumulation problem — inventory, debt, headcount, tech debt, users, CO2.
**How**: Name the stock; list ALL inflows and ALL outflows; check which side is cheaper to adjust (outflow reduction is chronically overlooked); remember stocks change slowly even when flows change instantly.
**Trade-offs**: Simple models omit flows (clouds); wrong boundary → surprises.

## Feedback Loop Mapping
**When to use**: Any behavior that persists over time — a persistent pattern implies a loop creating it.
**How**: For each stock, find balancing loops (goal-seeking) and reinforcing loops (compounding). Ask "if A causes B, does B also cause A?" Identify which loop currently dominates and what could shift dominance.
**Trade-offs**: A loop's existence ≠ effectiveness — feedback can be late, weak, or misplaced.

## Behavior-Over-Time Analysis ("get the beat")
**When to use**: Before intervening in anything.
**How**: Obtain time-series data; classify the pattern (growth, decay, equilibrium, oscillation, overshoot, collapse); infer candidate structures from the pattern; ask "how did we get here?" and "where does this end if nothing changes?"
**Trade-offs**: Behavior-level statistics break when structure changes; you must go one level deeper for redesign.

## The Systems Zoo (structure → behavior lookup)
**When to use**: Mapping a new system onto a known one.
- Two competing balancing loops (thermostat) → stock settles short of goal; compensate the goal for drains.
- R + B on one stock (population/capital) → grow, decline, or level off, per dominance.
- Balancing loop + delay (inventory) → oscillation; slow the response to damp it.
- Growth vs. nonrenewable stock (oil) → boom, peak, collapse; growth rate sets the timing more than resource size.
- Growth vs. renewable stock (fishery) → equilibrium, oscillation, or collapse, per feedback speed vs. critical threshold.

## Model Testing (three questions)
**When to use**: Evaluating any forecast, scenario, budget, or simulation.
**How**: (1) Are driving factors likely to unfold this way? (2) If they did, would the system react this way? (3) What is driving the driving factors?
**Trade-offs**: Question 1 is unknowable — judge models by realistic *behavior patterns*, not realistic scenarios.

## Trap Diagnosis → Structural Fix (Ch 5 tables)
**When to use**: A problem that persists despite energetic fixes.
**How**: Match to the eight archetypes; apply the trap-specific way out (see cheatsheet). Never blame actors, add enforcement, or repeat the fix harder — those deepen the trap.

## Leverage-Point Laddering
**When to use**: Choosing among candidate interventions.
**How**: Place each candidate on the 12-rung ladder (numbers → buffers → structure → delays → B-loops → R-loop gain → information → rules → self-organization → goals → paradigms → transcendence). Prefer the highest rung you can act on; expect resistance to rise with leverage; double-check direction (high leverage, wrong direction is the classic failure).

## Missing-Feedback Restoration
**When to use**: Commons problems, accountability gaps, invisible costs.
**How**: Route consequence information directly to the decision maker, timely and compelling (front-hall meter, pay-per-bag garbage, intake pipe downstream of outflow). Prefer restoring feedback over adding regulation on top of broken feedback.
**Trade-offs**: Wrong form or place can backfire (aquifer level alerts → race to the bottom; use steeply rising price instead).

## Feedback Policy Design
**When to use**: Governing dynamic systems under uncertainty.
**How**: Policy = target + monitoring + scheduled revision (meta-feedback). Montreal Protocol pattern: set schedule, monitor, reconvene to tighten/loosen as data arrives. Engineering analogues: error budgets, rollout gates, autoscaling.
**Trade-offs**: Requires trust and instrumentation; static policies are simpler but wrong in both directions.

## Oscillation Damping
**When to use**: Cyclic over/under-shoot (inventory, hiring, capacity).
**How**: Locate the delays (perception, response, delivery). Usually *lengthen* the response delay / make partial corrections; account for pipeline in transit; don't chase noise.
**Trade-offs**: Too-slow response lets real trends run; match response speed to the frequency you must track.

## Resilience Audit
**When to use**: Before optimizing anything for cost or throughput.
**How**: List the redundant loops, buffers, idle "emergency" mechanisms, and diversity the optimization removes; price that loss; keep meta-resilience (capacity to rebuild loops).
**Trade-offs**: Resilience is invisible in normal metrics; you pay for it constantly and need it rarely.

## Intrinsic Responsibility Design
**When to use**: Designing rules, orgs, and incentives.
**How**: Arrange for decision makers to experience the consequences of their decisions directly and quickly (pilot in the plane). Audit each role: what feedback reaches it, how late, how filtered?

## Paradigm Shifting (Kuhn via Meadows)
**When to use**: When the needed change is in shared assumptions, not structure.
**How**: Point repeatedly at anomalies and failures of the old paradigm; speak and act, loudly and with assurance, from the new one; place new-paradigm people in visible positions; work with the open-minded middle, not reactionaries; build models that force people outside the system.
