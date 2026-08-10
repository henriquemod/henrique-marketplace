# Chapter 4: Find the Elements

## Core Idea
Move from a bounded idea in words to the elements of a software solution using two deliberately low-fidelity techniques — breadboarding and fat marker sketches — that let you explore many approaches fast without getting dragged into visual detail.

## Frameworks Introduced
- **Breadboarding**: Sketch an interface's components and connections with words only, like an electronics breadboard (all functionality, no industrial design). Three primitives:
  1. **Places** — things you can navigate to (screens, dialogs, menus). Drawn as an underlined name.
  2. **Affordances** — things the user acts on (buttons, fields, and interface copy). Written below the place's line.
  3. **Connection lines** — how affordances take the user from place to place.
  - When to use: Working out flows and what's-connected-to-what (topology) when visual arrangement isn't the core problem.
- **Fat marker sketches**: Sketches drawn with strokes so broad that adding detail is impossible (Sharpie on paper, or iPad with large pen diameter).
  - When to use: When the idea is inherently visual — the 2D arrangement *is* the problem.
- **Questions the elements must answer**: Where in the current system does the new thing fit? How do you get to it? What are the key components or interactions? Where does it take you?

## Key Concepts
- **Move at the right speed**: Two enablers — the right people (alone or one trusted partner who keeps pace, shares context, speaks frankly) and avoiding the wrong level of detail.
- **Elements are the output**: A short list of concrete components (e.g., "2-up monthly grid; dots not spanned pills; agenda list below that scrolls on tap") — extremely narrow compared to the raw idea.
- **Room for designers**: Any specific mockup from a senior person biases everyone downstream; they'll treat every detail as direction. Leaving detail out is what creates room for creativity later.
- **Not deliverable yet**: Artifacts at this stage are indecipherable to anyone who wasn't in the room — that's normal and fine.
- **No conveyor belt**: You can still walk away; nothing is committed. Shaping adds value to a raw idea by making it more actionable.

## Mental Models
- Deciding to include *an indicator light and a knob* is different from debating *chassis material and corner radius* — separate component decisions from styling decisions.
- Naming the rough stage ("fat marker") segments your own creative process so you don't jump ahead to the wrong fidelity.

## Worked Example
**Breadboarding Autopay** (invoicing tool). Start: place **Invoice** with affordance *Turn on Autopay* → connects to place **Setup Autopay** (screen or modal — topologically identical, don't decide). Debating what goes below Setup's line (credit card fields? card on file? ACH?) surfaced a functional hole: does enabling Autopay also pay the *current* invoice? One patch complicated the confirmation screen (conditional receipt). So they jumped to a different topology: make Autopay a checkbox on the existing **Pay an invoice** flow — no ambiguity about the current payment, and the existing confirmation just gains an "Autopay enabled" callout. Turning it off? Building username/password flows was beyond appetite; customers can ask the invoicer, who gets a single "disable Autopay" option on the customer detail page. Final elements: a checkbox on the pay screen + a disable option on the invoicer side. A whole design space explored in words and arrows.

## Anti-patterns
- **Starting with wireframes**: Kills breadth of exploration and drags you into unnecessary details.
- **Getting attached to layout accidents**: Fat marker sketches can smuggle in non-core layout elements (a sidebar you drew casually) — watch for it.

## Key Takeaways
1. Breadboard flows with places, affordances, and connections; use words, not pictures.
2. Fat-marker sketch when 2D arrangement is the core problem; keep the strokes too fat for detail.
3. Stop when you can play through the use case and the flow fits — output is a short elements list.
4. Deliberately leave detail out to give designers room later.

## Connects To
- **Ch 2**: These techniques implement "rough" and the right abstraction level.
- **Ch 5**: The sketched solution now gets stress-tested for rabbit holes.
- **Ch 10**: Affordances-before-pixel-perfect reappears during building.
