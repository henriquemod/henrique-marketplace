# Chapter 8: Bet Six Weeks

## Core Idea
Bets replace planning: a bet has a payout (something meaningful ships), is a commitment (six uninterrupted weeks), and caps the downside (the circuit breaker — no default extensions). Cycles are six weeks with a two-week cool-down between.

## Frameworks Introduced
- **Six-week cycle + two-week cool-down**: Two-week sprints are too short to build anything meaningful and carry crushing planning overhead. Six weeks is long enough to finish, short enough to feel the deadline from day one. Cool-down is unscheduled time: fix bugs, explore ideas, breathe, hold the betting table.
- **The betting table**: A cool-down meeting (Basecamp: CEO, CTO, senior programmer, product strategist; an hour or two, pitches pre-read) whose output is the cycle plan. The most senior people are present, so there's no second step of approval — and nobody can interfere afterward.
- **The three meanings of a bet**:
  1. **Payout** — shaped so something meaningful is *finished* at the end, not incremental progress.
  2. **Commitment** — the team gets the entire six weeks, uninterrupted. "Just a few hours" is never just a few hours.
  3. **Capped downside** — lose at most six weeks; never spend multiples of the appetite.
- **The circuit breaker**: Projects that don't ship in the cycle don't get extensions by default. Eliminates runaway projects, forces re-shaping ("if it didn't finish, we did something wrong in the shaping"), and motivates team ownership of trade-offs.
- **Standardized team/project sizes**: One designer + one or two programmers (+ QA late in the cycle). **Big batch** team: one project all cycle. **Small batch** team: several 1–2-week projects, self-juggled to all ship by cycle end.
- **Bug strategies (bugs don't interrupt cycles)**: (1) fix in cool-down; (2) shape a pitch and bring it to the betting table; (3) an annual holiday **bug smash** cycle.

## Key Concepts
- **Momentum is second-order**: You can't describe progress with one point; pulling someone away for a day loses the built-up momentum too. "Losing the wrong hour can kill a day. Losing a day can kill a week."
- **Clean slate**: Bet only one cycle ahead; never auto-carry scraps of old work. Multi-cycle visions stay in your head — shape each cycle's concrete six-week target separately.
- **Bugs aren't automatically urgent**: All software has bugs; only true crises (data loss, app down) interrupt. Most can wait six weeks; many never need fixing.
- **Betting-table questions**: Does the problem matter? Is the appetite right? Is the solution attractive? Is this the right time? Are the right people available?

## Mental Models
- **Calendar Tetris**: Overlapping fractional availability makes planning miserable; standard cycles and team sizes dissolve it.
- Appetite pushback decodes: "no to six weeks" often means something else — ask "how would you feel if we could do it in two weeks?" to surface the real objection (e.g., an unwanted dependency).
- Real estate on core screens is **sold, not given** — a button in the corner of the home page has an invisible price.

## Worked Example
**An appetite negotiation at the table.** A stakeholder balks at six weeks for a pitch. Paths: (1) the shaper adds missing problem evidence — "support goes through 11 time-consuming steps to resolve this"; (2) probing reveals the objection isn't time at all ("I don't want another dependency in that area of the app"); (3) the shaper lets it go; (4) the shaper returns with a two-week version or better research. Separately, staffing weighs expertise (front-end heavy? needs a scope-hammer person?), variety (someone who's done a string of small batches may want a big batch), and vacations. After decisions, one message announces the cycle's bets and teams to the whole company.

## Anti-patterns
- **Two-week sprints**: Planning overhead eats the output; momentum resets before it forms.
- **Extending by default**: Investing multiples of the appetite in a concept that needs rethinking.
- **Interrupting for "just one day"**: Breaks the commitment and the compounding momentum.
- **Design work at the table**: A few moments, then "okay, we're not doing design here."

## Key Takeaways
1. Bet six uninterrupted weeks on shaped pitches; hold the table during a two-week cool-down.
2. Enforce the circuit breaker: no default extensions; unfinished work must be re-shaped and re-bet.
3. Standardize teams (1 designer + 1–2 programmers) and batch sizes to kill Calendar Tetris.
4. Handle bugs via cool-down, the betting table, or an annual bug smash — never by breaking a cycle.
5. Keep a clean slate: one cycle of commitment at a time preserves your options.

## Connects To
- **Ch 5**: Shaping quality determines whether the circuit breaker ever trips.
- **Ch 13**: Rare extension criteria — all must-haves and all downhill.
- **Ch 15**: Adoption options if you can't restructure everything at once.
