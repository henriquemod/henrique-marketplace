# Choose the writing style

A document has a shape before it has sentences. Four shapes ship with this skill. Each answers a different reader need, orders sections differently, and asks a different thing of the opening paragraph. Pick one before the outline, confirm it with the user, and record it as `style` in the manifest.

## Infer, then confirm

Map the request to a style, then ask one question with the inferred style first, marked recommended, and the other three as options with one line each on the reader effect. Skip the question when the user names a style.

| The request sounds like | Style | Reader need |
| --- | --- | --- |
| "Should we", "which option", "review this design", "is this a good idea" | Pyramid | Decide |
| "What happened", "walk me through this flow", "how does a request travel", "explain the incident" | Narrative | Follow a story |
| "How does X work", "help me digest this", "explain this architecture", "onboard me" | Progressive | Learn a system |
| "Why does this fail", "analyze", "measure", "compare the numbers", "what did the test show" | IMRaD-lite | Weigh evidence |

The default when nothing matches is Progressive. The builder accepts `progressive`, `pyramid`, `narrative`, and `imrad`; it treats a missing `style` as `progressive`.

Every style keeps the rest of the skill: small views, honest abstraction, Simplified Technical English, unslop afterward, one question per section.

## Pyramid

**Origin.** Barbara Minto, *The Minto Pyramid Principle* (McKinsey practice, book 1987, current edition 1996). The same instinct appears as BLUF, "bottom line up front", in US Army AR 25-50, and in Amazon's narrative six-page memo described in Jeff Bezos's 2017 shareholder letter.

**Section roles, in order.**

1. Answer. The `summary` states the recommendation or conclusion in one or two paragraphs. Nothing precedes it.
2. Supporting arguments. One section per argument, each the same kind of idea, ordered by importance or by a logic the reader can name. Minto's three rules: each level summarizes the level below, ideas in a group are the same kind, and every group is ordered.
3. Evidence. Figures and details live under the argument they support, never before it.
4. Consequences and next step. What changes if the answer is accepted; what the reader does now.

**Opening paragraph must contain.** The answer itself, in a sentence a reader could forward alone. Minto's SCQA opening, Situation, Complication, Question, Answer, is allowed only when the reader does not yet share the situation; keep it to four sentences.

**Prose rules.** Paragraph first sentences state the point the paragraph proves. No section named "Background" or "Context"; context lives inside the argument that needs it. Present tense for the recommendation, past tense for evidence. Captions state what the figure proves for the argument, not what it shows.

**Views that fit.** One orientation view under the answer. One focused view per argument. A comparison pair when the answer chose between options.

**Layouts that fit.** `opener` or `tall-figure` for the answer page, `sidebar` or `figure-first` for arguments, `comparison` for options, `closing` for consequences.

**Builder furniture.** The summary renders as a tinted box labeled with `labels.answer`. Markdown renders it as a quoted block with the same label.

**Self-check.**

- Could the reader stop after page 1 and act correctly?
- Is every section heading a claim, not a topic?
- Does each figure sit under the argument it proves?
- Is there any paragraph the answer does not need? Cut it.
- Would a skeptical reader find the strongest counter-argument addressed?

**Fails when** the reader is hostile to the answer and needs the reasoning first, or when the material is a process to learn rather than a decision to make.

## Narrative

**Origin.** Minto's SCQA stretched to the whole document (her "indirect" order), the postmortem form in the Google SRE book (2016, chapter 15 and appendix D), and the running-example advice in Jennifer Widom's paper-writing notes.

**Section roles, in order.**

1. Situation. The world before the event, with the actors the reader must recognize later.
2. Complication. What changed or went wrong, in the order it happened.
3. Question. The one thing the reader now needs explained. Often a single sentence section or a bridge.
4. Resolution. How the system, team, or design answers it, step by step.
5. Lesson. What holds after the story, stated once.

**Opening paragraph must contain.** One concrete scenario with named actors and a moment in time: a specific order, request, or incident. Not a category of scenarios.

**Prose rules.** Past tense for the events, present tense for the lesson. Follow one instance through the whole document; do not switch to a second example. Every section opens by placing the reader in time: "After the payment confirmed, ...". Blameless when people appear: name roles and decisions, not fault. Captions say what happened in the figure's moment.

**Views that fit.** Block dynamic views with numbered steps for each stage; a `variant sequence` view for the critical exchange; the same participants, same colors, in every view.

**Layouts that fit.** `step-ladder` and `zigzag` for the unfolding stages, `full-figure` for the sequence, `closing` for the lesson.

**Builder furniture.** Bridges render centered and italic with extra space, as scene changes.

**Self-check.**

- Can the reader name the actors after the first paragraph?
- Does every section move time forward?
- Is there exactly one example, followed to the end?
- Does the lesson use only names the story introduced?
- Would removing a section break the chain of cause and effect? If not, it does not belong.

**Fails when** the reader needs the decision immediately, or when the subject has no sequence, such as a static hierarchy.

## Progressive

**Origin.** The Diátaxis "explanation" quadrant by Daniele Procida, understanding-oriented and discursive, and Google's Technical Writing course on ordering information for when the reader needs it.

**Section roles, in order.**

1. Orientation. What the reader will understand, what they are assumed to know, what is excluded.
2. First concept. The most familiar anchor, then one new idea attached to it.
3. Next concepts, each in prerequisite order, each reusing a name from the previous section.
4. Interaction. How the taught parts work together in one case.
5. Synthesis. The original question answered with only the concepts taught.

**Opening paragraph must contain.** The reader's question in their words, the prior knowledge assumed, and the boundary of the explanation.

**Prose rules.** Introduce at most three new terms per section. Reuse names exactly; never vary a term for style. Explain why a relationship exists before what it does. Compare alternatives when the reader might wonder "why not the other way". Captions name the one idea the figure adds.

**Views that fit.** A small orientation view, then one focused view per concept with a familiar element carried over, then one interaction view.

**Layouts that fit.** `opener`, `sidebar`, `margin-notes`, `step-ladder`, `two-column-essay`, `closing`.

**Builder furniture.** Takeaways render as callouts with a left rule; bridges as italic transitions.

**Self-check.**

- Does each section depend only on sections before it?
- Does each section reintroduce one familiar element before the new one?
- Are there more than three new terms in any section?
- Does the synthesis add a new concept? Move it up.
- Does the first paragraph exclude something explicitly?

**Fails when** the reader needs a task done now, or a decision made; explanation drifts into instructions or into a reference list.

## IMRaD-lite

**Origin.** Introduction, Methods, Results, and Discussion, the structure that became the norm for research articles between 1950 and 1980 according to Sollaci and Pereira's fifty-year survey (Journal of the Medical Library Association, 2004). Engineering report guides keep the same four questions.

**Section roles, in order.**

1. Question. What was investigated and why it matters, with the headline finding in one sentence.
2. Method. What was observed, measured, or read, how, and with which limits. Past tense.
3. Results. What was found, one finding per section, each with its figure. Report only; no interpretation yet.
4. Discussion. What the findings mean, which alternatives they rule out, and what remains uncertain.
5. Limits and next step. Threats to the conclusion stated plainly, then the action they permit.

**Opening paragraph must contain.** The question, why it matters, and the headline finding. A reader who stops here knows what was learned.

**Prose rules.** Separate observation from interpretation by section, never within a sentence. Give every finding its evidence source. Numbers appear with their unit and their comparison point. Write "we observed" or "the log shows", not "it seems". Captions state the finding; the scope line states the limit of that finding.

**Views that fit.** One method view showing where evidence was taken, then one view per finding, then a discussion view only if it adds a relationship the findings did not show.

**Layouts that fit.** `figure-first` for findings, `comparison` for before-and-after, `margin-notes` for limits, `closing` for discussion.

**Builder furniture.** Section headings are numbered. Each figure's scope line is labeled with `labels.limits`.

**Self-check.**

- Does the first paragraph give the finding, not just the question?
- Could a reader reproduce the method from the method section alone?
- Does any results section interpret? Move the sentence to discussion.
- Is every claim in discussion traceable to a numbered figure?
- Are the limits specific to this evidence, not generic disclaimers?

**Fails when** there is no evidence, only a proposal. An empty method section signals the wrong style; use Pyramid.

## Analogy-first, a technique inside any style

Start from a model the reader already holds, map it to the real thing, then break the analogy where it misleads. The popular "Feynman technique" label was coined by Scott Young in 2011; it is not a method Feynman published. Use it as a device within a section, never as a document structure: an analogy that runs the whole document forces the real system into the wrong shape. Name it as an analogy in the text and in the caption.

## Sources

- Barbara Minto, *The Minto Pyramid Principle*, and the SCQA framework: https://www.barbaraminto.com/
- US Army AR 25-50, "bottom line up front": https://en.wikipedia.org/wiki/BLUF_(communication)
- Jeff Bezos, 2017 letter to shareholders, on narrative memos: https://www.aboutamazon.com/news/company-news/2017-letter-to-shareholders
- Google SRE book, postmortem culture and example postmortem: https://sre.google/sre-book/postmortem-culture/ and https://sre.google/sre-book/example-postmortem/
- Jennifer Widom, tips for writing technical papers, on a running example: https://cs.stanford.edu/people/widom/paper-writing.html
- Daniele Procida, Diátaxis, explanation: https://diataxis.fr/explanation/
- Google Technical Writing Two, organizing large documents: https://developers.google.com/tech-writing/two/large-docs
- Sollaci and Pereira, "The introduction, methods, results, and discussion (IMRAD) structure: a fifty-year survey", J Med Libr Assoc 2004: https://pmc.ncbi.nlm.nih.gov/articles/PMC442179/
- George Mason University Writing Center, writing an IMRaD report: https://writingcenter.gmu.edu/writing-resources/imrad/writing-an-imrad-report
- Scott Young, the 2011 post that named the Feynman technique: https://www.scotthyoung.com/blog/2011/09/01/learn-faster/
