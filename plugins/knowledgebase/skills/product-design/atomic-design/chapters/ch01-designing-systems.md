# Chapter 1: Designing Systems

## Core Idea
The page is an obsolete unit for scoping and building web experiences; design systems — documented in style guides and centered on pattern libraries — are how teams create consistent, durable UIs for a multi-device world. Create design systems, not pages.

## Frameworks Introduced
- **The page metaphor critique**: Effort is determined by the functionality and components *within* pages, not the number of pages. A "30,000-page university site" may be three content types and two layouts.
  - When to use: scoping, estimating, and framing any web project.
  - How: inventory components and content types instead of counting pages; estimate against those.
- **The style guide ecosystem**: Five interlocking style guide flavors — brand identity, design language, voice and tone, writing, code — plus the pattern library (frontend style guide), which is the book's focus.
  - When to use: deciding what documentation an organization needs and how each guide informs the others.
- **"Tiny Bootstraps for every client" (Dave Rupert)**: Don't adopt someone else's design system; create your own. Responsive deliverables should look like fully functioning Bootstrap-style systems custom-tailored to the client.
  - When to use: whenever a team proposes adopting Bootstrap/Foundation wholesale for a branded product.
- **Design atmosphere (Andy Clarke)**: The feel evoked by color, texture, and typography — independent of layout, visible at every screen size. Establish it early with style tiles (Samantha Warren) or element collages (Dan Mall) instead of full comps.
- **Capital-A Agile vs lowercase-a agile (Brett Harned)**: You likely won't adopt the full Agile methodology; adopt the informal spirit — cross-disciplinary teams, get into the final environment faster, ship early and often, break big tasks into small components — and *say what you will be*.

## Key Concepts
- **Modularity**: Breaking giant responsibilities into smaller manageable chunks; now pervasive across strategy, process, content (COPE — Create Once, Publish Everywhere), code (OOCSS, SMACSS, BEM), and visual design.
- **Pattern library**: Also called frontend style guide, UI library, or component library — the cornerstone of modern interface design; documents the UI components of an experience.
- **Magic Escalator of Acquired Knowledge (Jared Spool)**: Users climb it by learning your interface; monolithic redesigns knock them off and force costly relearning.
- **Special snowflake syndrome**: Departments believing they have unique problems demanding unique solutions; exposing the design system via a style guide counters it.
- **Style tiles**: One-page explorations of color, type, and texture (Samantha Warren).
- **Element collages**: Exploded collages of interface elements demonstrating design atmosphere applied to real UI pieces (Dan Mall).

## Mental Models
- Think of a UI framework as sci-fi jumpsuits: fast and uniform, but every brand ends up dressed the same. Use one when speed to MVP outweighs brand identity; build your own system when it doesn't.
- Use the framework-threshold test: when time spent modifying, extending, and fighting a framework exceeds its initial speed gains, the framework has stopped paying for itself.
- Treat pattern libraries like accessibility and performance: baked into the workflow by default, not a line item stakeholders can cut.

## Anti-patterns
- **Monolithic redesign every 3–8 years**: Disorients users and never fixes the process root cause; New-And-Shiny™ becomes Old-And-Crusty™ and the cycle repeats. Ship iteratively instead.
- **Adopting a framework's naming wholesale**: Subscribing to someone else's structure and vocabulary (e.g. Bootstrap's "jumbotron") that doesn't fit your organization's lexicon.
- **Framework bloat**: Shipping unused framework CSS/JS to users, slowing page loads.
- **Style guide as auxiliary project**: Treated as "nice to have," it's first on the chopping block. It's the component parts of the final product, not a side deliverable.
- **Pattern library without methodology or context**: "Loosely arranged sprays of modules" that don't say when, how, or where components get used.

## Worked Example
Frost's five clicks through his health insurer's site hit four distinct interface designs, some untouched since 1999. The cost wasn't aesthetic: by the payment form he no longer trusted the company to process his card securely. The fix isn't a redesign of the payment page — it's a style guide encouraging reuse so every team (including third-party payment portals, which can consume the same documented styles) draws from one set of patterns. This is the book's recurring move: an experience-level symptom traced to a missing system-level tool. MailChimp saw the inverse: patterns extracted from just four primary app screens turned out to cover most subsequent pages ("man, this system will actually work here and here" — Federico Holgado), which is the speed payoff that justifies the up-front cost.

## Key Takeaways
1. Scope projects by components and content types, never by page count.
2. Style guides deliver seven benefits worth naming in a pitch: consistency/cohesion, speed, collaborative workflow, shared vocabulary, education/documentation, easier testing, and a long-haul foundation that survives even future redesigns.
3. The known challenges are equally nameable: the hard sell, time cost, auxiliary-project status, maintenance/governance gaps, audience confusion, lack of context, and lack of methodology. Chapter 4 addresses selling; chapter 5 addresses governance.
4. A shared vocabulary ("Blocks Three-Up") is a primary deliverable of a style guide, not a side effect — it prevents cross-discipline communication breakdowns.
5. Even a total visual redesign keeps most structural building blocks (forms, buttons, headings), so a pattern library is a durable investment.

## Connects To
- **Ch 2**: Atomic design is the methodology answering this chapter's closing complaint — pattern libraries lacking structure.
- **Ch 4**: How to sell, pitch, and workflow the design system this chapter motivates.
- **Ch 5**: Maintenance and governance — the challenge flagged here as make-or-break.
- **OOCSS / SMACSS / BEM**: The parallel modular-CSS movement; atomic design is technology-agnostic but rides the same wave.
