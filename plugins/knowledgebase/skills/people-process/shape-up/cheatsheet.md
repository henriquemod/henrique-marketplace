# Cheatsheet — Shape Up

## Decision rules
- **New raw idea arrives** → say "Interesting. Maybe some day." Never yes, never no, never a backlog entry — because first contact is too early to commit and enthusiasm sets expectations.
- **Before discussing any solution** → set the appetite (Small Batch 1–2w / Big Batch 6w), because the appetite changes which solution is "good."
- **Request is a feature name** ("add a calendar") → ask *when* the requester hit the wall, not *why* they want it; design against that story.
- **Project pitch reads "redesign X" / "X 2.0"** → reject as grab-bag; demand a single driving problem before shaping.
- **Shaping fidelity** → flow problem: breadboard (places / affordances / connections). Visual-arrangement problem: fat marker sketch. Never wireframes — they bias everyone downstream and make estimation worse.
- **Asking an expert about feasibility** → ask "possible in six weeks?", never "possible?" — everything is possible, nothing is free.
- **Found a hole in the concept** → patch it by dictating the simpler behavior now (even if "worse"), because that trade-off is nearly impossible under cycle pressure.
- **Pitch missing any of: problem, appetite, solution, rabbit holes, no-gos** → not bettable; back to the shaping track.
- **Pitch didn't win the bet** → let it go. If it matters, someone will lobby again with fresh context.
- **Mid-cycle interruption request ("just one day")** → refuse; worst case it waits six weeks. Only true crises (data loss, app down) break a cycle.
- **Project not done at cycle end** → circuit breaker: no extension, re-shape, re-bet. Exception ONLY if remaining work = downhill must-haves that survived hammering.
- **Bug reported** → cool-down, or shape a pitch for the table, or the annual bug smash. A bug is not automatically more important than planned work.
- **Choosing what to build first in a cycle** → core AND small AND novel; start in the middle, stub the periphery (hard-code auth, mock data).
- **Ordering scopes** → scariest/most-unknown uphill first; routine polish last (work expands to fill time).
- **"Wouldn't it be better if…" late in cycle** → run the hammer battery: must-have? ship without it? pre-existing problem? who actually hits it? Default answer: `~` nice-to-have.
- **Deciding if it's good enough to ship** → compare down to baseline (today's workaround), never up to the ideal.
- **Post-launch outcry** → wait a few days; a vocal minority overreacts to change. New requests are raw ideas → shape → next betting table.
- **Brand-new product** → R&D mode: general bet, one team, shaping+building blurred, features half-built to validate architecture. No feature bets until the concrete pours.

## Thresholds & defaults
| Knob | Value |
|---|---|
| Cycle length | 6 weeks |
| Cool-down | 2 weeks |
| Team | 1 designer + 1–2 programmers (+ QA late) |
| Small batch project | 1–2 weeks |
| Scope size | finishable in a few days |
| Chowder list | > 3–5 items ⇒ a scope is hiding |
| Orientation silence | step in after ~3 days |
| Betting table | ≤ 1–2 hours, pitches pre-read, seniormost people, no approval step after |
| Extensions | rare; couple weeks max; downhill must-haves only |
| Bug smash | ~once a year, holiday cycle |

## Tells & smells
- Task list with everything checked but nothing demoable → horizontal-layer trap; integrate one vertical slice.
- Scope named "front-end" / "bugs" → junk drawer; it will never be done; redraw.
- Hill dot motionless for days → someone's stuck or the scope bundles independent parts; split it.
- Dot backslides downhill → uphill was climbed with the head, not the hands; validate by building.
- Task count *rising* mid-project → normal: discovery, not regress. Judge by uphill/downhill instead.
- Estimation feels impossible → you're uphill; "percent complete" is a meaningless question there.
- Team habitually shipping during cool-down → shaping hole or team performance problem.
- "We'll know it when we see it" from the team → the shape was words-only; too abstract.
- Designer says "ignore this mockup detail" → the shape was too concrete; details read as direction.

## Uphill thirds (status language)
1/3 "I've thought about this" → 2/3 "I've validated my approach" → 3/3 "built far enough that no unknowns remain" → over the top, all execution.
