# Chapter 10: Get One Piece Done

## Core Idea
Within the first week or so, integrate one small vertical slice — working UI wired to working code — instead of building horizontal layers that are supposed to converge in the 11th hour. Tangible early proof beats a pile of checked-off tasks nothing can demo.

## Frameworks Introduced
- **Integrate one slice**: Cut vertically through front-end and back-end on one piece. Design-only work stays hypothetical; back-end-only work can't be judged without interaction.
- **Three criteria for what to build first**:
  1. **Core** — without it the rest means nothing (visibility toggle, not "rename a client").
  2. **Small** — finishable end-to-end in a few days, to build momentum.
  3. **Novel** — prefer what you've never done before; it eliminates uncertainty and teaches you something.
- **Affordances before pixel-perfect screens**: Programmers only need endpoints — inputs, buttons, places data appears. Font, color, spacing, layout come after the raw affordances are wired. "First make it work, then make it beautiful."
- **Program just enough for the next step**: Strategically patchy back-end — controller without model, mock data, routes between stubbed screens, hard-coded HTTPAuth instead of real authentication — whatever unblocks judging the real questions.

## Key Concepts
- **The insecurity of horizontal progress**: "Lots of things are done but nothing is really done" — teams feel unsafe with no one thing to click.
- **Back-and-forth, not hand-off**: Design and programming take turns layering affordances, code, and styling on the same piece, clicking through the working feature-in-progress to decide what's next.
- **Start in the middle**: Don't build login first, or project-creation before the interesting problem. Jump to the novel core and stub everything around it.

## Mental Models
- Judge early UI by whether it answers: **Does it make sense? Is it understandable? Does it do what we want?** — never by polish.
- A first-pass interface should look **more like a breadboard than a mock-up**: default browser link colors, plain black borders, barely any style — yet encoding real decisions.

## Worked Example
**Clients in Projects (Basecamp 3).** Pitch elements: Client Access (major back-end/caching), Client Management, and a per-content **Visibility Toggle**. The designer picked the toggle — the most central UI, the piece demos would show. No pixel-perfect mockup: he experimented with affordances (radio buttons? checkbox? stateful button?) directly in HTML templates. The programmer didn't wait — the pitch gave enough direction to start spiking the access model. When the designer had a direction, the programmer wired the toggle to appear on supported content types, change state, and save to the database — without actually changing visibility yet. The designer could now click it with live data on staging. ~Three days in, the designer demoed the working toggle to a manager; a few tweaks later it was called done. One core piece designed, implemented, demoed, settled — confidence for team and management alike. Meanwhile a course-registration app's first screen used a hand-written HTML form whose crude pulldowns encoded real pricing and scheduling logic decisions, and an interview-capture app shipped its first testable piece behind hard-coded HTTPAuth.

## Anti-patterns
- **Building horizontal layers** ("all the screens", "all the models") and praying they integrate at the end.
- **Waiting for design**: Programmers idle until pixel-perfect mocks arrive — the pitch has enough for foundational modeling.
- **Polishing before validating**: Iterating on visual styling before the interaction is proven to make sense.
- **Starting at the edges**: Login screens and setup flows first — they teach you nothing.

## Key Takeaways
1. Ship one core, small, novel slice end-to-end in the first week or so.
2. Wire raw affordances early; defer visual styling until the interaction is validated.
3. Keep back-end work strategically patchy — just enough for the next design step.
4. Start in the middle; stub the periphery.

## Connects To
- **Ch 9**: This is how discovered tasks start flowing.
- **Ch 11**: The one-piece practice generalizes into scopes.
- **Ch 4**: Affordance-first design echoes breadboarding primitives.
