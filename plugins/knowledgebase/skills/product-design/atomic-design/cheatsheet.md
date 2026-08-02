# Cheatsheet — Atomic Design

## Classify a pattern (decision rules)
| If it… | It's a… |
|---|---|
| Can't be broken down without ceasing to function (input, label, button) | Atom |
| Groups a few elements into one simple, single-responsibility unit | Molecule |
| Forms a distinct, standalone section (header, product grid) | Organism |
| Places components in layout and specifies content structure (sizes, char counts) | Template |
| Shows real representative content and state variations | Page |

Tie-breaker: molecule vs organism = "is it a *section* of the interface?" If yes → organism. Complexity alone doesn't promote a molecule.

## Scoping & selling
- Estimate by components and content types, never page count — 30,000 pages may be 3 content types + 2 layouts.
- Pitch = "Do you like saving time and money?" then map every benefit to one of the two.
- Words failing → interface inventory (make them feel the pain; 37 button styles sells itself). Inventory failing → build it anyway; reveal after launch.
- Adoption ladder: Make a thing → Show it's useful → Make it official. Never start by asking for budget.

## Framework or custom system?
| Situation | Choice |
|---|---|
| MVP/prototype, speed > brand | Bootstrap/Foundation |
| Branded product, long-lived | Your own "tiny Bootstrap" |
| Fighting the framework's structure/naming/bloat | Threshold crossed — go custom |

## Workflow sequence (each step earns the next)
1. Mobile-first grayscale sketch + content/display-pattern spreadsheet — "right things, right order?"
2. 20-second gut test (20–30 sites × 20s, score 1–10, discuss extremes)
3. Style tiles → element collages (atmosphere before layout)
4. Front-end prep chef codes from day one (env + crude pattern markup)
5. Full comp only after direction is validated and stakeholders ask for context
6. Browser ASAP; once there, stay there — spot comps only for organism-level wrinkles

Feedback decoder: "This feels all wrong" → new direction needed. "Move this, add a border" → direction approved; finish in browser.

## Design worst cases by default
No avatar · 87-item cart · 400-char title · 0 and 7-deep comments · first-time vs returning · admin vs user. One boolean in a pseudo-pattern per state.

## Governance thresholds & defaults
- Interface inventory first pass: 30–90 min, all disciplines, ONE screenshot per unique pattern.
- New pattern rule: assume one-off until a second team says "I want that!"
- Deprecation: never delete cold — flag (Sass Deprecate) + recommend replacement.
- Change found in an app → fix in the system: ask "is it broken everywhere?" before patching one page.
- Naming: structure, not context/content ("card," not "product card"). If tempted by location names, blur the content and rename.
- Every governance question ("who approves? how deployed? how announced?") needs a written answer before it's needed.

## Sync strategy (holy grail ladder)
1. Copy-paste front-end code (crude floor)
2. Compiled CSS/JS on versioned CDN URL — upgrade = bump `/1.3.5/`
3. Shared templating language bridges markup (Twig ↔ Drupal)
4. Pattern API feeding both library and production (Rizzo)
Decentralized giant org? Stop at 2–3 and still win.

## Tells & smells
- Pattern library called "nice to have" → it's about to be cut; bake it into the workflow silently.
- Style guide behind a login → visibility and recruiting value evaporating for zero real secrecy gain.
- Docs describe patterns but not where they're used → QA blindness; demand lineage.
- Updates feel high-friction → neglect spiral incoming; friction reduction is priority one.
- Big-reveal meetings scheduled → v9_FINAL_bradEdits.psd is your future.
