---
name: atomic-design
description: "Knowledge base from \"Atomic Design\" by Brad Frost. Use when applying Frost's frameworks for component hierarchies (atoms/molecules/organisms/templates/pages), pattern libraries, style guides, interface inventories, or atomic workflow; studying the book; or referencing its concepts. Not for interaction usability or design-system ROI/business case."
---

<!-- argument-hint: [topic, framework name, or chapter number] -->

# Atomic Design
**Author**: Brad Frost | **Pages**: ~189 | **Chapters**: 5 | **Generated**: 2026-08-02

## How to Use This Skill

- **Without arguments** — load core frameworks for reference
- **With a topic** — ask about `organisms`, `interface inventory`, `governance`, or another indexed topic; I find and read the relevant chapter
- **With chapter** — ask for `ch03`; I load that specific chapter
- **Browse** — ask "what chapters do you have?" to see the full index

When you ask about a topic not covered in Core Frameworks below, I will read the relevant chapter file before answering.

---

## Core Frameworks & Mental Models

### The five stages of atomic design (Ch 2)
- **Atoms** — UI elements that can't be broken down further without ceasing to function: labels, inputs, buttons. Foundational, but only come to life in application.
- **Molecules** — relatively simple groups of atoms functioning as a unit (label + input + button = search form). Keep them single-responsibility: easier testing, more reuse, more consistency.
- **Organisms** — relatively complex components forming *distinct sections* of the interface (header, product grid). May mix dissimilar molecules or repeat one.
- **Templates** — page-level objects placing components in layout, articulating the *underlying content structure* (image sizes, character lengths) — not final content. Drop the chemistry vocabulary here; speak stakeholder.
- **Pages** — templates with real representative content. Where stakeholders sign off and where you test system resilience against variations (empty cart vs 87 items, 40 vs 340-char headline, admin vs user).

Atomic design is **not a linear process** — it's a mental model for seeing the UI as a cohesive whole and a collection of parts simultaneously, traversing abstract↔concrete like a painter stepping to and from the canvas. Rename the stages if your org needs it (GE did); the hierarchy is the point.

### Create design systems, not pages (Ch 1)
Scope by components and content types, never page count. Frameworks like Bootstrap prove the toolkit concept but cost brand identity, bloat, and someone else's naming — build "tiny Bootstraps for every client" (Dave Rupert). The style guide ecosystem: brand identity, design language, voice and tone, writing, code — and the pattern library at the center.

### Pattern library qualities checklist (Ch 3)
Whatever tool you choose (Pattern Lab is the reference), demand: pattern descriptions/annotations · code view · full resolution-spectrum viewing (ish.) · pattern variations (pseudo-patterns) · dynamic real content (JSON data separation) · lineage (what's inside each pattern, where it's used). Nested "Russian doll" includes keep everything DRY — one edit propagates everywhere.

### The atomic workflow (Ch 4)
- **Sell with time & money**: "Do you like saving time and money?" Map every benefit to those two.
- **Interface inventory**: all disciplines screenshot one instance of each unique UI pattern (30–90 min), present, merge into an über-document. Exposes inconsistency (37 button styles), wins buy-in, seeds the system.
- **Ask forgiveness, not permission**: design systems are craft best practice like accessibility — if stakeholders refuse, build it anyway and reveal after launch.
- **Death to waterfall**: disciplines work concurrently; front-end developers are **prep chefs** coding from day one. Development is design.
- **Lo-fi → hi-fi direction pipeline**: sketches + pattern spreadsheet → 20-second gut test → style tiles → element collages → full comp only once direction is validated → then *decide in the browser* and stay there.

### Maintaining design systems (Ch 5)
"A style guide is an artifact… a design system is a living, funded product with a roadmap & backlog" (Nathan Curtis). **Design system first**: problems noticed at the application level get fixed at the system level. Adoption ladder: *Make a thing → Show it's useful → Make it official.* Establish **makers** (govern, birds-eye) and **users** (apply, ground-level) with tight feedback. Ten imperatives: make it official, adaptable, maintainable, cross-disciplinary, approachable, visible, bigger, context-agnostic ("card," not "product card"), contextual (lineage, usage docs), and last. Chase the **holy grail** — pattern library and production in sync — via versioned CSS/JS CDNs and a shared templating language. "The biggest existential threat to any system is neglect" (Alex Schleifer).

---

## Chapter Index

| # | Title | Key Frameworks |
|---|-------|----------------|
| [ch01](chapters/ch01-designing-systems.md) | Designing Systems | page metaphor critique, style guide ecosystem, tiny Bootstraps, style guide benefits & challenges |
| [ch02](chapters/ch02-atomic-design-methodology.md) | Atomic Design Methodology | five stages, part-whole traversal, structure vs content, taxonomy flexibility |
| [ch03](chapters/ch03-tools-of-the-trade.md) | Tools of the Trade | Pattern Lab, nesting-doll includes, dynamic data, pseudo-patterns, lineage, effective-library checklist |
| [ch04](chapters/ch04-the-atomic-workflow.md) | The Atomic Workflow | time & money pitch, interface inventory, ask forgiveness, prep chef, gut test, deciding in the browser |
| [ch05](chapters/ch05-maintaining-design-systems.md) | Maintaining Design Systems | artifact vs product, makers/users, ten imperatives, governance, holy grail, context-agnostic naming |

## Topic Index

- **Agile (capital-A vs lowercase-a)** → ch01
- **Atoms / molecules / organisms / templates / pages** → ch02
- **Bootstrap & UI framework trade-offs** → ch01
- **Comps (role of, post-PSD)** → ch04
- **Container queries** → ch03
- **Content structure vs content** → ch02, ch03
- **Context-agnostic naming** → ch05
- **Deciding in the browser** → ch04
- **Deprecating patterns** → ch05
- **Design atmosphere / style tiles / element collages** → ch01, ch04
- **Dynamic data / JSON / pseudo-patterns** → ch03
- **Evangelism, training & support** → ch05
- **Front-end prep chef** → ch04
- **Governance** → ch05
- **Gut test (20-second)** → ch04
- **Holy grail (library↔production sync)** → ch05
- **Interface inventory** → ch04
- **Lineage** → ch03, ch05
- **Makers and users** → ch05
- **Mustache / templating languages** → ch03, ch05
- **Pattern Lab** → ch03
- **Pattern library benefits** → ch01, ch03
- **Pitching / selling design systems** → ch04
- **Public style guides** → ch05
- **Style guide flavors (brand, voice, writing, code)** → ch01
- **Template variations / worst-case design** → ch02, ch03
- **Waterfall vs collaborative process** → ch04

## Supporting Files

- [glossary.md](glossary.md) — all key terms with definitions
- [patterns.md](patterns.md) — all techniques and design patterns
- [cheatsheet.md](cheatsheet.md) — quick reference tables and decision guides

---

## Scope & Limits

This skill covers the book content only (2016; e.g. container queries have since shipped in browsers). For hands-on implementation in your codebase, combine with project-specific tools. For topics beyond this book, check related skills or ask the agent directly.
