# Chapter 12: The Science Behind This Book

## Core Idea
The book's claims rest on four years of primary, quantitative, theory-driven research; knowing the ladder of analysis types (description → exploration → inferential prediction) tells you exactly how much weight each claim can bear.

## Frameworks Introduced
- **Primary vs secondary research**: primary = the team collects new data (like a census) — more power and control, more cost; secondary = analyzing data someone else collected (case studies, market reports) — faster, cheaper, bounded by what exists. This book: primary.
- **Qualitative vs quantitative**: qualitative = non-numerical data (interviews, posts, observations); quantitative = numerical data — including surveys when answers are captured on scales. This book: quantitative (Likert-type instrument).
- **Leek's six levels of data analysis** (increasing complexity/cost):
  1. **Descriptive** — summarize and report (census, demographics).
  2. **Exploratory** — look for relationships and patterns; correlations live here; generates hypotheses.
  3. **Inferential predictive** — theory-driven hypotheses tested in field settings; the book's "impacts/drives/predicts" claims (via multiple linear regression and PLS regression).
  4. **Predictive** — forecast future events from historical data.
  5. **Causal** — randomized studies (A/B tests); the gold standard.
  6. **Mechanistic** — exact variable-level equations; physical sciences only.
  - The book uses levels 1–3 plus classification (clustering).
- **Classification/clustering analysis**: enter classification variables into a clustering algorithm, let significant groups emerge — used for high/medium/low performers on the four delivery metrics.

## Key Concepts
- **Population vs sample**: population = the whole group of interest; sample = the carefully selected portion actually analyzed; sampling quality determines whether conclusions generalize.
- **Correlation (Pearson's r)**: how closely two variables move together (−1..1); says nothing about direction or cause — a third variable or chance can explain any co-movement.
- **Theory-driven hypotheses**: inferential research states hypotheses from established theory *before* testing, avoiding "fishing for data."
- **Hierarchical clustering** (vs k-means): chosen because no prior expectation of group count, parent-child interpretability, and a modest dataset.

## Mental Models
- **Spurious correlations as vaccine**: per-capita cheese consumption correlates r = 0.9471 with deaths by bedsheet entanglement — remember this whenever a dashboard shows two curves moving together.
- **"Correlation isn't causation" has a middle rung**: inferential prediction is stronger than correlation but weaker than randomized causal evidence; read the book's arrows ("drives/predicts") at exactly that strength.
- **Confirmation-bias objection, answered**: science proceeds by stating theory-based hypotheses and testing them against data; accumulating supporting evidence builds confidence — that's the method, not bias.

## Anti-patterns
- **Fishing in the data**: running exploratory correlations and narrating them as causes.
- **Stopping at description**: vendor/analyst reports describing tool adoption tell you the state of the industry, not what drives outcomes.
- **Demanding lab-grade causality in business**: companies won't sacrifice profits to sit in control groups; field-based inferential design is the appropriate rigor.

## Worked Example
Placing the book's own claims on the ladder: the demographics of respondents (countries, org sizes, job titles, gender) are *descriptive*. The reported relationships like "deploy frequency is highly correlated with continuous delivery" are *exploratory* (Pearson correlations). The headline claims — continuous delivery and architecture drive delivery performance; delivery performance drives organizational performance; culture impacts both — are *inferential predictive*, tested via regression from theory-driven hypotheses. The high/medium/low performer taxonomy is *classification* (hierarchical clustering on the four metrics). Nothing in the book is level 4–6; that's why the authors write "predicts," not "causes."

## Key Takeaways
1. Ask of any industry claim: which analysis level is this — description, correlation, or theory-driven prediction?
2. The book's "X drives Y" arrows are inferential predictions from four years of primary quantitative data.
3. Correlations are exploration fuel, never conclusions.
4. Clustering found the performance groups without pre-labeling "good" and "bad."
5. Use theory to pick hypotheses before touching the data; that discipline is what separates research from fishing.

## Connects To
- **Ch 2**: the cluster analysis that produced performance profiles.
- **Ch 13**: how the survey measures themselves are validated.
- **Appendix C**: the specific statistical methods (regression, PLS).
