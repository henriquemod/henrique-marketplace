# Chapter 7: Management Practices for Software

## Core Idea
Lean management — WIP limits, visual displays, and monitoring-driven decisions, used together — drives delivery performance and culture; external change approval boards don't improve stability at all, they only slow everything down.

## Frameworks Introduced
- **The three components of Lean management** (plus lightweight change management):
  1. **Limit WIP** — and use the limits to expose obstacles and drive process improvement that increases throughput. WIP limits alone don't predict performance; they must lead to improvement.
  2. **Visual displays** — dashboards/kanban/storyboards showing quality and productivity metrics, defect/failure rates, work status — shared broadly with engineers *and* leaders, aligned with operational goals. Visibility and the high-quality communication it enables are the point.
  3. **Feedback from production monitoring** — use application performance and infrastructure monitoring data to make business decisions daily — not just to page people.
  - When to use: designing how software teams are managed; combined use is what produces the strong effect.
- **Lightweight change approval**: peer review (pair programming or intrateam code review) + a deployment pipeline that detects and rejects bad changes — for all change types: code, infrastructure, database.
- **Segregation of duties without a CAB** (for regulated industries): (1) someone uninvolved in authoring reviews and records approval in a system of record (PR approval, pipeline manual stage); (2) changes reach production only via a fully automated deployment pipeline from version control — which also hands auditors a complete record of what changed, where it came from, what validated it, who approved it and when.

## Key Concepts
- **Change advisory board (CAB)**: external approval body; negatively correlated with lead time, deploy frequency, and restore time; *no* correlation with change fail rate — worse than having no approval process at all.
- **Approval only for high-risk changes**: not correlated with performance either way.
- **Peer review / no approval**: teams using these achieve higher delivery performance.
- **Risk management theater**: box-checking so that "at least we followed the process" when things go wrong.

## Mental Models
- **The Lean triad is synergistic**: WIP limits expose obstacles → visual displays broadcast them → monitoring feedback validates fixes. Any one alone underperforms.
- **Why external approval can't work**: no outside body can review tens of thousands of changed lines from hundreds of engineers and accurately predict impact on a complex production system; every developer has shipped an "innocuous" change that took the system down.
- **Governance over inspection**: the legitimate outside role is monitoring delivery performance and helping teams adopt practices that improve it — not inspecting individual changes.

## Anti-patterns
- **CABs as stability insurance**: the data says they add delay and handoffs without improving stability.
- **WIP limits as ritual**: capping tickets without removing the obstacles the cap reveals.
- **Dashboards nobody can see**: metrics gathered but not broadly shared, or not aligned to operational goals.
- **Monitoring as pager-only**: rich production data used solely for incident wake-ups, never for business decisions.

## Worked Example
The change-approval study, reconstructed: respondents were classified into four scenarios — (1) all changes need external approval (manager/CAB); (2) only high-risk changes need approval; (3) peer review manages changes; (4) no approval process. Results: (2) showed no correlation with performance; (3) and (4) achieved higher performance; (1) achieved lower performance. Follow-up on (1) against stability specifically: external approval was negatively correlated with tempo *and* restore time and uncorrelated with change fail rate — i.e., the CAB fails at the very thing it exists for. Recommendation as decision rule: replace the CAB with intrateam peer review plus an automated pipeline gate; in regulated contexts, satisfy segregation-of-duties with the two mechanisms above rather than a separate approval body.

## Key Takeaways
1. Use WIP limits, visual displays, and production-monitoring feedback *together*.
2. Replace external change approval with peer review + deployment pipeline for all change types.
3. Regulated? A pipeline gives auditors a better record than a CAB ever did.
4. Redirect external risk managers from inspecting changes to improving delivery capability.
5. Lean management practices also decrease burnout and cultivate generative culture.

## Connects To
- **Ch 3**: Lean management is one of the two measured drivers of Westrum culture.
- **Ch 4**: the deployment pipeline that makes lightweight approval safe.
- **Ch 9**: these practices' effect on burnout.
- **Lean manufacturing lineage**: Toyota → Poppendiecks' Lean Software Development.
