# Chapter 2: Introducing Design Systems

## Core Idea
A design system is made of six interlocking areas — layout, styles, components, regions, content, and usability — and it differs from style guides and component libraries because it houses the processes and philosophies behind design decisions and is tied to the codebase.

## Frameworks Introduced
- **The Six Interlocking Areas** (the book's spine — every later chapter maps to these):
  1. **Layout**: defined measures for spacing and grid
  2. **Styles**: core visual language — color, iconography, typography
  3. **Components**: core interface elements (buttons, form fields)
  4. **Regions**: overarching paradigms (navigation, search)
  5. **Content**: voice and tone, punctuation, product terminology
  6. **Usability**: rules for accessibility and internationalization
  - How they compose: components = layout + styles; regions = multiple components; content informs component copy; usability keeps content accessible.
- **Element → Component → Component group hierarchy**:
  - **Element**: lowest-level object, cannot be broken down further (label, icon)
  - **Component**: one or more elements functioning as a whole (a form)
  - **Component group**: components combined into a larger component (segmented control from buttons; input + button = form)
- **Style guide vs. Component library vs. Design system** (not interchangeable):
  - **Style guide**: *static* documentation of how the brand applies stylistically to interface elements
  - **Component library**: shareable set of styles and components; may sync across design files; may or may not include living code
  - **Design system**: documented elements/components/regions with *both design and front-end guidelines*, live code examples, plus underlying principles and rules. Core distinction: tied to the application codebase, built with front-end engineers.
- **Readiness test — three factors for "is it time?"**:
  1. **Age of organization**: systems typically come *after* the product is built; strict guidelines during startup flux waste time
  2. **Team size**: ~5+ designers/engineers → time for a sophisticated system; also ask whether it would improve collaboration with product, development, marketing — "if yes, it is time"
  3. **Volume and type of work**: even agencies benefit via a generic adaptable base system

## Key Concepts
- **Interface inventory**: assessment of the layout, styles, and components used throughout your product; the universal first step and a road map for scoping the system.
- **Layers of translation**: design systems let teams move faster by reducing translation layers between design and implementation.
- **Self-documentation**: documentation that stays true automatically (live code, not static images/repeated text) — essential for the system to remain relevant.
- **Design system envy**: demotivation from comparing your part-time effort to systems built over years by full-time teams.

## Mental Models
- Use the **six areas as a scoping checklist**: size and scope vary by organization, but all six should be considered.
- Think of style guides and component libraries as **assets on the way to** a design system, not the system itself.
- Treat terminology pragmatically: components vs. patterns naming matters less than **defining terms for your organization and using them consistently**.

## Anti-patterns (why design systems fail)
- **Lack of initial buy-in**: without organization-wide support it becomes a "design-only initiative" and loses resources. Evangelize, then socialize, at every level.
- **Too much, too soon**: bursts of work followed by nothing make stakeholders and the team lose faith.
- **Perfectionism**: it will never be "done" — keep a running improvements list instead of switching gears mid-build.
- **Maintenance traps**: static images and repeated text don't scale; require self-documentation.
- **Design system envy**: comparing to Google/Salesforce-scale systems built by devoted full-time teams.

## Worked Example
The book's composition figures walk one concrete build-up: 8px/16px/32px spacing units (layout) + color + Helvetica Neue (styles) = a **Button** component; three buttons combined = a **segmented control** (component group); links + dropdown + search components arranged together = the **navigation region**. This single chain — tokens to component to group to region — is the model to reuse when explaining the system's layers to stakeholders.

## Key Takeaways
1. A design system = documented approach to systematic design; the code connection is what distinguishes it from static assets.
2. Don't build too early: young orgs should keep a loose single source of truth for typography, color, spacing — flexibility beats process while pivoting.
3. Start with an interface inventory, then ask fundamental questions (most-used components? critical interactions? i18n? tone?) to map goals onto the six areas.
4. Knowing why systems fail (buy-in, pace, perfectionism, maintenance, envy) is as essential as knowing what makes them succeed.

## Connects To
- **Ch 3**: getting buy-in and framing the system.
- **Ch 5**: implementation techniques and iterative rollout.
- **Ch 6**: maintenance strategy.
- **Atomic Design (Frost)**: element/component/component-group parallels atoms/molecules/organisms; the interface inventory is Frost's technique.
