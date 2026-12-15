---
name: design-systems
description: "Knowledge base from \"Design Systems: A practical guide to creating design languages for digital products\" by Alla Kholmatova. Use when applying Kholmatova's frameworks for functional and perceptual patterns, design principles, shared vocabulary/naming, component merge-vs-split decisions, or strict/modular/centralized governance trade-offs; studying the book; or referencing its concepts. Not for atoms-to-pages taxonomy or interaction usability."
---

<!-- argument-hint: [topic, framework name, or chapter number] -->

# Design Systems — A Practical Guide to Creating Design Languages for Digital Products
**Author**: Alla Kholmatova | **Pages**: ~289 | **Chapters**: 10 (Part I: Foundations, Part II: Process) | **Generated**: 2026-08-02

## How to Use This Skill

- **Without arguments** — load core frameworks for reference
- **With a topic** — ask about `naming`, `pattern libraries`, `design principles`, or another indexed topic; I find and read the relevant chapter
- **With chapter** — ask for `ch05`; I load that specific chapter
- **Browse** — ask "what chapters do you have?" to see the full index

When you ask about a topic not covered in Core Frameworks below, I will read the relevant chapter file before answering.

---

## Core Frameworks & Mental Models

**Design system = patterns + practices.** A set of interconnected patterns and shared practices, coherently organized to achieve the product's purpose. Patterns are the repeating interface elements; practices are how the team creates, captures, shares and uses them. A pattern library is only a tool — "no pattern library will fix bad design," and the Sipgate lesson shows diligent documentation can coexist with rampant duplication when findability and shared use are missing.

**Functional vs perceptual patterns.** Functional patterns are concrete modules (buttons, cards, navigation) — nouns/verbs, rooted in HTML — derived from *user behaviors*. Perceptual patterns are the styles and their combinations (color, typography, tone, animation, proportions) — adjectives, typically CSS — derived from *ethos and personality*. Perception lives in relationships, not tokens: TED with too much red "doesn't feel like TED anymore."

**Patterns evolve, behaviors remain.** Presentation and interactions change constantly; the behaviors a pattern serves stay stable because they stem from how the product works. Define patterns by purpose (describe them with verbs: "Promote a course," not "Image header") so improvements propagate system-wide and duplication is prevented.

**The foundation stack**: Purpose → Principles → Patterns → Shared language. Everything optimizes toward the product's purpose. Principles are agreed criteria for good design *here* — effective ones are authentic (not "Simple. Useful. Enjoyable."), actionable ("No needless parts" beats "Make it simple"), opinionated (ranked: Clarity > Efficiency > Consistency > Beauty), and memorable (3–5, recallable, used in every critique).

**Shared language brings patterns into existence.** An unnamed pattern doesn't exist as an actionable unit; a presentational name ("pink button") limits its future. Effective names are metaphorical ("Brackets"), have personality ("Minion"/"Boss," "Whisperbox"/"Boombox"), or state purpose. Naming is collaborative across disciplines with a final decision owner; inability to name a module is a design smell, not a vocabulary problem. Immerse the team: pattern walls, catch-ups, induction, glossaries, using real names in talk, files and code.

**The three parameters (ch 6 diagnostic).** Every system sits on: rules (strict ↔ loose), parts (modular ↔ integrated), organization (centralized ↔ distributed). Airbnb is strict/modular/centralized; TED loose/distributed; positions are independent of company size and shift over time. Every position trades something — "the right system is the one where you're able to manage the downsides." Conway's law applies: the system mirrors your org.

**Systemizing exercises (ch 8–9).** Functional: purpose-directed inventory — identify behaviors, group elements by purpose (not appearance), then merge/split/variant using the *specificity scale* (specific = distinct but unreusable; generic = reusable but bland) and *content structure* (merge only on shared structure; variant for shared structure + different context; test with "if I change this, should that change too?"). Perceptual: per style — define roles, audit instances with feel, define usage patterns before values, reduce building blocks to base + increments, agree principles that explain how. Shared use beats shared values: twenty blues are fine if blue means one thing.

**Pattern library practice (ch 10).** Content before tooling (a Google Doc is an MVP library). Organize by how users think — purpose or mental models; findability failure is why duplicates get built. Document name + 1–2-sentence purpose + self-explanatory example + variants with differences explained. Gate admission (everything-with-review, prove-by-reuse, or generic-goes-in) and pick a curation model: curator (Atlassian, loose/distributed) or producer (Airbnb, strict/centralized) — "partners, rather than police." Tolerate imperfect sync: "if it's too perfect, it's not going to work."

**Selling and sustaining (ch 7).** Win support by quantifying inefficiency: modular build ≈ 2× a one-off but reuse is ~free; library pages ship in days vs weeks; Sipgate builds 10–20× faster with the library. Roll out at 80% quality in spikes, publish screenshots before living code, make progress public, and expect gradual value — it's a long-term investment.

**The moral thread (conclusion).** Alexander's question underneath pattern language: will these patterns make human life better? Guard against dark patterns, bias, and attention-hijacking; test the system's impact, not just its consistency.

---

## Chapter Index

| # | Title | Key Frameworks |
|---|-------|----------------|
| [ch01](chapters/ch01-design-systems.md) | Design Systems | system = patterns + practices, functional vs perceptual, design language articulation, pattern library limits |
| [ch02](chapters/ch02-design-principles.md) | Design Principles | four qualities of effective principles, vague→practical rewrites, principles as grammar |
| [ch03](chapters/ch03-functional-patterns.md) | Functional Patterns | behaviors remain, pattern map, patterns as actions, content structure, content as hypothesis |
| [ch04](chapters/ch04-perceptual-patterns.md) | Perceptual Patterns | design persona, mood boards→style tiles→element collages, signature moments, small-scale experiments |
| [ch05](chapters/ch05-shared-language.md) | Shared Language | naming qualities, collaborative naming, immersion practices, Part I summary |
| [ch06](chapters/ch06-parameters-of-your-system.md) | Parameters Of Your System | three parameters, Airbnb vs TED, modularity fit, curator/bottleneck trade-offs, Conway's law |
| [ch07](chapters/ch07-planning-and-practicalities.md) | Planning And Practicalities | business case, two-goal structure, 80%-then-refine, transparency, morale |
| [ch08](chapters/ch08-systemizing-functional-patterns.md) | Systemizing Functional Patterns | purpose-directed inventory, specificity scale, variants, CTA classification |
| [ch09](chapters/ch09-systemizing-perceptual-patterns.md) | Systemizing Perceptual Patterns | four-step style process, base + increments, color/animation/voice audits |
| [ch10](chapters/ch10-pattern-libraries.md) | Pattern Libraries | content first, organization schemes, documentation basics, admission criteria, curator vs producer |

## Topic Index

- **Accessibility (contrast, screen readers)** → ch08, ch09
- **Airbnb DLS** → ch06, ch10
- **Animation** → ch04, ch09
- **Atomic design** → ch10
- **Behaviors → patterns** → ch03, ch08
- **Business case / stakeholder buy-in** → ch07
- **Buttons and links (CTA classification)** → ch08
- **Color systems** → ch09, ch10
- **Consistency vs coherence / vs brand** → ch04, ch06
- **Content structure** → ch03, ch08
- **Curator vs producer models** → ch10
- **Design language** → ch01, ch05
- **Design principles** → ch02
- **Documentation of patterns** → ch10
- **Functional patterns** → ch01, ch03, ch08
- **Governance / contribution workflow** → ch10
- **Interface inventory** → ch03, ch08, ch09
- **Modularity vs integrated design** → ch06
- **Naming** → ch05, ch08
- **Pattern libraries** → ch01, ch10
- **Pattern map / user journey** → ch03
- **Perceptual patterns** → ch01, ch04, ch09
- **Purpose (product / pattern)** → ch01, ch03, ch08
- **Roadmap and rollout** → ch07
- **Shared language** → ch01, ch05
- **Signature patterns / moments** → ch04, ch09
- **Specificity scale** → ch08
- **Strict vs loose systems** → ch06
- **TED's design system** → ch02, ch06
- **Tools (Pattern Lab, Fractal, Abstract, Craft)** → ch10
- **Typography and spacing** → ch09, ch10
- **Variants** → ch08, ch10
- **Voice and tone** → ch09

## Supporting Files

- [glossary.md](glossary.md) — all key terms with definitions
- [patterns.md](patterns.md) — all techniques and exercises with when/how/trade-offs
- [cheatsheet.md](cheatsheet.md) — decision rules, parameter table, thresholds, smells

---

## Scope & Limits

This skill covers the book content only (2017; tooling references like Sketch/Craft/Abstract reflect that era — the frameworks remain current). For hands-on implementation in your codebase, combine with project-specific tools. For topics outside design-language foundations (delivery metrics, systems dynamics, interaction usability, or atomic component taxonomy), consult dedicated references or ask the agent directly.
