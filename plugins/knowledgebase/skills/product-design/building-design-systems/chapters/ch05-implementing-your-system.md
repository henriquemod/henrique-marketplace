# Chapter 5: Implementing Your System

## Core Idea
Implementation starts with assessment (organization, buy-in, product state via interface inventory), builds a predictable architecture around the six areas, and makes the design system the single, self-documenting source of truth consumed by both system docs and product code.

## Frameworks Introduced
- **Organization assessment triad**: type (product shop vs. agency), stakeholder buy-in, team size — each changes the implementation approach.
  - Product shop: define layout and styles first as the foundation for all components.
  - Agency: identify critical cross-product components; drive layout from a central set of variables; add **theming** (flexible styles atop base components) per brand. Design tokens (named entities storing UI attributes in JSON/YAML, shareable to Sass/JS/Sketch) are the noted alternative to CSS/Sass variables.
  - No buy-in yet? Start anyway: define elements, document guidelines, track time savings to build the business case over time.
- **Interface inventory method**: screenshot every *unique* element and component (not every instance) page by page; group duplicates; surface inconsistencies. Skip only for brand-new products. It becomes the road map for the component library.
- **Card sort for system architecture** (when unsure where content lives): capture parts as 30–50 cards, recruit 7–10 participants, let each sort into self-named categories, analyze which cards/categories co-occur, tweak the information architecture.
- **8px spacing system**: pick a base (8 is standard — scales cleanly across resolutions, gives enough increments without overwhelming choice) and derive padding/margin from a mathematical (or geometric, for fewer options) progression.
- **Baseline grid**: a derivative of the spacing base (e.g. 4px under a base-8 system) that anchors text x-heights horizontally for legibility and defined hierarchy.
- **UI vs. long-form typography**: UI text line-heights strictly align to multiples of the spacing base (e.g. 16px on base-8); long-form text needs looser line-heights for readability — a separate system if your product has descriptive text.
- **Incremental replacement — two methods, usually combined**: replace one element across the whole product (consistent, but cascades on large apps) vs. page by page (manageable, but risks inconsistent UX). E.g. roll out typography page by page while replacing all inputs at once.
- **Component status page**: tag each component upcoming / in progress / stable / new so the team sees system progress at a glance.

## Key Concepts
- **Single source of truth**: the design system is a *dependency* of the product — the same code builds both the system docs and the product, so a change in one place updates both (this is what "self-documenting" means concretely).
- **Ten most-used components**: the starting set for a component library — buttons, inputs, labels, tooltips — the foundation for complex groups later.
- **Tool churn**: chasing the latest design tool/framework/UI environment (Sketch/Figma, Bootstrap/Foundation, Storybook) instead of progressing; evaluate for performance, scalability, reliability — tools help create the system, they aren't the system.
- **Region promotion**: a search bar is a component — until search is core to the product, interaction-rich, and heavily reused; then classify it as a region with guidelines beyond its building blocks (also: permissions, logged-in/out states, global vs. contextual navigation).
- **Statement of compliance**: a published commitment to accessibility naming the WCAG level you target; the ITI Council's VPAT template assesses where your product stands.
- **Color priorities**: numbered hierarchy values for colors (like font weights) that reduce decision-making in an expansive palette.

## Mental Models
- **Colors are the easy first win** for technical implementation: they don't affect layout or functionality, so the palette can be iterated freely.
- **Don't document what you're about to replace**: spend energy on rules for the new components; the system documents what the product *should* use, even before it does.
- **Design and implementation in parallel**: working with front-end engineers simultaneously surfaces issues early; the live-code system eventually replaces the design-tool library as the primary reference.

## Anti-patterns
- **Jumping into new components without assessing the current interface**: you'll redesign the same components forever.
- **Static images in documentation**: they go stale; live code examples tie usage to technical rules and never drift.
- **Tool churn**: constant change slows progress; niche tools may vanish in months.
- **Documenting legacy components slated for replacement**: wasted energy.

## Worked Example
The chapter closes with three case studies; the most broadly useful is **"A single product with a large team"**: a fast-shipping org, ~6 designers and ~30 front-end engineers, designers hired after implementation began, years of accumulated inconsistencies, executives indifferent. Where to begin: *document what you already know intuitively* (typography exists but was never defined), use that written foundation plus an interface inventory to surface inconsistencies, then integrate fixes component by component. The other two: an **agency (3 designers/10 engineers)** with a decaying team library → inventory the last three projects, build base components + theming; a **startup (1 designer/4 engineers)** with a design-to-code translation gap → sit with engineers, list the top-ten components, apply defined styles, and build the shared language.

## Key Takeaways
1. Assess organization type, buy-in, and team size before choosing an implementation path; buy-in is helpful but not required to start.
2. Interface inventory first — unique screenshots, categorized — or you'll rebuild the same components repeatedly.
3. Layout math: pick a spacing base (8px), derive everything (baseline grid, UI type line-heights) from it.
4. Make the system a code dependency of the product: one component, consumed twice, is the only documentation that stays current.
5. Combine whole-product and page-by-page replacement strategies based on component blast radius.
6. Accessibility (WCAG contrast, screen readers, touch targets, statement of compliance) and i18n (RTL, line-height/letter-spacing shifts, cultural tailoring) belong in the system, not as afterthoughts.

## Connects To
- **Ch 2**: the six areas become the system's information architecture; the interface inventory introduced there is executed here.
- **Ch 4**: components built here follow the lexicon/grammar and guideline types.
- **Ch 6**: the component status page and measurement feed maintenance.
- **Atomic Design (Frost)**: interface inventory technique and build-up methodology; Frost is the "other methodology" nod.
