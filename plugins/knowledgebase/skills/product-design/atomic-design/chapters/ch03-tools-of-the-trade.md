# Chapter 3: Tools of the Trade

## Core Idea
Pattern Lab demonstrates the qualities every effective pattern library needs: nested (Russian-doll) pattern includes, dynamic data separated from structure, pattern variations, viewport testing, code view, documentation, and lineage. The tool is secondary — the qualities are the checklist.

## Frameworks Introduced
- **Pattern Lab is / isn't**: *Is* — a static site generator for atomic design systems, a pattern documentation and annotation tool, a pattern starter kit. *Isn't* — a UI framework like Bootstrap, language/library/style-dependent, or a CMS replacement. Its deliberately ugly default UI exists so nobody mistakes it for suggested styles; output is backend-agnostic HTML/CSS/JS.
- **Russian nesting dolls (nested includes)**: Atoms are included inside molecules, molecules inside organisms, organisms inside templates. Change a pattern once and every instance updates — this keeps UIs **DRY** ("don't repeat yourself") and beats hunting through hundreds of Photoshop files.
- **Dynamic data via JSON**: Default placeholder content lives in `data.json`; page-level JSON files override it. Four benefits, worth citing verbatim: (1) clean separation between structure and content; (2) an ad hoc CMS without installing WordPress/Drupal; (3) a blueprint for back-end developers integrating the UI into a real CMS; (4) non-developers can safely edit content, freeing developers from "death by a million paper cuts."
- **Pseudo-patterns**: A `~` file (e.g. `dashboard~admin.json`) inherits the base pattern's data and appends/overrides — articulating wildly different UI scenarios from a single variable change.
- **Qualities of effective pattern libraries** (the tool-agnostic checklist): pattern descriptions and annotations; showing relevant HTML/template/CSS/JS code; viewing patterns across the whole resolution spectrum; showcasing pattern variations; dynamically adding real representative content; contextual info (what a pattern contains and where it's used).

## Key Concepts
- **Mustache include**: `{{> atom-thumbnail }}` — logicless templating; `>` means include, `{{# name }}...{{/ name }}` sections name an instance so its content can be swapped.
- **ish.**: Frost's viewport tool giving randomized small-ish/medium-ish/large-ish sizes so teams consider the entire resolution spectrum, not just iPhone/iPad/desktop widths. Doubles as a client education tool.
- **Code view**: Exposing a pattern's underlying code speeds development (copy-paste) and enforces syntax conventions. Salesforce Lightning shows HTML + SCSS; Lonely Planet's Rizzo shows only the *include call* because its pattern library and production are perfectly in sync (the "holy grail," detailed in ch05).
- **Living documentation & annotations**: Docs from every discipline baked into the living system (markdown files per pattern; clickable in-context annotations) instead of giant PDFs that get trashed at launch.
- **Pattern lineage**: Pattern Lab displays what patterns compose a component *and* everywhere it's used — instant QA impact analysis and a detector of redundant/underused patterns to weed out before launch.
- **Container queries**: Elements adapting to their parent container rather than the viewport — the promise that makes fully fluid, drop-anywhere patterns feasible.

## Mental Models
- Choose a pattern library tool the way you choose any tech: by fit with your organization's infrastructure and how your team works — never by tool hype. "It's not about the tools we use, but how we use them."
- The more fluid a component, the more resilient and versatile: build patterns to live full-bleed, in an article, or in a sidebar without modification.
- Design best case, worst case, and everything between: "What if the user has 87 items in their cart? A 400-character title? Seven layers of nested comments?"

## Worked Example
The admin-dashboard pseudo-pattern, end to end. A dashboard lists collaborators from an array in `dashboard.json` (names deliberately stress-test the pattern — one title is "President of the Longest Company Name in the World Corporation, Global Division"). To design the admin variant without duplicating anything:
1. Create `dashboard~admin.json` — inherits all collaborator data.
2. Add one line: `"isAdmin": true`.
3. In the block pattern, wrap the extra actions in a Mustache section:
```mustache
<div class="block">
  <img src="{{ img }}" alt="{{ name }}" />
  <h3>{{ name }}</h3>
  {{# isAdmin }}
  {{> molecules-block-actions }}
  {{/ isAdmin }}
</div>
```
Edit/delete buttons now render only in the admin pseudo-pattern. The same one-variable technique can swap navigation, add panels, or reshape the whole UI — every state of the design documented and testable without a database.

## Key Takeaways
1. Nested includes make the pattern library DRY: build small patterns once, compose upward, change in one place.
2. Separate structure from data — it saves time, creates an ad hoc CMS, briefs back-end developers, and lets non-developers contribute.
3. Use pseudo-patterns (or your tool's equivalent) to design every meaningful UI state, not just the best case.
4. Evaluate any pattern-library tool against the six-quality checklist above before adopting it.
5. Lineage information tells you exactly what to retest when a pattern changes — demand it from your tooling.

## Connects To
- **Ch 2**: The folder structure mirrors the five stages — and the labels are renameable, echoing ch02's taxonomy flexibility.
- **Ch 4**: The TechCrunch header was prototyped in Pattern Lab while comps were still in flight.
- **Ch 5**: Templating languages (Mustache, Twig) become the bridge to the holy grail of pattern-library/production sync.
- **BEM/OOCSS**: Complementary — Pattern Lab doesn't dictate CSS architecture; bring your own.
