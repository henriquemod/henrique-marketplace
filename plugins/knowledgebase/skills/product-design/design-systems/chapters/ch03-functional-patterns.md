# Chapter 3: Functional Patterns

## Core Idea
Functional patterns are the tangible building blocks of the interface whose purpose is to enable or encourage specific user behaviors — presentation and interactions change constantly, but the behaviors they serve stay stable, so define patterns by purpose early to prevent duplication.

## Frameworks Introduced
- **Patterns Evolve, Behaviors Remain**: over three years FutureLearn's course progress module, discussion threads and course list all changed styles, layout, even functionality — but each pattern's purpose (navigate the course, engage in conversation, discover and join courses) never moved, because it stems from how the product fundamentally works. Design against the behavior, not the current rendering.
- **Six techniques for defining functional patterns**:
  1. *Pattern map* — map core modules to user journey stages (FutureLearn: Discovery → Learning → Achieving). Think in families of patterns joined by shared purpose instead of designing pages.
  2. *Interface inventory* (Brad Frost) — collect screenshots of every screen, cut out and group components (navigation, forms, buttons…). First one comprehensive; then focused inventories (headers only, color only) every few months, a couple of hours each.
  3. *View patterns as actions* — describe a pattern with a verb, not a noun. "Image header" locks it to one context; "Promote / Discover / Get inspired to join a course" reveals purpose and widens reuse. FutureLearn named theirs "Billboard" to keep the name action-focused.
  4. *Draw the content structure* — designers, developers and content strategists list the core content elements a module needs (Billboard: heading, strong call to action, eye-catching background), then sketch hierarchy and grouping. Structure sketches let markup mirror design and told FutureLearn that four divergent social-feed modules could be one "Feed item" pattern.
  5. *Place patterns on a scale* — arrange similar patterns (e.g. promotional modules) on a visual loudness scale so they don't compete for attention and you can see when a needed "volume" already exists.
  6. *Treat content as a hypothesis* — start from purpose, state what content the module expects ("concise, scannable, supplementary"), then test real content against it.

## Key Concepts
- **Functional pattern / module**: Kholmatova treats the pattern as the Platonic ideal and modules as its concrete embodiments in an interface.
- **Composition**: simple patterns combine into complex ones — a recipe card = title + image + ingredient icons + action button, each element with its own goal, all serving one shared purpose.
- **Purpose**: the behavior a pattern encourages; it determines structure, content and presentation, and defines how far a pattern can be modified before it becomes something else.

## Mental Models
- Imagine the interface read aloud by a voice: where must the voice get louder or change intonation? That's your visual loudness hierarchy — and thinking this way also helps screen-reader accessibility.
- A pattern isn't inherently visual — it could be spoken or embodied differently; only the behavior is essential.
- Content-first vs any-content paradox: resolve it by going *purpose-first* and treating content as a hypothesis to validate.

## Anti-patterns
- **Undefined patterns breed duplicates**: without shared definitions FutureLearn accumulated several course progress modules, comment variants, and multiple course cards — "before you know it, 30 different product displays and pop-over menus."
- **Noun-naming by presentation** ("Course banner"): ties the pattern to one context and content shape.
- **Patching symptoms of fragile modules**: when long copy pushed tabs below the fold, the team almost added a custom smaller heading to nudge them up — which would break again with any longer title. The structural fix (tabs at top, because they're core to the purpose) comes from purpose-first design.

## Worked Example
Content-as-hypothesis, end to end: a module displays product features. Purpose hypothesis: "support the main message with additional bits of easily scannable information" — bits may be key features, short advice, or quick steps. Build the pattern for that shape, then test real content. If content consistently doesn't fit, diagnose one of three causes:
1. The purpose was defined wrong → go back to the behaviors it serves.
2. The design doesn't achieve the purpose → redesign the pattern.
3. The content is being forced into the wrong pattern → revise the content or pick another pattern.

## Key Takeaways
1. Derive each module from a behavior; the behavior outlives every redesign.
2. Name patterns after actions, and record the purpose alongside the name — it's the team's common point of reference and design intent.
3. Sketch content structure (elements, hierarchy, grouping) with design + engineering + content together before visual design.
4. Run interface inventories on a regular cadence, not once; new patterns emerge even with a pattern library in place.
5. Use scales (loudness/intensity) to place new patterns relative to existing ones — if the slot is filled, reuse instead of recreate.

## Connects To
- **Ch 1**: behaviors defined in the ten-minute recipe site example become these modules.
- **Ch 4**: perceptual patterns — the styles that describe what kind of objects functional patterns are.
- **Ch 8**: the full process of systemizing functional patterns (when to unify, split, or make variants).
- **External**: Brad Frost's interface inventory / Atomic Design; jobs-to-be-done for identifying underlying behaviors.
