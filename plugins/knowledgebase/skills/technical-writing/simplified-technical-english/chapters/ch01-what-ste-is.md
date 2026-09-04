# Chapter 1: What ASD-STE100 Is (General Introduction)

## Core Idea
Simplified Technical English (STE) is a controlled natural language and an international standard for technical documentation. It has exactly two parts: a set of 53 writing rules in 9 sections (grammar and style) and a controlled dictionary (which words you may use, with which meaning, as which part of speech). You always use the two together.

## Frameworks Introduced
- **Two-part standard**: Part 1 = writing rules, Part 2 = dictionary. A rule tells you *how* to build a sentence; the dictionary tells you *which* words may appear in it. Reading one without the other produces text that looks like STE and is not.
- **One word, one meaning, one part of speech**: Approved words were chosen because they are simple and easy to recognize. Where English has synonyms, STE keeps one: "start", never "begin", "commence", "initiate", or "originate". Where a word has many meanings, STE keeps one: "fall" means "move down by the force of gravity", never "decrease".
  - When to use: every time you reach for a word that has a near-synonym or a figurative sense.
  - How: look the word up; if it is lowercase in the dictionary, take the alternative; if uppercase, check that your meaning is the approved one.
- **Core vocabulary plus technical terms**: The dictionary is a core vocabulary of 875 approved words. On top of it you may use the noun terms and verb terms of your company, industry, or subject field. STE calls them **technical nouns** and **technical verbs** and gives rules (Section 1) for using them without breaking the language.
- **What STE deliberately does not regulate**: abbreviations, text formatting (typeface, numbering, lettering), and units of measurement. Those belong to your technical-publication specification or style guide. STE is meant to be used *with* such a guide, never alone.
- **Translation as a first-class goal**: Controlled words, meanings, and sentence constructions minimize variation between texts, which makes translation easier for humans, neural machine translation engines, and large language models.

## Key Concepts
- **Controlled natural language**: A subset of a natural language with restricted vocabulary and grammar, designed for unambiguous communication.
- **Approved word**: A word listed in UPPERCASE in the dictionary; usable only as its listed part of speech and meaning.
- **Technical noun (TN)**: A noun term that refers to a specified concept and is applicable to a subject field (for example "engine", "database").
- **Technical verb (TV)**: A verb term that refers to a specified concept or process in a subject field (for example "ream", "reboot").
- **Subject field**: Per ISO 1087:2019, a domain or area of knowledge with its own specialized vocabulary.
- **STEMG**: The ASD Simplified Technical English Maintenance Group, which develops, publishes, and maintains the standard.
- **Change form**: The feedback instrument for proposing a rule or dictionary change (rule or word, proposed change, purpose, suggested alternatives, examples, sender). Sent to stemg@asd-ste100.org.
- **Help**: A light-bulb symbol plus text attached to some rules and dictionary entries, giving extra guidance or restrictions.

## Mental Models
- Think of the dictionary as an **allowlist**, not a blocklist. The question is never "is this word forbidden?" but "is this word approved, or a technical term I can justify?"
- Think of STE as **pre-processing for translation**: every construction you remove is a construction a translator or a model cannot get wrong.
- Writing simple English is harder than writing English. STE assumes a high level of fluency; it is not a course for learning the language.
- Non-STE / STE example pairs show the rule. "Do not write / WRITE" pairs show a better choice between two sentences that may both be legal STE.

## Anti-patterns
- **Treating STE as a grammar textbook**: Linguistic and grammar topics are intentionally left to reference books (Swan's *Practical English Usage*, Chicago, Gregg, GPO style manual, Kirkman).
- **Using STE alone**: It regulates content expression only; formatting, abbreviations, and units come from other directives.
- **Reading dictionary alternatives as mandates**: The uppercase alternatives are suggestions. A different sentence construction with other approved words is often better.
- **Assuming rules apply to speech**: STE was developed for written documentation; its help for meetings and presentations is a side benefit.

## Worked Example
A writer wants to say a value "begins to fall when the pump starts".

1. "begins" is lowercase in the dictionary; the alternative is START. "fall" is uppercase but its approved meaning is movement by gravity, so it cannot mean "decrease". "starts" is approved.
2. Rewrite with the approved meaning: "When the pump starts, the pressure decreases."
3. Check the parts of speech: "decrease" is an approved verb; "pressure" is a technical noun (Section 1, category 7).

Result: one sentence, one topic, every word justified. Non-native readers and translation engines receive one possible reading.

## Key Takeaways
1. STE = 53 rules + a dictionary of 875 approved and 1,274 non-approved words with approved alternatives. Use them together.
2. Each approved word has one approved meaning and one part of speech; check both, not just the word.
3. Company and industry terms are legal as technical nouns and technical verbs, under the rules of Section 1.
4. STE does not cover formatting, abbreviations, or units. Pair it with a style guide.
5. American English spelling per Merriam-Webster is the baseline.
6. STE Issue 9 (2025-01-15) is released as a standard and aligns terminology with ISO 1087 and ISO 704. It is free from asd-ste100.org; redistribution requires permission.

## Connects To
- **Ch 2**: How the three word sources (approved words, technical nouns, technical verbs) are governed.
- **Ch 11**: How to read a dictionary entry, its columns, and its help categories.
- **Ch 10**: Writing practices that resolve cases the dictionary cannot settle by word-for-word replacement.
- **ISO 1087 / ISO 704**: Terminology-work standards STE Issue 9 harmonizes with.
