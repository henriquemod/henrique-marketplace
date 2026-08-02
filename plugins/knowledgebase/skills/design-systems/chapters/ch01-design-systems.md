# Chapter 1: Design Systems

## Core Idea
A design system is a set of interconnected patterns and shared practices, coherently organized to achieve the purpose of a digital product — the patterns alone are not the system, and a pattern library is only a tool that supports it.

## Frameworks Introduced
- **Design System = Patterns + Practices**: Patterns are the repeating elements combined to create an interface (flows, buttons, icons, colors, typography, microcopy); practices are how a team creates, captures, shares and uses those patterns.
  - When to use: any time someone conflates "design system" with "component library" — the practices half is what makes it a system.
- **Functional vs Perceptual Patterns**: the book's two core pattern types.
  - *Functional patterns* — concrete interface modules (button, header, form, menu). Linguistically like nouns/verbs; technically rooted in HTML. Shaped by the product's domain and behaviors.
  - *Perceptual patterns* — descriptive styles expressing the product's personality (color, typography, iconography, shapes, animation, tone of voice). Like adjectives; typically CSS properties. Shaped by the product's ethos/brand.
- **Design Language Articulation**: a design language emerges whether or not you articulate it; articulating it makes it actionable and reproducible. Instead of tweaking one item's prominence, define a suite (e.g. Tom Osborne's *visual loudness guide* — buttons/links presented as a volume scale of intended prominence).
  - How: name the pattern, state its purpose, define its variants as a deliberate range, apply improvements system-wide rather than per-instance.

## Key Concepts
- **Pattern**: a recurring, reusable solution to a common design problem (from Christopher Alexander's *A Pattern Language*).
- **Design language**: the set of interconnected patterns of a product's interface.
- **Shared language**: common naming *and* common use — knowing what "Sequence" is, why it exists, and when to use it (Abby Covert: establish language before interfaces).
- **System image vs user model**: (Don Norman) an effective design language bridges the gap between the interface presented and the user's mental model of it.
- **Pattern library**: a tool to collect, store and share patterns with usage guidelines. Lineage: Palladio (1570) → NASA Graphics Standards Manual (1975) → Yahoo → MailChimp's living pattern library.
- **Living pattern library**: contains the actual working code used to build the product, not static documentation.

## Mental Models
- Purpose shapes patterns: a trading terminal (dense, panel-based, multitasking) and a learning platform (spacious, single-column, contemplative) differ because their purposes differ — not because one is "better designed."
- Think of the design system as nested systems (Donella Meadows): it contains subsystems (editorial layout rules) and lives inside larger ones (product, team, culture). Effectiveness = subsystems aligned toward a shared purpose.
- Distinctiveness comes from *how* familiar patterns are executed and interconnected, not from inventing novel patterns — new patterns must be learned and are rare.

## Anti-patterns
- **Pattern library ≡ design system**: even a comprehensive living library is a tool, not the system. "No pattern library will fix bad design."
- **Vocabulary without shared use**: a team can share terms ("Scenario") for a year while holding different interpretations. Shared language requires shared *use* of language.
- **Fragmented system tells**: conflicting calls to action, the same module reinterpreted per page, multiple shades of one color, several versions of one button, tiny changes taking hours — signs the language isn't shared.
- **Blaming the library for stifled creativity**: the library only reveals the system behind it; a rigid system produces rigid output with or without a library.

## Worked Example
The ten-minute recipe site — establishing system thinking on a new product, in order:
1. **Purpose** (one sentence): "Motivate and empower people to cook delicious healthy meals in no more than ten minutes."
2. **Ethos**: simple healthy food; experimentation with common ingredients.
3. **Design principles**: the team internalizes the value of *time* — interactions must be short, simple, fast, smooth; this reaches performance, tone of voice, even team habits.
4. **Key behaviors → functional patterns**: entice over fast food (irresistible imagery); results in under ten minutes (short focused steps + per-step timer); spontaneity (selectable ingredient thumbnails); creativity (optional/replaceable ingredients). Behaviors are stable; details change. Resulting modules: ingredient thumbnails, recipe cards, step sequence, timer.
5. **Aesthetics → perceptual patterns**: organic, warm, wholesome — earthy palette, hand-drawn icons, readable typography, quality food photography.
6. **Shared language**: define "recipe," "step," "delightfully simple" — word choices shape how the team thinks, and indirectly the design.

## Key Takeaways
1. Define the system as patterns *plus* practices; auditing only components misses half the system.
2. Derive functional patterns from user behaviors and domain; derive perceptual patterns from ethos — don't start from the UI kit.
3. Articulate the design language (names, purposes, suites of variants) so improvements propagate system-wide instead of per-screen.
4. Test shared language by checking use, not vocabulary: do design files, code and conversation use the same name for the same purpose?
5. An effective system combines cost-effective process with efficient, satisfying UX in service of the product's purpose — measure it against the purpose, not against completeness.

## Connects To
- **Ch 2**: design principles as the grounding layer that keeps patterns purposeful.
- **Ch 3 / Ch 4**: functional and perceptual patterns each get a full chapter.
- **Ch 5**: shared language and collaborative naming in depth.
- **Ch 10**: pattern libraries as the vocabulary-capturing tool.
- **External**: Christopher Alexander's *A Pattern Language*; Don Norman's *The Design of Everyday Things*; Donella Meadows' *Thinking in Systems* (also in this knowledgebase).
