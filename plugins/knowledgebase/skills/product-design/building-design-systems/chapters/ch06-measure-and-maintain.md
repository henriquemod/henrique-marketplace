# Chapter 6: Measure and Maintain

## Core Idea
A design system cannot be completed and set aside — treat it as a product: set measurable goals tied to your business case, measure against baselines, plan for organizational and product growth, pay down UX debt continuously, and communicate every change.

## Frameworks Introduced
- **OKRs for design systems** (objective = what you want; key results = outcomes signaling you met it). The book's three model OKRs:
  1. *Reduce UX cycle time to increase speed to market* → road map for all priority-one components; publish 8 finalized guidelines/month; cut UX review time on code changes by 50%.
  2. *Accessibility is built into everything we do* → 100% of new components ship with the accessibility checklist met; all existing components updated within three months.
  3. *The design system is an organization-wide resource* → +10 non-design members in the system chat channel/month; +5 non-design contributions/month.
- **Two-survey measurement method** (when you lack analytics): a **team-member survey** (how often do you ask UX/front-end for styling help? usage help? how long to get answers? can you fix UI bugs without UX review? why don't you use the system?) and a **UX-member survey** (time spent answering styling/usage questions vs. brainstorming solutions vs. writing documentation). Send at the start, then at regular intervals; the delta is your effectiveness evidence.
- **Growth opportunities vs. risks**:
  - Opportunities: resources for stalled initiatives, a dedicated system team, richer UX (depth), missing features (breadth).
  - Risks: culture/morale loss from fast hiring, UX debt from new members not using the system (or UX hiring lagging engineering), system neglect due to onboarding load.
- **UX debt triad** for paying discrepancies down: **Incremental implementation** (one feature at a time, with a communicated road map — not everything at once), **Consistency** (designers own the system; schedule N improvements per sprint), **Collaboration** (prioritize with product management; ask engineers which fixes are hardest — UX debt is an organizational problem, not a design problem).
- **Four maintenance disciplines**: centralize the system with universal access; stay focused despite delivery pressure (the system is an organizational priority); set up checks and balances (self-documentation + designated maintainers + documented steps for adding and reviewing); stop trying to make it perfect — get something in and improve it.
- **Three research techniques for component iteration**: **A/B testing** (compare two component versions; tools or simple one-on-one prototypes), **usability testing** (hypothesis + assumptions list + script; change based on findings), **beta groups** (test new flows before general rollout).

## Key Concepts
- **UX debt**: inconsistencies that accumulate and harm the experience — gaps between documented styles and what's in the product, and component misuse across features. It creeps in whenever system standards aren't yet implemented.
- **Baseline-and-checkpoint measurement**: gather data before introducing the system, check at critical points — otherwise you can't demonstrate anything.
- **The system as a team member**: it takes on duties (answering known questions, enabling autonomy), freeing people for complicated tasks; its competencies should grow with the organization.

## Mental Models
- **Frame data by audience**: design/development managers care how teams function internally; executives care about time and money. Tell an effective story and defend the business case.
- **Guidelines are disposable**: if a guideline no longer works for the product, change or remove it — throwing out components and starting anew is allowed.
- **More guidelines = more complexity**: iteration adds weight; keep an open mind and let the system shift.

## Anti-patterns
- **Fixing all UX debt at once**: leads to long, drawn-out debates and no progress.
- **Silent changes**: unannounced guideline changes produce inconsistencies and wrongly implemented components — announce in team meetings, confirm engineering capacity, and file tracker issues when there's none.
- **Perfectionist deliberation**: debating every detail stops progress and exhausts the team.
- **Letting delivery pressure crowd out system work**: advocate for the system in scheduling.

## Worked Example
**The change-communication protocol** the chapter walks through: a usage guideline changes → announce it at the next team meeting → check with engineering whether the implementation update fits current capacity → if not, document the issue in the issue tracker so it's scheduled → for organization-wide changes, use a broad channel (chat channel, company call, or bulletin). Paired with onboarding duties during growth: instruct every new designer in using and contributing to the system, and run organizational announcements, AMAs, or internal webinars for other departments — having a system is not enough; you must share, socialize, and evangelize it continually.

## Key Takeaways
1. Measure against the business case from your pitch: adoption, development time, technical debt/bugs, UX quality, cross-team collaboration.
2. No analytics? Two recurring surveys quantify the time the system saves; the interval-over-interval delta is your proof.
3. UX debt is organizational — pay it down incrementally, per sprint, prioritized with product and engineering.
4. Build checks and balances: designated maintainers, documented contribution and review steps, self-documenting structure.
5. Iterate components with real research (A/B, usability tests, beta groups), and never change guidelines silently.

## Connects To
- **Ch 3**: the business case and baseline data this chapter's measurements defend.
- **Ch 5**: incremental implementation and the self-documenting single source of truth.
- **Ch 7**: GitLab's live example of maintainers, checks, and scaling.
- **Accelerate (Forsgren et al.)**: the same measure-to-sustain-momentum logic applied to delivery performance.
