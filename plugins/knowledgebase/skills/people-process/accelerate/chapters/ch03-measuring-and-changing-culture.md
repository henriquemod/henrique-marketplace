# Chapter 3: Measuring and Changing Culture

## Core Idea
Culture can be measured scientifically using Westrum's typology; a generative culture predicts software delivery and organizational performance, and — critically — you change culture by changing what people do, not what they think.

## Frameworks Introduced
- **Westrum's typology of organizational culture** (a continuum, not just three boxes):
  - **Pathological (power-oriented)** — fear and threat; information hoarded, withheld, or distorted for political gain.
  - **Bureaucratic (rule-oriented)** — departments protect turf, insist on their own rules, do things "by the book" — their book.
  - **Generative (performance-oriented)** — focus on the mission; everything subordinated to good performance.
  - When to use: diagnosing why information doesn't flow, why failures repeat, why cross-team work stalls.
  - How: score the six contrasts — cooperation (low/modest/high), messengers (shot/neglected/trained), responsibilities (shirked/narrow/shared as risk), bridging (discouraged/tolerated/encouraged), failure (scapegoating/justice/inquiry), novelty (crushed/leads to problems/implemented).
- **Westrum's three characteristics of good information**: (1) answers the receiver's questions, (2) timely, (3) presented so the receiver can use it effectively.
- **The Likert-construct method for measuring culture**: strongly-worded statements ("On my team, messengers are not punished when they deliver news of failures…"), scored 1–7, averaged into a validated construct score (full item list in Ch 13).
- **Shook's insight for changing culture**: "the way to change culture is not to first change how people think, but to start by changing how people behave — what they do." Implement CD and Lean management practices → culture improves.

## Key Concepts
- **Three levels of organizational culture (Schein)**: basic assumptions (least visible), values (the "culture" we usually mean), artifacts (most visible).
- **Construct**: a survey measure statistically confirmed for discriminant validity, convergent validity, and reliability.
- **Generative culture's mechanisms**: higher trust/collaboration, mission primacy over personal/departmental politics, and a level playing field where hierarchy matters less.
- **Bureaucracy ≠ evil**: its goal is fairness via rules (Mark Schwartz); the pathology is when following rules outranks achieving the mission. Government teams can be generative; startups can be pathological.

## Mental Models
- **Culture predicts information flow, and information flow predicts performance** — initially validated for safety outcomes in aviation/healthcare; the research extends it to software delivery and organizational performance, plus job satisfaction.
- **Failure in complex systems is emergent**: accidents come from a complex interplay of factors, never a single careless human. "Human error" is where the investigation starts, not where it stops.
- **Google's team research corroborates**: who is on the team matters less than how members interact, structure work, and view contributions — team dynamics (esp. psychological safety) dominate individual talent.

## Anti-patterns
- **Throat-to-choke investigations**: hunting for the "responsible" person and punishing them — not just bad but dangerous; drives information underground.
- **Trying to change culture by persuasion** (posters, values workshops) instead of changing daily practice.
- **Treating culture as unmeasurable** and therefore unmanageable.

## Worked Example
The measurement recipe end-to-end: (1) adopt Westrum's model because it's well-defined, measurable, and predictive; (2) write seven Likert items mirroring the generative column (information actively sought; messengers not punished; responsibilities shared; cross-functional collaboration encouraged and rewarded; failure causes inquiry; new ideas welcomed; failures treated as improvement opportunities); (3) collect dozens–hundreds of responses; (4) run validity/reliability tests to confirm a single construct; (5) average item scores (1–7) per respondent for the team's culture score. In 2016 the cohort split 31% pathological / 48% bureaucratic / 21% generative. The measured construct then predicted both delivery performance and organizational performance — and Lean management + continuous delivery practices were shown to drive it (Figure 3.3), closing the loop: practices → culture → performance.

## Key Takeaways
1. Diagnose culture with Westrum's six contrasts; aim for generative.
2. Good information flow is the operational definition of good culture.
3. Blameless, inquiry-driven failure handling is the sharpest single test of your culture type.
4. You can't install culture directly: implement technical and Lean practices, and culture follows behavior.
5. Culture is quantitatively measurable — use the seven validated items with your own teams.

## Connects To
- **Ch 4**: the CD practices that drive generative culture.
- **Ch 7**: Lean management practices, the other culture driver.
- **Ch 11**: leaders' role in growing culture; **Ch 16**: ING's lived example ("change the routines, you create a different culture").
