# Narrative

For a reader who has to follow a story. Set `"style": "narrative"` in the manifest.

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

## Sources

- Google SRE book, postmortem culture and example postmortem: https://sre.google/sre-book/postmortem-culture/ and https://sre.google/sre-book/example-postmortem/
- Jennifer Widom, tips for writing technical papers, on a running example: https://cs.stanford.edu/people/widom/paper-writing.html
- Barbara Minto, *The Minto Pyramid Principle*, for SCQA: https://www.barbaraminto.com/
