# Chapter 13: Decide When to Stop

## Core Idea
Shipping on time means shipping something imperfect. Compare down to baseline (what customers have today) instead of up to an ideal, and scope hammer relentlessly — cutting scope isn't lowering quality, it's differentiating the product.

## Frameworks Introduced
- **Compare to baseline**: Instead of measuring against the perfect version, ask: how do customers solve this today, without the feature? What frustrating workaround does this eliminate? "Better than what they have now" beats "never good enough."
- **Scope hammering**: Stronger than "cutting" — repeatedly banging the scope until it fits the time box. The question battery for anything that comes up:
  - Is this a must-have for the new feature?
  - Could we ship without this?
  - What happens if we don't do this?
  - Is this a new problem or a pre-existing one customers already live with?
  - How likely is this case to occur?
  - When it occurs, which customers see it — everyone or an edge case?
  - What's the actual impact when it happens?
  - How aligned is the affected use case with our intended audience?
- **Must-haves vs nice-to-haves**: Must-haves are tasks the scope isn't done without. Nice-to-haves carry a leading `~`, may linger after a scope is "done," and usually never get built — marking them *is* the hammering.
- **Extension criteria (rare)**: Extend a couple weeks only when (1) outstanding tasks are true must-haves that survived every hammering attempt AND (2) all remaining work is downhill — no unsolved problems, no open questions. Uphill work at the deadline points to a shaping hole: put the project back on the shaping track instead.

## Key Concepts
- **Scope grows like grass**: Scope creep isn't bad actors — projects are opaque at the macro scale, and real work reveals both complexity and endless improvables. Don't try to stop growth; give teams tools, authority, and responsibility to constantly cut.
- **Cutting scope ≠ lowering quality**: Choosing what's core vs peripheral makes the product better *at some things*, differentiating it competitively. Stay extremely picky about code, visual design, copy, and performance quality on what ships.
- **QA is for the edges**: One QA person hunts edge cases late in the cycle; designers and programmers own basic quality (writing their own tests). QA is a level-up, not a gate. QA-discovered issues are nice-to-haves by default; the team triages, promoting some to must-haves by dragging them onto the relevant scope's list.
- **Code review, same posture**: Ship without waiting for it; do it when time allows — a teaching opportunity, not a checkpoint.
- **Cool-down as slack**: A team slightly over with a few must-haves can use cool-down to land — but habitually running into cool-down signals shaping or performance problems.

## Mental Models
- Pride in work is fuel — **aim it at the baseline**, not the ideal, so it powers shipping instead of delaying it.
- Keep "a **machete** in your hands" — in a fixed time box, constantly cut down the growing scope.
- Limits are what **motivate** trade-offs: without a deadline, "wouldn't it be better if…" always wins.

## Worked Example
**Triage in the final weeks.** As the cycle closes, the team's lists show finished scopes with `~`-prefixed stragglers (e.g., a finished scope carrying one nice-to-have that never got built — by design). QA files edge-case issues onto a separate incoming list; the designer-programmer pair triages: a data-loss edge case gets promoted — dragged onto the "Send" scope's list, so Send visibly isn't done until it's fixed; a cosmetic misalignment on a rarely used screen stays a `~` and dies gracefully. When someone proposes handling one more condition, the battery runs: pre-existing problem customers already live with? Edge case outside the target audience? Then it's a `~`. The team ships on time, proud of a feature that's decisively better than the workaround it replaced.

## Anti-patterns
- **Comparing up to the ideal**: "Never good enough" paralysis; endless A-vs-B design doubt while customers wait.
- **Treating QA or code review as gates**: Work queuing behind checkpoints it doesn't need.
- **Extending with uphill work outstanding**: Betting more time on unsolved unknowns — the exact bet the circuit breaker exists to refuse.
- **Cramming**: Pushing to finish every task instead of questioning whether the tasks deserve to exist.

## Key Takeaways
1. Compare down to baseline; ship what's clearly better than today's workaround.
2. Scope hammer with the question battery; mark nice-to-haves `~` and let most die.
3. Own quality in the team; use QA for edge cases and code review as a bonus, never as gates.
4. Extend only for downhill must-haves — and treat even that as a warning sign.

## Connects To
- **Ch 3**: Fixed time, variable scope is the principle being exercised here.
- **Ch 8**: The circuit breaker gives these decisions their teeth.
- **Ch 11**: The `~` convention and scope lists are the mechanics.
