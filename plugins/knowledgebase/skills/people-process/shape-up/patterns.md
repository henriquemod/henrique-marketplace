# Patterns & Techniques — Shape Up

## Setting the Appetite
**When to use**: Any raw idea, before any solution discussion.
**How**: Decide how much time the idea is worth — Small Batch (1–2 weeks) or Big Batch (6 weeks). Too big for six weeks? Narrow the problem or break off a shapeable part.
**Trade-offs**: You may under-invest in an idea whose value is not yet visible; the soft "no" keeps the door open.

## Narrowing the Problem
**When to use**: Vague or feature-shaped requests ("add a calendar").
**How**: Flip "What could we build?" to "What's really going wrong?" Ask the requester *when* they wanted it and what workflow broke down. Design against that specific story.
**Trade-offs**: Requires research conversations; capped by the appetite — walk away if you can't pin the pain point.

## Breadboarding
**When to use**: Working out a flow's components and connections when visual layout isn't the core problem.
**How**: Words only. Places (underlined names), affordances (listed below the line), connection lines between them. Play the use case through; jump between alternative topologies cheaply.
**Trade-offs**: Illegible to outsiders; needs translation (embedded sketches) before pitching.

## Fat Marker Sketching
**When to use**: Ideas that are inherently visual — the 2D arrangement is the problem.
**How**: Draw with strokes too broad for detail (Sharpie / large iPad pen). Iterate on arrangement, not styling.
**Trade-offs**: Can smuggle in accidental layout commitments; watch for attachment to non-core elements.

## Rabbit Hole Hunt (De-risking)
**When to use**: After elements are sketched, before writing the pitch.
**How**: Walk a use case in slow motion; ask of each part: novel technical work? assumed fit? assumed design solution? hard decision to settle now? Patch holes by dictating a simpler behavior; declare out-of-bounds cases; cut nice-to-haves.
**Trade-offs**: Dictated patches may be "objectively worse" designs — accepted deliberately to cap the risk tail.

## Expert Walkthrough
**When to use**: Technical assumptions in a shaped concept you can't verify yourself.
**How**: Whiteboard, friendly-conspiratorial, rebuild the concept from scratch, then invite simplifications. Ask "Is X possible in six weeks?", never "Is X possible?"
**Trade-offs**: Widens the circle before betting; keep it to one or two experts.

## The Five-Ingredient Pitch
**When to use**: Presenting any shaped project for betting; reused at kick-off.
**How**: Problem (one specific story) → Appetite → Solution (elements, embedded/annotated sketches) → Rabbit holes (patches spelled out) → No-gos. Post asynchronously for hole-poking before the table.
**Trade-offs**: Writing fidelity costs shaper time; skimping pushes risk onto the team.

## The Betting Table
**When to use**: During each cool-down, to plan the next cycle.
**How**: Senior-most people, pitches pre-read, an hour or two. Ask: problem matters? appetite right? solution attractive? right time? right people? Output: cycle plan + company-wide announcement. No design work at the table.
**Trade-offs**: Requires genuine C-level buy-in; without it, decisions get relitigated and cycles break.

## The Circuit Breaker
**When to use**: Every cycle, automatically.
**How**: Unfinished projects don't get extensions by default; they go back to shaping and must win a new bet. Rare exception: all remaining work is downhill must-haves.
**Trade-offs**: Occasionally kills work that was one honest week from done — the price of never funding runaway projects.

## Get One Piece Done
**When to use**: First week of every cycle.
**How**: Pick a first target that is core, small, and novel. Build it vertically — raw affordances wired to strategically patchy back-end (mock data, stubbed screens, hard-coded auth) — until it's clickable end-to-end.
**Trade-offs**: The stubs are throwaway; the momentum, validation, and discovered tasks pay for them.

## Scope Mapping
**When to use**: End of week one, after real work reveals structure.
**How**: Factor tasks into scopes — integrated slices finishable independently in days, tracked as one to-do list each. Test: can you see the whole project? do conversations flow? do new tasks have obvious buckets? Redraw when doneness is vague, names are generic, or a scope balloons. Keep a ≤5-item Chowder list; mark nice-to-haves `~`.
**Trade-offs**: Early scopes shuffle and rename — instability at first is normal, not failure.

## Hill Charting
**When to use**: Whenever the team owes a status signal; whenever a manager feels anxious.
**How**: Plot each scope as a dot: uphill = unknowns being solved, downhill = execution. Update in seconds; compare snapshots for movement. A motionless dot = a silent raised hand. Uphill thirds: thought about it → validated approach → built far enough to trust.
**Trade-offs**: Dots are self-reported; head-only uphill claims cause backsliding — climb with your hands.

## Scariest-First Sequencing
**When to use**: Ordering which scopes to tackle across the cycle.
**How**: Inverted pyramid — push the most unknown, most novel scopes over the hill first; leave routine screw-tightening for the final weeks.
**Trade-offs**: Early weeks show less visible polish; that's the point.

## Scope Hammering
**When to use**: Continuously, and intensively in the final weeks.
**How**: Run the battery — must-have? ship without it? consequence of skipping? pre-existing problem? likelihood? who sees it? actual impact? audience alignment? Compare down to baseline, not up to the ideal. QA findings arrive as nice-to-haves; the team promotes only what earns it.
**Trade-offs**: Ships imperfect work — deliberately; quality bars stay high on what remains.

## One Six-Week Experiment (Adoption)
**When to use**: Introducing Shape Up to a skeptical or busy organization.
**How**: Shape one conservative project; protect one designer + two programmers for six uninterrupted weeks; kick off with a full pitch; expect self-managed tasks; push for one integrated piece early. Add scope maps and hill charts in later iterations.
**Trade-offs**: A single sample; success buys credibility, not proof.

## R&D Mode (New Products)
**When to use**: Unsettled architecture — new product or genuinely novel territory.
**How**: General bet: one team, six weeks, a few tent-pole features built half-way to validate the architecture. Shaping and building blur in the same people. Flip to production bets when the ground firms up.
**Trade-offs**: No ship expectation; the deliverable is confidence in the concrete you're about to pour.
