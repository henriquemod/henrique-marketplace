# Chapter 13: Refactoring Toward Deeper Insight

## Core Idea
Refactoring toward deeper insight is not code cleanup — it is an ongoing, model-level process driven by three focuses: live in the domain, keep looking at things a different way, and maintain an unbroken dialog with domain experts. It superimposes model refinement on top of conventional micro-refactoring.

## Frameworks Introduced

- **REFACTORING TOWARD DEEPER INSIGHT (synthesis of Part III)**: When code is awkward — or even tidy code whose language is disconnected from domain experts, or where new requirements don't fit naturally — suspect the model, not just the code.
  - When to use: Continuously, as part of exploring the domain, educating developers, and aligning developers with domain experts.
  - How: (1) Sense the trouble spot — the hardest, most uncertain step; (2) brainstorm with colleagues and domain experts to find the missing concept or wrong relationship; (3) draw on systematized knowledge (analysis patterns, design patterns, domain literature); (4) code the refined model, iterating.
  - Why it works / failure mode: It converts learning into design, so the model keeps pace with team understanding. Failure mode: waiting for full justification before refactoring — by the time you can prove the case, the awkward design is more elaborated, more embedded, and far costlier to fix.

- **Exploration Teams**: Small, self-assembled, temporary groups that attack a modeling problem too large for on-the-fly refactoring.
  - When to use: When the search for a new model needs more time and more heads than a keyboard session — subtle domain issues, missing concepts, structural doubts.
  - How: Initiators pick 2–3 others with modeling skill or domain knowledge (include a domain expert if there are subtleties). Meet 30–90 minutes: sketch UML, walk scenarios with the objects, verify the expert understands and finds the model useful. Either code it or sleep on it and reconvene a couple of days later. Two or three short spaced meetings should yield a design worth trying.
  - Keys: **Self-determination** (assemble on the fly, disband after; no standing structure), **Scope and sleep** (stuck = scope too big; pick a smaller aspect), **Exercising the UBIQUITOUS LANGUAGE** (the session's real output is a refined LANGUAGE the developers formalize in code).

- **Timing criteria for refactoring**: Refactor when (1) the design does not express the team's current understanding of the domain; (2) important concepts are implicit and you see a way to make them explicit; or (3) you see an opportunity to make some important part of the design suppler.
  - When to use: As the default posture — push beyond the comfort zone toward favoring refactoring, without being absolute.
  - How (limits): Don't refactor the day before a release. Don't build "supple designs" that are technical virtuosity without cutting to the domain's core. Don't adopt a "deeper model" no domain expert would use, however elegant.

## Key Concepts

- **Initiation**: A deep-insight refactoring can start from awkward code, from tidy code whose language misfits the experts, from requirements that won't fit, or purely from developer learning.
- **Prior Art**: Ideas absorbed from outside — domain literature, analysis patterns, design patterns, established formalisms — that feed knowledge crunching without dictating a recipe.
- **Formalism adaptation**: When a common formal system (arithmetic, predicate logic) fits part of the domain, factor that part out and adapt its rules for a tight, readily understood model.
- **A design for developers**: Software serves developers as well as users; a supple design communicates intent, makes consequences of change predictable, and limits mental overload by reducing dependencies and side effects.
- **Selective fine-graining**: A deep model is fine-grained only where most critical to users — flexibility where change is common, simplicity elsewhere.
- **Punctuated equilibrium**: The rhythm of model evolution — long periods of steady refinement interrupted by short bursts of rapid change (breakthroughs), then a new equilibrium.
- **Crisis as opportunity**: A suddenly obvious inadequacy in the model signals the team has reached a new level of understanding from which a far better model is conceivable.

## Mental Models

- Think of the classic keyboard refactoring scenario as necessary but not the whole story — superimpose model-level refactoring on top of micro-refactoring.
- Think of model evolution as punctuated equilibrium, not gradualism: steady refinement, then a breakthrough that shakes everything up, then refinement again.
- When the model suddenly looks poor, treat it as elevation, not failure — you can only see the gaping hole because your viewpoint rose.
- Weigh the invisible costs: the risk of keeping an awkward design and the cost of working around it are as real as the visible risk and cost of changing code.

## Anti-patterns

- **Demanding justification before every refactoring**: Software development isn't predictable enough to calculate the benefit of a change or the cost of not making it; requiring proof makes a hard thing impossibly hard and squelches refactoring or drives it underground.
- **Waiting for a complete case**: By then the project has already paid heavy costs and the target code is more elaborated and embedded — the change got harder while you waited.
- **Supple-design virtuosity**: Elegant technical demonstrations that don't cut to the core of the domain add polish without insight.
- **Expert-proof "deep models"**: A model you couldn't convince a domain expert to use is not deeper, however elegant.
- **Dragging out exploration**: Long-running design efforts don't help; being stuck means the scope is too big — shrink it.
- **Reinventing the wheel**: Ignoring domain literature and analysis patterns forfeits richer, quicker, more expert-familiar results.

## Worked Example
Evans sketches the recurring exploration-team scenario rather than a domain case: developers hit a design problem too big for on-the-fly refactoring. They pull in two or three colleagues — strong modelers or people who know that domain area — plus a subject matter expert, and take over a conference room or coffee shop for 30–90 minutes. They sketch UML, walk scenarios through the objects, and test whether the expert finds the model useful. Happy? They go code it. Unsure? They disperse, work on other things, and reconvene two days later — more confident after sleeping on it — reach conclusions, and code the new design. The team then disbands; no standing committee, no long-lived structure. The refined UBIQUITOUS LANGUAGE from the session is what the original developers carry back and formalize in code.

## Key Takeaways
1. Focus on three things: live in the domain, keep looking at things differently, and keep an unbroken dialog with domain experts.
2. Suspect the model behind the code — awkwardness, expert-disconnected language, or ill-fitting requirements all point to a missing or wrong concept.
3. Assemble small, temporary exploration teams for hard modeling problems: a few people, a few short spaced meetings, then disband.
4. Feed knowledge crunching with prior art — domain books, analysis patterns, design patterns, formal systems — instead of inventing everything.
5. Refactor when the design lags the team's understanding, when implicit concepts can be made explicit, or when a key part can be made suppler — and don't wait for airtight justification.
6. Expect punctuated equilibrium: breakthroughs are rare, look like crises, and produce a large share of the changes that lead to a deep model and supple design.

## Connects To
- **Ch 8 (Breakthrough)**: The "crisis as opportunity" bursts described here are the breakthroughs Ch 8 narrates in full with the loan-syndication story.
- **Ch 9 (Making Implicit Concepts Explicit)**: The second timing criterion — implicit concepts you can make explicit — is Ch 9's whole subject.
- **Ch 10 (Supple Design)**: "A design for developers" summarizes why suppleness matters; the third timing criterion targets it.
- **Ch 11 (Applying Analysis Patterns)** and **Ch 12 (Relating Design Patterns to the Model)**: The "Prior Art" section names both as feeds into knowledge crunching.
- **Ch 1 (Crunching Knowledge)** and **Ch 2 (Communication and the Use of Language)**: Exploration teams are knowledge crunching in miniature, exercising the UBIQUITOUS LANGUAGE.
- **Fowler's Refactoring / XP continuous refactoring**: The conventional micro-refactoring practice this chapter extends to the model level.
