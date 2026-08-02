# Chapter 2: Design Principles

## Core Idea
Design principles are agreed criteria for what constitutes good design for *your* product — they work only when they're authentic, actionable, opinionated and memorable, and they function as the grammar rules for creating and combining patterns.

## Frameworks Introduced
- **Four Qualities of Effective Design Principles**:
  1. *Authentic and genuine* — "Simple. Useful. Enjoyable." are givens, not principles (so are accessibility and performance). A real principle grounds an interpretable quality in your product's context: TED's "Be timeless, not cutting edge" concretely means no parallax or trend-driven features unless they solve a real problem for many users.
  2. *Practical and actionable* — a principle should tell a new team member how to act. Test: could someone apply it by walking the interface? FutureLearn's "No needless parts — if you can't explain what an element is for, it shouldn't be there" beats "Make it simple" because it can be executed as an audit question. Pair every principle with a real interface example where it's clearly embodied.
  3. *They have a point of view* — good principles resolve conflicts by ranking values. Salesforce Lightning: "Clarity. Efficiency. Consistency. Beauty." applied strictly in that priority order. Medium: "Direction over Choice" — the editor deliberately traded formatting options for focus.
  4. *Relatable and memorable* — if nobody in the company can recite them, improve them. Keep **three to five** (working memory holds ~4). Airbnb's four ("Unified, Universal, Iconic, Conversational") gate every new component; Spotify compressed theirs into the acronym TUNE (tone, usable, necessary, emotive) — "is it in TUNE?" is asked in every critique.
- **Vague → Practical rewrites** (the chapter's rewriting technique):
  - "Make it clear" → "Only one number 1 priority. What should users see and do first?"
  - "Make it simple" → "Make it unbreakable — designed for exploration, impossible to mis-tap" (Pinterest)
  - "Make it useful" → "Start with needs — do research, talk to users, don't make assumptions" (GDS)

## Key Concepts
- **Design principles**: shared guidelines capturing what good design means for the team and how to achieve it.
- **Principle scope spectrum**: brand-focused (Pinterest), team-operations (GDS "Do less"), per-project manifestos (Dan Mall), century-old company values (Jack Daniel's).
- **Value intensity**: Atlassian keeps one set of values ("Bold, Optimistic, Practical with a wink") across all touchpoints but modulates their intensity per stage — bold marketing, practical product. "Nobody wants a bold support page."
- **Principles as grammar**: rules for creating patterns and combining them in ways that make intrinsic sense; principles and patterns continuously refine each other.

## Mental Models
- Use the *new-hire test*: "Share the five things that matter most when designing here" — whatever you'd actually say is closer to your real principles than the brand deck.
- Use the *recall test*: ask random colleagues to name the principles; hesitation or a lookup means they're not in use.
- When two values conflict (usable vs flexible, alive vs utilitarian), reach for the principle that ranks them — that's what it's for.

## Anti-patterns
- **Universal platitudes**: principles any product would claim guide nothing.
- **Multiple competing principle sets** (brand vs UX vs per-team): can fragment the system; Atlassian unified theirs to "connect the dots" across marketing, product and support.
- **Principles as brochure copy**: writing for corporate identity or careers pages instead of for the people building the product yields vagueness.
- **Set-and-forget**: principles drift — dilute or ossify — unless tested in daily critiques and iterated.

## Worked Example
How principles materialize into concrete patterns:
- **Medium** needed a rich-text editor (functional requirement); "Direction over Choice" drove picking the *simplest possible* editor out of all candidates.
- **TED**: clarity of message over aesthetics → the hero banner pattern is built to accommodate long talk titles rather than clipping them; the image-rich home page was postponed until a compression tool protected performance.
- **Atlassian**: "Optimistic" became the optimistic interface — in Jira, a card moves from "In progress" to "Done" instantly while checks and validations run in the background; "Practical with a wink" lives in friendly microcopy, feedback messages and onboarding.

Defining your own, in order: **start with the purpose** (TED: "spread the talks as far and wide as possible" → inclusive, accessible, performant → "timeless"); **find shared themes** (have team members individually write their five principles plus a live interface example, then compare across disciplines and tenure); **focus on the right audience** (the makers); **test and evolve** (make principles part of critiques).

## Key Takeaways
1. Ground every principle in product context: define what "simple" or "delightful" means *here*, with a pointable interface example.
2. Rank your principles or state the trade they resolve; an unranked list won't settle disagreements.
3. Keep 3–5 principles; memorability is a functional requirement, not polish.
4. Write principles for designers, developers and content people — not for marketing collateral.
5. Expect co-evolution: patterns embody principles, and refined patterns reshape principles.

## Connects To
- **Ch 1**: purpose and ethos, which principles must express.
- **Ch 3 / Ch 4**: how principles guide the choice and execution of functional and perceptual patterns.
- **Ch 6**: TED's system (rules vs creativity) revisited as a system parameter case study.
- **External**: GDS Design Principles; Salesforce Lightning Design System; Dieter Rams' ten principles (as "givens," not differentiators).
