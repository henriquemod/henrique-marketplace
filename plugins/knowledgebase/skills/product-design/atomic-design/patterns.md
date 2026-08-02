# Patterns & Techniques — Atomic Design

## The Five-Stage Decomposition
**When to use**: Structuring any UI design system, web or native.
**How**: Classify every pattern as atom (irreducible element), molecule (simple functional group), organism (distinct section), template (layout + content structure), or page (real content instance). Build concurrently, not sequentially.
**Trade-offs**: Chemistry vocabulary may confuse stakeholders — rename stages freely (GE: Basics/Components/Features); keep the hierarchy.

## Interface Inventory
**When to use**: Selling a design system; scoping a redesign; seeding a pattern library.
**How**: All disciplines screenshot one instance of each unique pattern (30–90 min, categories assigned: buttons, forms, navigation, icons, messaging, colors, animation…); present per category; merge into one über-document; decide stay/go/merge and names.
**Trade-offs**: Tedious; first pass misses patterns — plan a follow-up audit by a smaller working group.

## Russian Nesting Doll Includes
**When to use**: Any pattern library implementation.
**How**: `{{> atoms-logo }}` inside molecules, molecules inside organisms, organisms inside templates. One edit propagates everywhere.
**Trade-offs**: Requires a templating language; deep nesting needs lineage tooling to stay navigable.

## Dynamic Data Separation (data.json + page overrides)
**When to use**: Demonstrating real content and UI states in the pattern library.
**How**: Defaults in `data.json`; per-page JSON overrides; arrays for lists; booleans to toggle UI.
**Trade-offs**: An ad hoc CMS, not a real one — content workflows stay manual.

## Pseudo-patterns for UI Variations
**When to use**: Designing worst cases and states: admin vs user, empty vs 87-item cart, 40 vs 340-char headline.
**How**: `pattern~variant.json` inherits base data, overrides or appends (`"isAdmin": true`); conditional includes render the difference.
**Trade-offs**: Each variant is another artifact to maintain — cover meaningful states, not every permutation.

## Pitching via Time & Money
**When to use**: Getting stakeholder commitment.
**How**: "Do you like saving time and money?" Then map: consistency→conversions, reuse→speed, vocabulary→fewer meetings, testing→quality, living system→compounding returns.
**Trade-offs**: If talk fails, escalate to the interface inventory (show, don't tell) or build it anyway (ask forgiveness).

## Lo-fi Direction Pipeline
**When to use**: Start of any project, before high-fidelity work.
**How**: Mobile-first grayscale sketches + content/display-pattern spreadsheet → 20-second gut test → style tiles → element collages → full comp only once direction is validated → iterate in browser.
**Trade-offs**: Stakeholders may crave "the full face, not the nose" — that appetite is the signal to produce the contextual comp.

## Front-end Prep Chef
**When to use**: Day one of every project.
**How**: Set up repos/dev servers/CMS; stub shell templates; write crude markup for predictable patterns (header, footer, forms, cart).
**Trade-offs**: Initial markup is throwaway-crude by design; its value is enabling collaboration, not polish.

## Holy Grail Sync
**When to use**: Keeping pattern library and production in lockstep.
**How**: Share compiled CSS/JS via versioned CDN URLs; bridge markup with a templating language both sides speak (Twig: Pattern Lab ↔ Drupal); ultimate form: UI-pattern API consumed by both (Rizzo).
**Trade-offs**: Needs sophisticated architecture and centralized culture; decentralized orgs should ship a partial system rather than nothing.

## Pattern Change Management (Modify / Add / Remove)
**When to use**: Governing a live design system.
**How**: Map a decision tree (Canonical Vanilla). Modify to keep patterns fresh. Add only when a second team wants the one-off ("I want that!" rule). Remove via deprecation flags recommending alternatives (Sass Deprecate).
**Trade-offs**: Too strict → users route around the system; too loose → Wild West bloat.

## Context-Agnostic Naming
**When to use**: Naming any pattern.
**How**: Name by structure, not location or content: "card" not "product card," "carousel" not "homepage carousel." Blur content in screenshots during naming exercises.
**Trade-offs**: Abstract names need contextual documentation (lineage, usage examples) to stay learnable.

## Design System Evangelism Kit
**When to use**: Post-launch, continuously.
**How**: Changelogs, roadmap, success stories, tips; automated Slack notifications on pattern PRs; training (pairing, workshops, webinars, tutorials, onboarding); support (issue tracker, office hours, chat, forums, outreach); contribution channels (PRs, interviews, feedback requests, surveys, state-of-the-union meetings); publish the style guide publicly.
**Trade-offs**: Ongoing cost — but "the biggest existential threat to any system is neglect."
