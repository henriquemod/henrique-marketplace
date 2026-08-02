# Chapter 5: Maintaining Design Systems

## Core Idea
"A style guide is an artifact of design process. A design system is a living, funded product with a roadmap & backlog, serving an ecosystem" (Nathan Curtis). Without governance, maintenance, and a design-system-first mentality, the style guide joins the PSDs in the trash.

## Frameworks Introduced
- **Design system first**: The system underpins both products and pattern library — not the products with a documentation offshoot. This inserts *friendly friction*: every request is evaluated for its effect on the whole ecosystem, so improvements found at the application level get applied at the system level.
- **Make a thing → Show it's useful → Make it official**: The adoption ladder. Start organic (weekend hackathon, pilot project), package the pattern library so stakeholders can react to something tangible, prove savings, then win allocation of real time, budget, and people. If rejected, keep growing it grassroots until its value is undeniable.
- **Makers and users**: Makers create, maintain, and govern the system (birds-eye view); users apply its patterns to specific applications (on-the-ground view). "The Design System informs our Product Design. Our Product Design informs the Design System." — Jina Bolton, Salesforce. Not everyone contributes, but someone must own it. Large orgs: dedicated team (Salesforce ≈ a dozen FTEs). Small orgs: senior staff wearing another hat. Third parties: teach to fish, provide perspective.
- **The ten imperatives** (the chapter's spine): Make it **official** · **adaptable** · **maintainable** · **cross-disciplinary** · **approachable** · **visible** · **bigger** · **context-agnostic** · **contextual** · **last**.
- **The holy grail**: Pattern library and live applications perfectly in sync — change a pattern once, both update (Lonely Planet's Rizzo: a UI-pattern API feeding production *and* documentation). Practical bridge: shared templating language (Pattern Lab + Drupal both speaking Twig at Phase2); compiled CSS/JS on a versioned CDN URL (`/1.3.5/styles.css` — upgrading = bumping the number). Sharing markup is the hard part because markup and back-end logic intertwine. Not every culture can reach it (decentralized giants, e.g. the U.S. Web Design Standards) — partial systems still point toward the grail.

## Key Concepts
- **Governance questions** (answer before you need them): What happens when a pattern doesn't work for an application — modify, recommend another, or create new? How are new patterns requested? How are old ones retired? Who approves changes? Who updates docs? How do changes deploy? How do people find out?
- **Modification / addition / removal**: The three pattern-change types. Canonical's Vanilla team mapped theirs as a decision tree. Adding: assume one-off until a second team says "I want that!" — otherwise the library becomes a "bloated and unwieldy Wild West." Removing: deprecate gracefully (Salesforce's Sass Deprecate flags dying patterns and recommends replacements).
- **Neglect**: "The biggest existential threat to any system is neglect." — Alex Schleifer, Airbnb. If updates are high-friction, people stop making them; reducing friction is a top maker priority.
- **Context-agnostic naming**: "Carousel," not "homepage carousel"; "card," not "product card." Names based on location or content limit reuse. Exercise: blur the content in screenshots so teams name the structure.
- **Contextual documentation**: Show where patterns live — usage photos/videos (Material design) and pattern lineage (Pattern Lab) providing a QA paper trail.
- **Make it public**: Publishing the style guide increases visibility, creates accountability pressure, and recruits ("These are UI patterns, not nuclear codes"). Jina Bolton joined Salesforce because of its public style guide.

## Mental Models
- Redefine "done": the web is never done; a design system is a product with a roadmap, not a project with an end.
- A design system scales best practices: with accessibility, performance, and UX baked into patterns, users produce senior-quality work regardless of individual skill level — the system is a quality-control vehicle.
- Fine wine vs used car: maintained systems appreciate; unmaintained ones depreciate the moment they leave the lot.

## Anti-patterns
- **Style guide as archaeology**: A delivered artifact nobody funds; obsolete the moment it stops reflecting production, after which maintenance devolves into hotfixes.
- **Rigid single source of truth**: If users feel handcuffed by patterns that don't solve their problems, they abandon the system.
- **New pattern per whim**: Bloats the library; require evidence of reuse.
- **Style guide as developers-only resource**: Kills the shared-vocabulary benefit; a carousel alone needs input from editorial, copy, art direction, UX, front-end, and back-end.
- **Hiding it behind a login**: Reduces visibility and effectiveness for unfounded trade-secret fears.

## Worked Example
Design-system-first thinking, walked end to end: an A/B test on an e-commerce product detail page shows a custom-styled dropdown underperforming the browser default. The application-level fix — swap it on that page, done — erodes the system with a one-off. The system-level move: step back and ask "if it's underperforming here, is it underperforming everywhere?", investigate, then modify the dropdown *pattern* to remove custom styling. Every instance across every application inherits the improvement, and the pattern library still reflects reality. Broken behavior is usually *noticed* at the application level but should usually be *acted on* at the system level.

Communication kit for keeping the system visible: changelogs ("what changed this month"), roadmap, success stories, tips & tricks; automated nudges (Shyp posts every pattern pull request to #Design in Slack). Training: pair sessions, workshops, webinars, tutorials, onboarding. Support: issue trackers, office hours, chat channels, community forums, proactive outreach. Contributions: pull requests, interviews and roundtables, requests for feedback before breaking changes ("We're considering deprecating our carousel — thoughts?"), surveys, state-of-the-union meetings.

## Key Takeaways
1. Fund it or lose it: a design system is a living product needing a team, roadmap, and backlog.
2. Adopt design-system-first friction: act on application-level findings at the system level.
3. Write the governance plan early — the modification/addition/removal processes and who decides.
4. Chase the holy grail pragmatically: versioned CSS/JS is easy; markup sync needs a shared templating language; culture may cap how far you get.
5. Name patterns by structure, never by page or content, and document where every pattern is used.
6. Evangelize relentlessly — changelogs, training, support, and public publishing keep the system alive; neglect kills it.

## Connects To
- **Ch 1**: "Maintenance and governance" was flagged as the style-guide killer; this chapter is the answer, and "make it bigger" folds in ch01's style-guide ecosystem.
- **Ch 3**: Templating-language bridge and lineage features are the technical halves of "maintainable" and "contextual."
- **Ch 4**: "Make it official" extends ask-forgiveness; the interface inventory feeds naming.
- **Conway's law / org design**: Whether you can reach the holy grail depends on organizational structure as much as tech.
