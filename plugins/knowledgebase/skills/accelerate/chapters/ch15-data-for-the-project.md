# Chapter 15: The Data for the Project

## Core Idea
The research targeted DevOps-familiar professionals via snowball sampling across four annual cross-sectional collections — a deliberate design whose trade-offs (explanatory power over full-industry representativeness) are known and managed.

## Frameworks Introduced
- **Target-population design**: define who you study — here, professionals familiar with DevOps terminology (whether or not they identify as practitioners) — because (1) it focuses collection on those doing modern software delivery, and (2) respondents who need 15 minutes of concept definitions abandon surveys.
  - Trade-off accepted: no data from teams unfamiliar with CI/config management — likely worse than the measured low performers — so comparisons understate the possible transformation delta, in exchange for explanatory power within a tighter population.
- **Snowball (referral) sampling** — appropriate when:
  - The population can't be enumerated (no accrediting board for DevOps; job titles too generic or nontraditional to scrape).
  - The population is averse to being studied ("Lean transformation" history = workforce reductions; referrals let peers vouch for the survey and researchers).
  - Mitigations for its known limitations: seed with the largest, most diverse initial invitation set possible (multiple mailing lists, social media, outreach to underrepresented groups), so results aren't hostage to a narrow seed group.
- **Bias-avoidance in wording**: never ask "do you practice CI?" (everyone claims CI); ask about core observable aspects — e.g. "are automated tests kicked off when code is checked in?"
- **Triangulation routine** (guarding against blind spots): engage community and conferences for emerging trends; external subject-matter experts review hypotheses annually; scan literature in other fields; solicit research ideas from the community each year; revisit hypotheses when mismatches appear.

## Key Concepts
- **Cross-sectional design**: data collected at a single point in time each year; responses not linked across years, so no longitudinal analysis — but repetition over four years reveals industry-level patterns, and single-point collection reduces design variability.
- **Probability vs nonprobability sampling**: random selection requires an enumerable population with equal selection chances — impossible here, hence nonprobability (snowball).
- **Generalizability argument**: version control, automated testing, and trust/transparency cultures are likely beneficial beyond the DevOps-familiar population, since the underlying frameworks predict outcomes in healthcare, aviation, and other contexts.

## Mental Models
- **Every research design trades something**: no design answers all questions; the skill is choosing trade-offs consciously and disclosing them.
- **Ask about behaviors, not identities**: self-identified practice labels ("we do CI/Agile/DevOps") measure fashion; behavioral items measure practice.

## Anti-patterns
- **Claiming CI by name**: the canonical example of label inflation the survey design routes around.
- **Narrow-seed snowballs**: referral sampling from a small homogeneous group inherits its biases.
- **Ignoring who's missing from your sample** when interpreting results.

## Worked Example
The sampling pipeline, reconstructed: seed invitations went to the authors' combined mailing lists (prior years' participants, Puppet's configuration-management marketing database, Gene Kim's and Jez Humble's reader lists), professional-group lists, and deliberate outreach to underrepresented-group organizations; authors and sponsors amplified on Twitter and LinkedIn; every respondent could refer others (the snowball). Four collections (2014–2017), each a 4–6 week window, ~23,000 total responses across thousands of organizations. When you cite Accelerate's findings, this is the population behind them: worldwide, DevOps-aware, self-selected-plus-referred — strong for "what drives performance among modern delivery organizations," weaker for "the average enterprise."

## Key Takeaways
1. Define your target population before collecting anything; disclose who's excluded.
2. Snowball sampling is legitimate for un-enumerable or study-averse populations — if seeded wide and diverse.
3. Word items behaviorally to defeat label inflation.
4. Cross-sectional ≠ longitudinal: patterns across repeated snapshots, not tracked individuals.
5. Triangulate survey findings with community engagement, expert review, and literature.

## Connects To
- **Ch 12**: where this design sits in the analysis hierarchy.
- **Ch 13/14**: item-writing discipline and the survey rationale.
- **Ch 16 intro**: hands off to the ING transformation narrative (Part III).
