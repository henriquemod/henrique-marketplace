---
name: simplified-technical-english
description: "Knowledge base from \"ASD-STE100 Simplified Technical English, Issue 9\" by the ASD STEMG. Use when writing or reviewing technical documentation in STE: approved words, technical nouns and verbs, verb forms, procedural vs descriptive sentences, warnings and cautions, word count; studying the standard; or referencing its rules."
---

<!-- argument-hint: [topic, rule number, or chapter number] -->

# ASD-STE100 Simplified Technical English, Issue 9
**Author**: ASD Simplified Technical English Maintenance Group (STEMG) | **Pages**: ~434 | **Chapters**: 12 | **Generated**: 2026-09-04

## How to Use This Skill

- **Without arguments** — load the core rules for reference
- **With a topic** — ask about `passive voice`, `word count`, `warnings`, or another indexed topic; I find and read the relevant chapter
- **With a rule** — ask for `rule 5.4` or `section 3`; I load the chapter that holds it (section N is chapter N+1)
- **With a chapter** — ask for `ch06`; I load that specific chapter
- **Browse** — ask "what chapters do you have?" to see the full index

When you ask about a topic not covered in Core Frameworks below, I will read the relevant chapter file before answering. The dictionary itself (875 approved and 1,274 non-approved words) is not reproduced; ch11 explains how to read it and ch12 curates the substitutions that matter most in software and engineering documents.

---

## Core Frameworks & Mental Models

**STE is an allowlist plus a grammar.** Simplified Technical English (STE) is a controlled natural language for technical documentation: 53 writing rules in 9 sections (Part 1) and a controlled dictionary (Part 2). A sentence is STE only when every word is justified *and* every construction is permitted. STE regulates expression, not formatting, abbreviations, or units; pair it with your publication specification and style guide. It exists to make text unambiguous for non-native readers and cheap to translate by humans, machine translation, and language models.

**Three legal word sources (Section 1).** (1) Approved dictionary words, shown in UPPERCASE, each approved as one part of speech with one meaning and listed forms: "test" and "check" are nouns only ("Do a test of"), "damage" is a noun only ("cause damage to"), "follow" means come after, so instructions are "obeyed". (2) Technical nouns: noun terms of your company, industry, or subject field, justified by one of 22 categories (parts, machines, tools, materials, facilities, systems, science and math, navigation, numbers and units, quoted text, roles and organizations, body parts, personal effects, medical, documents, environment, colors, damage, computer science and ICT, civil and military, law, life forms). (3) Technical verbs, justified by one of 4 categories (manufacturing, computer processes, subject fields, law). A non-approved word is legal only as, or inside, a technical noun ("main landing gear" stays; "the main parts" → "primary"). Never verb a technical noun ("Apply oil to", not "Oil"); never noun a technical verb. Prefer an approved verb over a technical verb whenever it carries the meaning; be specific when you use one ("ream", not "machine"). One item, one name, for the whole document. American spelling.

**Multi-word nouns: three words (Section 2).** The head noun is last, so every extra modifier is a guessed relationship. Unpack with "of", "on", "in", "for", or "that" ("Calibration of the resistance of the runway light connection"). An official term longer than three words is written in full once, then aliased ("referred to as the 'safety connector pin'"), abbreviated with the official abbreviation, or hyphenated into units that count as one word ("main-gear-door retraction-winch handle"). Do not abbreviate or hyphenate three-word terms; do not edit official hyphens.

**Verbs: six forms, active voice (Section 3).** Infinitive, imperative, simple present, simple past, simple future, past participle as adjective. No perfect, progressive, or modal-passive constructions ("has adjusted" → "adjusted"; "must be adjusted" → "Adjust"; "can be adjusted" → "You can adjust"). "-ing" survives only inside technical nouns ("Troubleshooting", "welding torch") and a few approved words ("during", "remaining", "missing"). Active voice always; in descriptive text the passive is allowed only when the agent is unknown, and you never invent one. Four conversions: agent first; infinitive becomes the verb; imperative in procedures; add "you" (reader) or "we" (organization). Actions are verbs: "shows 450 ohms", not "gives an indication of".

**Sentences: complete, concrete, listed (Section 4).** Write every word: no dropped subjects, verbs, or articles, no contractions. Concrete over abstract ("Make sure that there are no leaks", not "No leaks are permitted"). Complex content goes into a vertical list: colon after the lead-in (counts as a period), one identifier per item, uppercase start, period only on full sentences and the last item, no nesting, no mixing procedural and descriptive items, "DO NOT" repeated per safety item. Connectors "and", "but", "then", "thus", "as a result", "at the same time" and demonstratives "this", "these" make logic visible. Articles scope adjectives ("the new O-rings, spacers, nut" = all new; "the new O-rings, the spacers, the nut" = only the O-rings); none before general concepts or before a noun with an alphanumeric identifier ("Tag circuit breaker 36L7").

**Procedures: 20 words, one instruction, imperative, condition first (Section 5).** Each sentence at most 20 words, warnings and cautions included; notes get 25. One instruction per sentence unless the actions are simultaneous ("Cut and remove the wire"); a result or limit may follow its action in the same step. Imperative always; "must" only for safety or an important condition. Condition, comma, command ("When the light comes on, set the switch to NORMAL"), and the comma's position changes meaning. Notes inform only: no imperatives, limits, or hazards. Run the notes test: the procedure must work with every note removed; otherwise the note's content becomes a step or a safety instruction.

**Descriptions: 25 words, gradual, chained, paragraphed (Section 6).** No imperatives. One subject per sentence, information in increments. Repeat key words verbatim so each sentence hooks the previous one; connectors act as traffic signs. Paragraphs open with a topic sentence, hold one topic, and stop at six sentences; the topic sentences alone should read as an outline.

**Safety instructions: level, command, reason (Section 7).** Risk analysis first: injury or death → WARNING; damage to objects → CAUTION; both → WARNING. Then `LEVEL: [condition,] command. Risk or result.` Concrete hazard words ("explosion", "injury", "death", "corrosion") over abstractions ("cleanliness is imperative"). Other level words or symbols are acceptable if the anatomy holds (ISO 45001, ANSI Z535, ISO 3864). Hazards never hide in notes.

**Punctuation and word count (Section 8).** No semicolon; two sentences. Hyphens for compound modifiers before a noun, two-word numbers, letter/number-plus-noun shapes ("O-ring", "3-prong"), noun-first verbs ("heat-treat"), and vowel-vowel prefixes ("de-icing"). Parentheses for references, identifiers, step numbers, abbreviations, "test(s)", explanations, alternatives. Count one word for each number, number plus unit, abbreviation, alphanumeric identifier, quoted text or formula, title or placard text, proper noun, hyphenated group, and parenthetical (which is also its own sentence); step numbers do not count; a list colon ends the sentence and each item is a new one.

**Writing practices (Section 9).** When a word-for-word swap fails (different part of speech, meaningless result, changed meaning, or word absent), ask what the word means here and what the reader must do, then rebuild ("so that it clears the track locks" → "until it is away from the track locks"). Approved words keep one restricted sense: "wear" is friction damage, "see" is with the eyes, "turn" is around an axis, "above/below" are positions, so limits use "more than/less than". No phrasal verbs ("put out" → "extinguish"). Same step type, same wording; same item, same noun, every time. Keep "that" after "make sure", "show", "recommend"; disambiguate "with", "this", "they"; no "e.g.", "i.e.", "etc."; gender-neutral only; use the possessive only when sure.

**Reading the dictionary (Part 2).** Four columns: word (part of speech), approved meaning or UPPERCASE ALTERNATIVES, STE example, non-STE example. Alternatives are hints, often of another part of speech ("need" → NECESSARY: "It is necessary to"). Verb entries list every legal form; modals are CAN (CAN, COULD, never COULD for possibility), WILL, MUST. Help notes narrow meanings (ABOUT = concerned with; ABOVE = position), restrict context (SWALLOW: safety only), or add constraints (BE: only IS, WAS, ARE, WERE). The recurring-errors list is the everyday fix list: ensure → MAKE SURE, perform → DO, may → CAN, should/shall → MUST, however → BUT, therefore → THUS, since → BECAUSE, avoid → PREVENT, main → PRIMARY, press → PUSH, rotate → TURN, using → WITH, both → THE TWO.

**Software documentation in STE.** Product nouns (database, firewall, menu, token, backup, plug-in) are category 19 technical nouns; UI and system actions (click, type, paste, delete, download, install, reboot, update) are category 2 technical verbs. "Click Save" is a technical verb plus quoted text. Requirements collapse to MUST or the imperative, possibility to CAN, permission to LET; most doing verbs collapse to DO, USE, MAKE, CHANGE, START, STOP, GET, GIVE, KEEP, SHOW, MAKE SURE, TELL.

---

## Chapter Index

| # | Title | Key Frameworks |
|---|-------|----------------|
| [ch01](chapters/ch01-what-ste-is.md) | What ASD-STE100 Is (General Introduction) | two-part standard, one word one meaning, core vocabulary + technical terms, what STE does not regulate, history to Issue 9 |
| [ch02](chapters/ch02-words.md) | Words (Section 1, Rules 1.1–1.14) | three word sources, part of speech, approved meaning and forms, 22 TN categories, 4 TV categories, no verbing nouns, one name per item, spelling |
| [ch03](chapters/ch03-multi-word-nouns.md) | Multi-word Nouns (Section 2) | three-word cap, unpack with prepositions, alias / abbreviation / hyphen methods for official terms |
| [ch04](chapters/ch04-verbs.md) | Verbs (Section 3) | six verb forms, no auxiliaries, "-ing" restriction, active voice, four passive conversions, verbs for actions |
| [ch05](chapters/ch05-sentences.md) | Sentences (Section 4) | concrete sentences, no omissions or contractions, vertical list format, connectors, articles and demonstratives |
| [ch06](chapters/ch06-procedural-writing.md) | Procedural Writing (Section 5) | 20 words, one instruction, imperative, condition-comma-command, notes and the notes test |
| [ch07](chapters/ch07-descriptive-writing.md) | Descriptive Writing (Section 6) | gradual information, key-word chaining, 25 words, topic sentences, six-sentence paragraphs |
| [ch08](chapters/ch08-safety-instructions.md) | Safety Instructions (Section 7) | warning vs caution, risk analysis, level-command-reason anatomy |
| [ch09](chapters/ch09-punctuation-and-word-count.md) | Punctuation and Word Count (Section 8) | no semicolon, hyphen cases, parentheses uses, one-word elements, colon and parenthetical counting |
| [ch10](chapters/ch10-writing-practices.md) | Writing Practices (Section 9, GR-1–GR-8) | different construction, restricted meanings, phrasal verbs, consistent style, that/with/this/pronouns, false friends, Latin abbreviations, inclusive language |
| [ch11](chapters/ch11-dictionary-guide.md) | How to Read the Dictionary (Part 2 Introduction) | four columns, eight parts of speech, verb forms and modals, help categories, selection flowchart, recurring errors, 208 approved verbs |
| [ch12](chapters/ch12-common-substitutions.md) | Common Substitutions for Technical and Software Documentation | curated non-STE → STE tables by function, software terms as technical nouns and verbs |

## Topic Index

- **Abbreviations** → ch01, ch03, ch09
- **Active / passive voice** → ch04
- **Adjectives (forms, past participle as adjective)** → ch02, ch04, ch11
- **Alphanumeric identifiers** → ch05, ch09
- **American English spelling** → ch02
- **Approved meaning / restricted meaning** → ch02, ch10, ch11
- **Approved words** → ch02, ch11
- **Articles and demonstrative adjectives** → ch05
- **Auxiliary verbs, tenses** → ch04
- **Cautions** → ch08
- **Change form, STEMG** → ch01
- **Colons, vertical lists** → ch05, ch09
- **Colors** → ch02
- **Computer / software terms** → ch02, ch12
- **Conditions in instructions** → ch06
- **Connecting words and phrases** → ch05, ch07
- **Consistent style** → ch10
- **Contractions, omitted words** → ch05
- **Descriptive writing** → ch07
- **Dictionary (columns, help, alternatives)** → ch11
- **False friends** → ch10
- **Hyphens** → ch03, ch09
- **"-ing" form** → ch04
- **Imperative form** → ch04, ch06
- **Inclusive / gender-neutral language** → ch10
- **Instructions, work steps** → ch06
- **Key words and key phrases** → ch07
- **Latin abbreviations** → ch10
- **Modal verbs (can, could, will, must, may, should)** → ch11, ch12
- **Multi-word nouns** → ch03
- **Notes** → ch06
- **Paragraphs, topic sentences** → ch07
- **Parentheses** → ch09
- **Parts of speech** → ch02, ch11
- **Phrasal verbs** → ch10
- **Possessive form** → ch10
- **Pronouns ("this", "they")** → ch10
- **Punctuation** → ch09
- **Quoted text** → ch02, ch09
- **Recurring errors** → ch11
- **Safety instructions** → ch08
- **Semicolon** → ch09
- **Sentence length** → ch06, ch07, ch09
- **Substitutions (non-STE → STE)** → ch11, ch12
- **Technical nouns** → ch02, ch03
- **Technical verbs** → ch02
- **"That" (conjunction)** → ch10
- **Translation** → ch01
- **Verb forms** → ch04, ch11
- **Warnings** → ch08
- **"With"** → ch10
- **Word count** → ch09
- **Word-for-word replacement vs different construction** → ch02, ch10

## Supporting Files

- [glossary.md](glossary.md) — all key terms with definitions
- [patterns.md](patterns.md) — the standard's techniques as reusable procedures
- [cheatsheet.md](cheatsheet.md) — thresholds, decision rules, tells and smells

---

## Scope & Limits

This skill covers the standard's rules and the dictionary's structure and most-used entries. The full 875-word approved list and 1,274 non-approved entries are not reproduced; consult the standard (free from asd-ste100.org) for any specific word. The word-selection flowchart is an image in the source and was reconstructed from the rules. STE does not regulate formatting, abbreviations, or units of measurement; use your publication specification or style guide for those. For prose style outside controlled language, see the writing-clearly-and-concisely and unslop skills; for code comments and pull-request text, see comment-guardrails and gh-communication.
