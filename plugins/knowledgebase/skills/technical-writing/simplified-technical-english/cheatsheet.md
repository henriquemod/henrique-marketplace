# Cheatsheet — ASD-STE100 Simplified Technical English, Issue 9

## Thresholds the standard commits to

| Thing | Limit |
|---|---|
| Procedural sentence (steps, warnings, cautions) | 20 words |
| Descriptive sentence, note sentence | 25 words |
| Multi-word noun | 3 words (hyphenated group = 1) |
| Sentences per paragraph | 6 |
| Topics per paragraph / per sentence | 1 |
| Instructions per sentence | 1, unless simultaneous |
| Verb forms | 6: infinitive, imperative, simple present, simple past, simple future, past participle as adjective |
| Modals | CAN (CAN, COULD), WILL, MUST only |
| Parts of speech | 8; a word is approved as one |
| Technical-noun categories / technical-verb categories | 22 / 4 |
| Dictionary | 875 approved, 1,274 non-approved with alternatives, 208 approved verbs |
| Semicolons | 0 |
| Spelling | American (Merriam-Webster) unless a directive says otherwise |

## Word selection

- **UPPERCASE in dictionary?** → part of speech and meaning match yours? → use it. Mismatch → treat as non-approved.
- **lowercase?** → alternative with same part of speech and meaning → swap. Else → rebuild around the meaning (what does it mean here, what must the reader do). Else → fits a TN category (22) or TV category (4) in *this* context → use as technical term.
- **Absent?** → English dictionary → approved synonym → swap or rebuild; or justify as technical term from the company glossary.
- **Technical term chosen?** → nouns stay nouns, verbs stay verbs; same name for the same item everywhere; prefer an approved verb when it carries the meaning; be specific ("ream", not "machine").

## Procedural or descriptive?

| Question | Procedural | Descriptive |
|---|---|---|
| Purpose | tell the reader what to do | tell the reader what something is or does |
| Verb form | imperative | simple present/past/future; no imperative |
| Sentence limit | 20 words | 25 words |
| Passive | never | only when the agent is unknown |
| Condition | first, then comma, then command | topic sentence first, details gradually |
| Container | numbered steps, vertical lists | paragraphs of ≤6 sentences, one topic |
| Notes | information only, 25 words | notes only for tables/illustrations |
| Mixed in one list or note? | never | never |

## Sorting a sentence in a procedure

- Tells the reader to act → **work step** (imperative).
- Gives a limit, tolerance, or result → **same step, right after the action**.
- Prevents injury or death → **WARNING**; prevents damage → **CAUTION**; both → **WARNING**.
- Helps but is not needed → **NOTE**; verify with the notes test (procedure still works with notes removed).
- Contains "must" → only if safety or an important condition; otherwise plain imperative.

## Safety instruction anatomy

`LEVEL: [condition,] command. Risk or result.` Level from risk analysis; command or condition first; explanation last; ≤20 words per sentence; "DO NOT" repeated per list item.

## Passive → active

| You see | Do |
|---|---|
| "... by X" | make X the subject |
| "are used by X to Y" | "X Ys" |
| "can be / must be / is to be / will be Y-ed" in a step | imperative "Y the ..." |
| "can be Y-ed" in a description | "You can Y ..." or "We ..." |
| no agent, cause unknown, descriptive | keep the passive; never invent an agent |

## Word count: one word each

Numbers · number + unit ("10 °C") · abbreviations ("NASA", "10 a.m.") · alphanumeric identifiers ("36L7") · quoted text and formulas · titles, headings, placard/label text · proper nouns of people, organizations, places · hyphenated groups · text in parentheses (then count it as its own sentence). Colon in a list = period. Step and paragraph numbers do not count.

## Tells and smells

| If you see | You probably have |
|---|---|
| ";" | two sentences fused (Rule 8.1) |
| "-ing" outside a title or "welding torch"-type modifier | a progressive, gerund clause, or ambiguous modifier (Rule 3.5) |
| "by", "has been", "is being", "is to be", "can be" | passive or forbidden tense (Rules 3.2, 3.4, 3.6) |
| "should", "shall", "may", "have to", "need to" | MUST, CAN, or an imperative (Ch 12) |
| "e.g.", "i.e.", "etc." | Latin abbreviation (GR-6) |
| "ensure", "perform", "check the", "test the", "damage the" | recurring error (Ch 11 table) |
| "oil the", "grease the", "clamp the", "wire the" | technical noun used as a verb (Rule 1.7) |
| four or more nouns in a row | multi-word noun over 3 words (Rule 2.1) |
| step with "and then" | two steps (Rule 5.2) |
| command before "when"/"if" clause | condition in the wrong place (Rule 5.4) |
| NOTE with an imperative or a limit | a step or a safety instruction (Rule 5.5) |
| CAUTION that mentions injury | under-leveled; WARNING (Rule 7.1) |
| a bulleted sub-list, items ending in ";" or "," | list format violation (Rule 4.3) |
| "the circuit breaker 36L7" | article before identifier (Rule 4.5) |
| "he", "she", "they" with two possible referents | pronoun issue (GR-3, GR-7) |
| "make sure the ..." | missing "that" (GR-1) |
| same part called two names | inconsistent terminology (Rules 1.11, 9.4) |
| "above/below 20 psi", "turns green", "wear gloves", "see if" | approved word in a non-approved sense (Rule 9.2) |
| "put out", "give off", "go down" | phrasal verb (Rule 9.3) |
