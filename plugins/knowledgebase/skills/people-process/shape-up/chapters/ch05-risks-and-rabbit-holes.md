# Chapter 5: Risks and Rabbit Holes

## Core Idea
Well-shaped work has a thin-tailed risk distribution — it might run a week over, but no more. Rabbit holes (technical unknowns, unsolved design problems, misunderstood interdependencies) fatten the tail into multiples of the appetite, so hunt them down and eliminate them before betting.

## Frameworks Introduced
- **Thin-tailed vs fat-tailed risk**: The shaping quality test. A project with independent, well-understood parts that assemble in known ways is thin-tailed. One hole can mean 2× –10× the appetite — or no solution at all.
- **Slow-motion walkthrough**: Walk a use case step by step through the sketched solution: how exactly does a user get from start to end? Reveals gaps and missing pieces.
- **Viability questions** for each part:
  - Does this require new technical work we've never done before?
  - Are we making assumptions about how the parts fit together?
  - Are we assuming a design solution exists that we couldn't come up with ourselves?
  - Is there a hard decision we should settle in advance so it doesn't trip up the team?
- **Declare out of bounds**: Explicitly mark use cases you aren't supporting, before the team's completeness instinct finds them.
- **Cut back**: Flag nice-to-haves that snuck in during sketching as unnecessary; the concept must be valuable without them.

## Key Concepts
- **Patching holes by dictating**: Sometimes the shaper settles a decision in the shape ("completed items stay exactly as they work today") specifically to remove uncertainty — even when a "better" design exists — because that trade-off is nearly impossible to make under cycle pressure.
- **Present to technical experts**: Before writing the pitch, walk experts through the concept at a whiteboard ("friendly-conspiratorial" mood; keep the clay wet — no polished doc/slides). Rebuild the concept from the beginning; only then invite revisions and simplifications.
- **"Is it possible?" is the wrong question**: In software everything is possible and nothing is free. Ask **"Is X possible in six weeks?"**

## Mental Models
- You're hunting **time bombs**, not collecting opinions — frame expert reviews that way.
- As shaper, optimize for **basic quality and capped risk**, not the ultimate design.

## Worked Example
**Patching To-Do Groups.** The dividers concept (loose vs grouped to-dos) looked solved until they asked: where do *completed* items display? Bottom of each group? Bottom of the list with repeated dividers? Rethink completed items entirely? Experience said changing completed-item rendering has deep UX, navigation, and performance implications — a classic hole that would hand the team "a tangled knot of interdependencies… under deadline." The patch: leave completed items exactly as before, just append the group name to each. Slightly messy, drastically simpler — kept everything that made the project worth doing and cut off the tail of risk. The pitch then called out this patch explicitly so nobody downstream would trip on it. Contrast: a home-screen redesign bet made *without* validating a viable approach existed — no one could find a design within six weeks and the project was abandoned.

## Anti-patterns
- **Assuming "the designer will figure it out"**: Betting on unvalidated design problems is how projects die mid-cycle.
- **Asking experts "is this possible?"**: Invites a useless yes; anchor the question in the appetite.
- **Leaving alluring dead ends**: An unpatched hole invites a designer to burn days chasing "maybe if I experiment with the styling…"

## Key Takeaways
1. Before betting, make the risk profile thin-tailed: walk the use case in slow motion and question every part's viability.
2. Patch holes by deciding in advance; cut nice-to-haves; declare out-of-bounds cases.
3. Validate risky assumptions with technical experts at a whiteboard — hunting for time bombs, appetite in hand.
4. Output: elements + patches + fences = a solid, de-riskable bet.

## Connects To
- **Ch 6**: Rabbit holes and no-gos become named pitch ingredients.
- **Ch 8**: The circuit breaker is the backstop when de-risking missed something.
- **Ch 13**: "Declare out of bounds" prefigures scope hammering.
