# Patterns & Techniques — Building Design Systems

## Interface Inventory
**When to use**: before building anything on an existing product; skip only for brand-new products.
**How**: screenshot every *unique* element and component (not every instance), page by page; group duplicates; look for inconsistencies; use as the road map for the component library.
**Trade-offs**: meticulous and slow, but skipping it means endlessly redesigning the same components.

## ROI Estimation (selling to executives)
**When to use**: pitching the system to leadership that measures uptime, not UX.
**How**: estimate hours to build one road-map feature from scratch → re-estimate with ready components + guidelines → difference × number of features × average designer hourly rate.
**Trade-offs**: rough by design; pair with baseline measurements (SUS, surveys) to defend later.

## Persona-Based Pitching
**When to use**: gaining buy-in across roles.
**How**: map each role's frustrations to a system benefit — designers (time for research), engineers (specs + copy-paste code), PMs (self-serve patterns, no UX blocker), sales (product-direction answers), marketing (brand-product alignment, onboarding).
**Trade-offs**: requires understanding each role's incentives first; generic value statements convert no one.

## Design-Principles Workshop
**When to use**: creating or refreshing 3–5 organizational design principles.
**How**: whole team (incl. engineers/PMs) → clear purpose with org goals/user needs listed beforehand → each member pre-brainstorms 5–10 ideas → sticky-note grouping → iterate as goals shift. Prefer descriptive phrases over single words; rank in a value hierarchy if some outweigh others.
**Trade-offs**: too many principles are unfollowable, too few give no guidance; frequent conflicts mean a principle is wrong.

## Card Sort for System Architecture
**When to use**: unsure where content lives as the system grows.
**How**: 30–50 cards of system parts; 7–10 participants sort into self-named categories; analyze co-occurrence; adjust the information architecture.
**Trade-offs**: fewer cards → no parallels; more → fatigue.

## Base-8 Spacing + Baseline Grid
**When to use**: defining layout foundations.
**How**: base of 8 for padding/margin increments (mathematical progression; geometric to limit options further); baseline grid as a derivative (e.g. 4px); UI typography line-heights strictly multiples of the base; separate long-form typography with looser line-heights.
**Trade-offs**: aligning type to the grid takes trial and error, but makes all later visual decisions easy.

## Theming with Central Variables / Design Tokens
**When to use**: agencies or multi-product organizations.
**How**: base components with default styles; spacing/color/type driven by central variables (CSS/Sass) or design tokens (JSON/YAML shared to any format); apply per-brand themes on top.
**Trade-offs**: more upfront structure; pays off at the second brand.

## Four-Part Component Documentation
**When to use**: documenting every component and component group.
**How**: formal definition + usage guidelines (behavioral rules) + technical guidelines (class names, attributes, JS options) + related-component links. Document component groups separately — group rules don't exist at part level.
**Trade-offs**: feels redundant for "obvious" components; skipping it is how inconsistency starts.

## Incremental Replacement (combined strategy)
**When to use**: introducing system components into an existing product.
**How**: whole-product replacement for small, contained components (e.g. inputs); page-by-page for cascading changes (e.g. typography); communicate the road map.
**Trade-offs**: whole-product cascades on large apps; page-by-page risks mixed UX for the same component.

## Self-Documenting Single Source of Truth
**When to use**: technical implementation of the system.
**How**: system as a code dependency of the product — the same HTML/CSS/JS assets consumed by both docs and product; live code examples, never static images; version control for component history; add search.
**Trade-offs**: needs front-end investment; the only documentation that never drifts.

## Two-Survey Effectiveness Measurement
**When to use**: proving the system works without analytics.
**How**: team survey (frequency of styling/usage help requests, wait times, self-serve ability, reasons for non-use) + UX survey (% time on answering questions vs. brainstorming vs. documentation); send at start, repeat at intervals, report the delta framed per audience (managers → team function; executives → time/money).
**Trade-offs**: self-reported; the interval comparison is what makes it credible.

## Design-System OKRs
**When to use**: securing dedicated time and tracking results.
**How**: e.g. "Reduce UX cycle time" → publish 8 guidelines/month, cut UX review time 50%; "Accessibility built-in" → 100% new components pass checklist; "Org-wide resource" → +10 chat members, +5 non-design contributions/month.
**Trade-offs**: may face "OKRs are for beyond-role initiatives" resistance; argue the system transcends individual roles.

## UX Debt Paydown
**When to use**: documented standards diverge from the shipped product.
**How**: incremental implementation (one feature at a time, communicated road map) + consistency (designers own the system; N improvements per sprint) + collaboration (prioritize with PM; ask engineers which fixes are hard).
**Trade-offs**: fixing everything at once causes debates and zero progress.

## Reviewers + Maintainers
**When to use**: quality-gating contributions as the system scales.
**How**: everyone reviews; only maintainers (subject-matter experts) accept changes; documented steps for adding and reviewing.
**Trade-offs**: adds latency; prevents inconsistencies and spreads knowledge.

## Blank-Canvas Launch
**When to use**: starting with no dedicated team.
**How**: ship the system's structure with placeholder to-dos and a component status page; schedule work at three levels (usage guidelines / wrapping + styles / new components) so design and engineering progress in tandem; the whole department fills in monthly.
**Trade-offs**: looks unfinished — that's the point; it recruits contributors.

## Organization-Wide Adoption Campaign
**When to use**: the system is used by design but invisible to everyone else ("nobody uses it").
**How**: announcements in company calls/newsletters/PM meetings; add to onboarding for engineers and PMs; dedicated chat channel; brand the system with its own name and styling; highlight additions in kickoff calls.
**Trade-offs**: continuous effort — evangelism never ends.

## Component Iteration Research
**When to use**: revising components/guidelines as needs shift.
**How**: A/B tests (two variants, even simple one-on-one prototypes), usability tests (hypothesis + assumptions + script), beta groups for new flows. Announce every guideline change; file tracker issues when engineering lacks capacity.
**Trade-offs**: silent changes breed inconsistency; research takes time but prevents guideline rot.
