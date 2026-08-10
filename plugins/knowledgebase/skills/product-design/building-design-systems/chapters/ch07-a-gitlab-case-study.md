# Chapter 7: A GitLab Case Study

## Core Idea
The authors' first-hand account of building GitLab's design system (design.gitlab.com): split ownership between buy-in and implementation, use the company's own mechanisms (issues, OKRs, code review) as forcing functions, ship a blank canvas iteratively — and remember that a system used only by design "is a failure" until the whole organization lives in it.

## Frameworks Introduced
- **Split-role model**: Sarrah owned *support* (stakeholder buy-in from CEO/VP Engineering/product, removing obstacles, evangelizing, backing the effort with department OKRs); Taurie owned *implementation* (tooling decisions, component library foundation, recruiting front-end allies). One person driving each concern kept both from being pulled in too many directions — and tooling deliberately had a single decision-owner.
- **Five goals** GitLab set (and later graded themselves on): increase speed of design and handoff; improve consistency; make time for exploratory UX and discovery; empower the entire company to make design decisions; speed up and improve onboarding.
- **Three scheduling levels** enabling designers and engineers to work in tandem each month: (1) documenting usage guidelines, (2) wrapping existing components and writing styles, (3) implementing new components in the product.
- **Reviewers + maintainers model** (adopted from GitLab's code-review process): everyone may review changes to the library and system; only *maintainers* — subject-matter experts who know the codebase deeply — can accept them.
- **OKRs as a forcing function**: the CEO initially resisted (OKRs were "for initiatives outside job responsibilities"); they argued the system's value transcends individual roles and won two quarters of dedicated OKRs. Habit outlived the OKR: designers kept including at least one design-system issue per release cycle.
- **Align system work with the product road map**: prioritize components tied to issues already on the product department's vision and strategy, so the problems you're working on anyway drive what enters the system.

## Key Concepts
- **Blank-canvas launch**: they didn't lock the system away until "ready" — they shipped placeholder to-do pages plus a component status page, and the whole department filled them in monthly.
- **Transactional role**: the failure state motivating the system — designers reduced to responding to milestones instead of shaping strategy.
- **Component redundancy**: buttons, badges, labels, and tags shared near-identical styling with no usage guidelines; defining each meant recognizing similarities, identifying differences, combining duplicates — reducing total components while giving each a visually unique style.
- **Tool pragmatism**: Sketch → Brand.ai plugin (best available; still slow, one-level nesting) → native Sketch libraries — switching only when it clearly improved workflow without setting back the build-out.

## Mental Models
- **"Nobody uses it" is the executive's truth**: after a year of daily internal use, one executive called the system a failure because *the organization* wasn't using it. Perception of adoption is measured outside your department.
- **Gather allies when resources are zero**: two interested front-end engineers recruited at an annual summit became lasting implementation allies; interest is a resource.
- **Use your company's native way of working**: at GitLab everything starts with an issue — the "[META] UX Big Plan" issue committed the department publicly ("declare our intentions... be visibly committed" via design.gitlab.com).

## Anti-patterns
- **Evangelizing only inside design**: the near-fatal mistake — daily use by designers created false confidence in adoption.
- **Endless tool evaluation**: "if we continued to evaluate every tool available, we would never make progress."
- **Waiting for a polished launch** instead of shipping the structure with to-dos.

## Worked Example
**The adoption rescue, end to end.** Situation: system live at design.gitlab.com, old UX guide fully migrated, new components documented, blog posts drawing applicants — yet an executive judges it a failure because "nobody was using it." Response: (1) announcements in the company call, weekly engineering newsletter, and product management meetings; (2) design-system review made part of onboarding for all front-end engineers and product managers; (3) a dedicated company chat channel shared with the whole organization; (4) branding the system with its own name and styling to create buzz; (5) design-system additions highlighted in kickoff calls. Result: engagement rose across departments and in the wider UX community — designers worldwide sharing posts and applying to open roles.

## Key Takeaways
1. Split buy-in ownership from implementation ownership; give tooling one decision-maker.
2. Piggyback on existing company mechanisms — issues, OKRs, code review — instead of inventing new process.
3. Ship the skeleton early: blank pages with to-dos plus a status page turn the whole department into contributors.
4. Reviewers propose, maintainers accept: expertise-gated merges prevent inconsistencies while spreading knowledge.
5. Champion the system relentlessly outside design — internal daily use is not adoption.
6. Celebrate small successes; reiterate goals often; align with other teams' goals so your effort can't be sidelined.

## Connects To
- **Ch 3**: the buy-in and communication strategies, executed live (including the "we don't see the value" objection in executive form).
- **Ch 5**: the case studies generalized; single source of truth via Vue components and CSS refactoring.
- **Ch 6**: OKR examples, checks and balances, and evangelism mechanics in practice.
- **Next steps they set**: fold marketing/brand guidelines into the system; iterate designers away from design tools toward prototyping in production code.
