# Cheatsheet — Building Design Systems

## Is it time to build a system?
| Signal | Decision |
|---|---|
| Startup, product still pivoting | No — keep a loose single source of truth (type, color, spacing); avoid process |
| Team < 5 designers+engineers | Not yet — organize, prepare essential docs only |
| Team ≥ 5, or growth anticipated | Yes — start now, ahead of the growth |
| Would it improve collaboration with product/eng/marketing? | If yes → "then it is time!" |
| Agency with varied clients | Yes, as base components + theming via central variables/tokens |

## What am I building?
- Static brand/style docs only → **style guide** (an asset, not the system).
- Shared, syncable components, maybe no code → **component library** (still an asset).
- Docs + live code + principles, tied to the codebase → **design system**.
- If a component is core, interaction-rich, and heavily reused (e.g. search) → promote it to a **region** with its own guidelines.

## Where to start (decision path)
1. Existing product → interface inventory (unique screenshots, categorized). New product → skip inventory, build up from elements.
2. Product shop → define layout + styles first. Agency → identify cross-product components, variable-driven layout, theming.
3. Pick the 10 most-used components (buttons, inputs, labels, tooltips) for the first library.
4. No stakeholder buy-in? Start anyway; track time saved to build the case.
5. Don't document components you're about to replace — document what the product *should* use.

## Numbers the authors commit to
| Thing | Default |
|---|---|
| Spacing base | 8px (mathematical progression; geometric to restrict choices) |
| Baseline grid | derivative of base (4px under base-8) |
| UI type line-height | strict multiple of the base (e.g. 16px) |
| Long-form type | separate, looser line-heights |
| Design principles | 3–5, descriptive phrases, optionally ranked |
| Card sort | 30–50 cards, 7–10 participants |
| First components | top 10 most used |
| Guideline cadence (OKR example) | 8 finalized guidelines/month |

## Decision rules
- **When executives are unmoved by "consistency"** → convert to ROI: (hours saved per feature) × features × hourly rate; gather SUS/survey baselines *before* starting.
- **When a guideline "feels obvious"** → document it anyway; organic understanding is where inconsistency starts.
- **When you need an exception** → ask first if it signals a consistency issue; if truly needed, document change + reason.
- **When principles keep conflicting** → one of them doesn't match your goals; rewrite it.
- **When replacing old components** → small contained component: replace everywhere at once; cascading change (typography/spacing): page by page with a communicated road map.
- **When UX debt piles up** → never fix all at once; N improvements per sprint, prioritized with PM and engineering.
- **When choosing tools** → evaluate for performance/scalability/reliability, decide, and stop; switch only when it clearly improves workflow.
- **When someone says "no resources"** → survey time wasted on UI bugs and basic UX reviews; show the waste.
- **When someone says "it'll never be finished"** → agree, and document only the areas being worked on now.
- **When contributions scale** → reviewers propose, maintainers (SMEs) accept.
- **When only your team uses the system** → that reads as failure to executives: onboarding, announcements, chat channel, own brand name.
- **Atomic vs. ecosystem** → need every piece defined and composable: atomic; fear permutation explosion / need brand consistency across cultures/platforms: ecosystem components.

## Tells & smells
- Static images or repeated text in docs → will rot; use live code.
- Many contextual rules → consistency problem, not flexibility.
- Bursts of system work then silence → stakeholders lose faith; pace it.
- Designers hired after implementation + years of shipping → expect inventory to surface heavy inconsistency (buttons/badges/labels/tags all alike).
- Visually similar components with unclear usage → merge duplicates, differentiate visually, write usage guidelines.
- New hires not taught the system → UX debt incoming; put it in onboarding.

## Failure modes (memorize)
Lack of buy-in · too much too soon · perfectionism · unmaintainable docs · design system envy.
