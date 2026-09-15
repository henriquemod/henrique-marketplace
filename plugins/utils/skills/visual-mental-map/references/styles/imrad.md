# IMRaD-lite

For a reader who has to weigh evidence. Set `"style": "imrad"` in the manifest.

**Origin.** Introduction, Methods, Results, and Discussion, the structure that became the norm for research articles between 1950 and 1980 according to Sollaci and Pereira's fifty-year survey (Journal of the Medical Library Association, 2004). Engineering report guides keep the same four questions.

**Section roles, in order.**

1. Question. What was investigated and why it matters, with the headline finding in one sentence.
2. Method. What was observed, measured, or read, how, and with which limits. Past tense.
3. Results. What was found, one finding per section, each with its figure. Report only; no interpretation yet.
4. Discussion. What the findings mean, which alternatives they rule out, and what remains uncertain.
5. Limits and next step. Threats to the conclusion stated plainly, then the action they permit.

**Opening paragraph must contain.** The question, why it matters, and the headline finding. A reader who stops here knows what was learned.

**Prose rules.** Separate observation from interpretation by section, never within a sentence. Give every finding its evidence source. Numbers appear with their unit and their comparison point. Write "we observed" or "the log shows", not "it seems". Captions state the finding and may carry its limit; add a separate scope line only for a qualification not already stated beside the figure.

**Views that fit.** One method view showing where evidence was taken, then one view per finding, then a discussion view only if it adds a relationship the findings did not show.

**Layouts that fit.** `figure-first` for findings, `comparison` for before-and-after, `margin-notes` for limits, `closing` for discussion.

**Builder furniture.** Section headings are numbered. A figure's scope line, when supplied, is labeled with `labels.limits`.

**Self-check.**

- Does the first paragraph give the finding, not just the question?
- Could a reader reproduce the method from the method section alone?
- Does any results section interpret? Move the sentence to discussion.
- Is every claim in discussion traceable to a numbered figure?
- Are the limits specific to this evidence, not generic disclaimers?

**Fails when** there is no evidence, only a proposal. An empty method section signals the wrong style; use Pyramid.

## Sources

- Sollaci and Pereira, "The introduction, methods, results, and discussion (IMRAD) structure: a fifty-year survey", J Med Libr Assoc 2004: https://pmc.ncbi.nlm.nih.gov/articles/PMC442179/
- George Mason University Writing Center, writing an IMRaD report: https://writingcenter.gmu.edu/writing-resources/imrad/writing-an-imrad-report
