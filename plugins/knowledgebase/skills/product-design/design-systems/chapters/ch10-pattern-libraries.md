# Chapter 10: Pattern Libraries

## Core Idea
A pattern library is a tool for documenting and sharing patterns — resilient only when multidisciplinary, organized the way its users think, documented purpose-first, and backed by an explicit workflow for adding, reviewing and curating patterns.

## Frameworks Introduced
- **Content before tooling**: FutureLearn wasted time researching tools and debating design; progress and morale improved when they switched to *content* first. A Google Docs folder is an MVP pattern library — accessible to everyone for review/edits, usable as reference immediately (WeWork's Plasma documented core patterns this way before any build).
- **Organization schemes for functional patterns** (findability is the #1 adoption barrier — if people can't find a pattern, they create a new one):
  - *Alphabetical* (IBM Carbon, Sky, Lonely Planet Rizzo) — avoids categorization debates; fine until the list grows unmanageable.
  - *Hierarchical* (atomic design: atoms → molecules → organisms → templates → pages) — helps reuse via nesting awareness, but adapt it: FutureLearn found no use for templates/pages, endlessly debated molecule-vs-organism, and collapsed to two levels (atoms + molecules). Many teams rename tiers (GE Predix: Basics/Components/Templates/Features; Plasma: Components/Patterns).
  - *By purpose* (FutureLearn after two years of trial: promotional, learner-progress, communication, social modules) — the name of the group guides usage; fits purpose-directed pattern definition.
  - *By users' mental models* (Shopify Polaris) — initial grouping from an open card sort plus usability testing, continuously reshaped by internal research.
  - Rule of thumb: granularity mirrors strictness — strict systems (Airbnb, GE Predix) document large patterns (flows, templates, pages); loose systems (TED, FutureLearn) document small parts and let designers combine them.
- **Functional pattern documentation basics**: name (prominent, purpose gleanable without the description), purpose (1–2 sentences; Sipgate's evolution from "Use Showcase to present multiple types of information with a media file" to "Fact Grid is a shortlist of facts… use to give the reader an immediate impression about the upcoming content" + content rules like "max 3 lines per fact, max 12 facts"), example (living code preferred; static/GIF for hard-to-recreate states; make default demo copy express the purpose), variants (as a suite, *with the differences explained* — Carbon states each date-picker variant's purpose; Office Fabric shows variants but not when to use which). Optional: versioning/obsolete elements, listed authors (ownership), related patterns (Polaris suggests alternatives to prevent duplicates).
- **Perceptual pattern documentation**: specify usage, not just building blocks (GOV.UK color roles; dos-and-don'ts where misuse is likely — Polaris explicitly bans blue for buttons since indigo is the button color); cross-reference styles at module level *and* globally (Carbon shows a module's colors on a tab plus a global color page; FutureLearn's all-states-in-one-grid revealed the overarching interactive-state rules); show relationships (color proportions à la OpenTable; FutureLearn's spacious/regular/compact section types tie typographic contrast to spacing to module purpose).
- **New-pattern workflow**: agree how patterns enter the system. Nordnet: submit to a shared UI-kit folder → fortnightly team discussion of a Trello backlog → document and auto-roll-out via Craft. Submission template: name, description, author, date; FutureLearn's description guide: *What is it? What is it for? How does it achieve its purpose?*
- **Admission criteria** (pick one and manage its downside):
  1. Every new element enters the library — needs strict duplicate-checking review.
  2. Add only on second/third use ("prove itself") — keeps the library lean but requires a log of undocumented patterns for visibility.
  3. FutureLearn's potential-reuse rule: generic purpose → library; specific purpose (seasonal promo) → one-off, shared with an explanation; redefined as generic if someone else needs it.
- **Curator vs Producer systems team**: *Curator* — contributions come from everywhere; the team sets requirements and review process, coaching submitters to fix their own patterns (Atlassian; suits distributed/loose). *Producer* — the systems team creates most patterns, holds open meetings, has final say (Airbnb; suits strict/centralized). Either way: "a partnership, rather than… we either approve or veto it" (Amy Thibodeau, Shopify) — partners, not police.

## Key Concepts
- **Naming the halves**: near-consensus on "components" for functional patterns; perceptual patterns go by Foundation(s) (Airbnb, Atlassian, BBC), Style(s) (Carbon, Office Fabric), Design tokens (Salesforce Lightning), Visuals (Polaris).
- **Facets of the system**: code, design files and the pattern library are facets of one system; they need a shared *approach* (naming, structure, purpose) more than perfect sync — Carbon keeps names and folder structure consistent across Sketch kit, component library and code; Nordnet applies BEM naming inside Sketch.
- **Tooling tiers**: CSS-comment parsers (KSS) — simple, limited, duplicate-markup risk; style-guide generators (Pattern Lab) — responsive previews, suits atomic-design shops; Fractal — lightweight, unopinionated, any templating language. Design-file side: Abstract (version control for Sketch), Craft (synced libraries), no-code managers (UXPin, Brand.ai, Lingo) with Slack pings on updates.
- **Pattern library as source of truth**: FutureLearn's master Sketch file holds only stable granular elements; the library is the up-to-date reference, design tools are for exploration — often paper sketches suffice, no detailed specs.

## Mental Models
- "It's always slightly off-sync. If it's too perfect, it's not going to work… We embrace this fact and design a system which can deal with these imperfections" (Jürgen Spangl, Atlassian) — sync tolerance scales with looseness; perfect sync matters most in strict/centralized systems.
- A single-discipline library is fragile: Sipgate's technically complex first library excluded designers, who then designed from scratch in Photoshop; developers bent existing patterns to fit — "numerous if-statements, exceptions and duplicate patterns" (Mathias Wegener). Patterns without content perspective break in everyday use.
- Tools should accommodate the whole team's natural workflow; FutureLearn's library not letting designers edit descriptions pushed documentation burden onto front-end developers.
- Systems as liberation, not threat: automation of specs and rebuilt patterns frees time for bigger problems — understanding users, making design languages inclusive.

## Anti-patterns
- **Tool-first library building**: debating the build while the content sits undocumented.
- **Factually-correct-but-useless descriptions**: they invite misuse and duplication.
- **Variants without differences explained**: a suite you can't choose from.
- **No admission process**: whichever criteria you pick, skipping the regular review is what produces duplicate patterns.
- **Systems team as police**: approve/veto after the fact means the partnership already failed.

## Key Takeaways
1. Start the library as a shared doc of pattern content today; build the website after the content proves itself.
2. Organize by how your users think (purpose or mental models usually beats taxonomy purity); keep experimenting — "the work is never done."
3. Document name + purpose + self-explanatory example + differentiated variants; add versioning/authors/related patterns as needs emerge.
4. Institute a submission-review-inclusion loop with explicit admission criteria and a named curation model (curator or producer).
5. Align naming and structure across code, design files and library; tolerate imperfect sync in proportion to your system's looseness.

## Connects To
- **Ch 1**: pattern libraries' limits — the tool is not the system.
- **Ch 5**: the library as living glossary; names as the API.
- **Ch 6**: strictness/centralization parameters determine library granularity, sync priority and curation model.
- **Ch 8 / Ch 9**: the inventories that generate the library's content.
- **External**: atomic design (Brad Frost); Pattern Lab, Fractal, KSS; Abstract, Craft, UXPin, Brand.ai, Lingo; GOV.UK, Carbon, Polaris, Sipgate's public libraries.
