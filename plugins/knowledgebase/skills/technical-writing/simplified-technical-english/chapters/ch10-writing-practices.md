# Chapter 10: Writing Practices (Section 9, Rules 9.1 to 9.4 and GR-1 to GR-8)

## Core Idea
When a word-for-word swap does not work, think about the meaning and rebuild the sentence. Use each approved word only in its restricted sense and part of speech, never fuse approved words into phrasal verbs, and write the same thing the same way every time. Eight general recommendations then catch the errors non-native and native writers make most.

## Frameworks Introduced
- **Rule 9.1, different sentence construction when word-for-word replacement fails**. Four reasons it fails:
  1. The alternative has another part of speech, so the grammar must change: "The oil level on the sight gauge must be visible" → "make sure that you can see the oil level on the sight gauge"; "Cycle the unit twice" → "Operate the unit for two cycles".
  2. The literal swap is meaningless: "the service life can be uncertain" is not "cannot be sure" or "cannot be known"; think about the meaning: "it is possible that the service life of this unit will be shorter than usual".
  3. The alternative changes the meaning: "Just apply very light pressure" → "Only apply", not "Immediately apply", although "immediately" is the listed alternative for "just".
  4. The word is not in the dictionary at all: "The incidence of water in fuel is dangerous" → "Water in fuel is dangerous".
  - Method: ask "what does this word mean here?" and "what action must the reader do?"; check an English dictionary; then write the action and its result. "Lift the seat so that it clears the track locks" → "Lift the seat until it is away from the track locks", never "cleans". Often several changes cascade: split sentences, drop redundant information, move an instruction into a table heading, ask the engineer. The goal is that readers immediately understand each sentence.
- **Rule 9.2, use each approved word correctly**, that is, in its approved meaning and part of speech:
  - Restricted meanings: "wear" = damage by friction, so "Wear protective clothing" → "Use (or put on) protective clothing"; "extend" = increase in dimension or range, so "This regulation extends to all units" → "is applicable to all units"; "goes down" is physical movement of an indicator, so pressure "decreases"; "went through 500 °C" → "the temperature of the probe increased to more than 500 °C"; "see" is with the eyes, so "to see if the connection is tight" → "to make sure that"; "turn" is around an axis, so "The indicator turns green" → "The color of the indicator changes to green"; "above"/"below" are positions, so limits use "more than"/"less than".
  - Part of speech: "work" is a noun ("When you do work with cleaning agents"); "help" is a verb only ("with the aid of a second person"); "damage" is a noun only ("Be careful not to cause damage to the sleeve"). A few words carry two approved roles and meanings, distinguished by position: "flush" (verb: remove with a flow of liquid; adjective: level with an adjacent surface).
- **Rule 9.3, no phrasal verbs**: Approved words may not combine into a phrase with a new meaning. "put out the fire" → "extinguish the fire"; "give off poisonous fumes" → "release poisonous fumes". Phrasal verbs are rarely listed as non-approved; you must catch them yourself. Only a few are approved, with restricted meanings ("put on", "come on").
- **Rule 9.4, consistent style**: The same type of work step gets the same wording every time; the same item gets the same noun. Not "main body" / "body" / "body assembly", not "Lubricate the two bolts (10) with oil" in one step and "Apply a small quantity of oil to the threads of the four bolts (12)" in another, not "Torque-tighten" and "Torque". Readers recognize the pattern and act; variation costs time and causes errors.
- **General recommendations (not rules)**:
  - **GR-1 "that"**: Keep the conjunction after "make sure", "show", "recommend": "Make sure that the valve is open"; "The gauge shows that the reservoir is full". It marks the clause boundary and most languages cannot omit its equivalent.
  - **GR-2 "with"**: Three approved senses (association, help or sharing, means). "Install the panel with the green fasteners" has three readings. "Lift the aircraft at the maximum takeoff weight with passengers" → "(passenger weight included)". Put conditions first: "When you supply hydraulic pressure, make sure that the lever does not touch the stop (1)". Keep the primary action verb: "Use tool TS9867 to seal the opening" → "Seal the opening with tool TS9867".
  - **GR-3 pronouns**: Only dictionary pronouns (no "he", "she"). If "they" could point to two nouns, repeat the noun: "the pins can become damaged".
  - **GR-4 "this"**: Restate the referent when "this" is ambiguous: "Make sure that the cover is not locked. If the cover is locked, this can cause damage to the probe."
  - **GR-5 false friends**: "dispositions" (Italian disposizioni, Spanish disposición) is not "instructions".
  - **GR-6 Latin abbreviations**: Not "e.g.", "i.e.", "etc."; write "for example", "that is", or rewrite ("They can be blue, green, red, or other colors").
  - **GR-7 inclusive language**: Gender-neutral only; "he", "she", "man", "woman" not permitted unless the context requires them (medical text).
  - **GR-8 possessive**: "'s" is permitted ("manufacturer's instructions") but hard for many readers; use it only when sure, per your style guide.

## Key Concepts
- **Word-for-word replacement**: Same part of speech, same meaning, drop-in swap.
- **Different sentence construction**: Rewriting around the meaning with approved words.
- **Restricted meaning**: The single approved sense of a word that has more senses in standard English.
- **Phrasal verb**: Verb plus preposition(s) with a meaning not derivable from the parts; not permitted.
- **Consistent style**: Identical wording for identical actions and identical names for identical items.
- **False friend**: A word that resembles one in the writer's language but means something else.

## Mental Models
- The dictionary alternative is a hint about meaning, not a search-and-replace target.
- Before replacing a word, name the action and the result in your own words; then find approved words for those.
- An approved word carries exactly one sense; if your sentence needs another sense, you need another word.
- Repetition is a feature: readers of procedures pattern-match, they do not read.

## Anti-patterns
- **Mechanical substitution** that yields non-English ("cannot be sure").
- **Meaning drift** through the listed alternative ("immediately" for "just").
- **Standard-English senses** of approved words: "wear", "see", "turn", "extend", "above".
- **Phrasal verbs** built from approved parts.
- **Stylistic variation** in step wording or item names.
- **Dropped "that"**, ambiguous "with", "this", "they"; "e.g."; gendered pronouns.

## Worked Example
Source: "If cracks are detected during this procedure, the operator must perform the repair within a certain number of flight hours depending on crack length. Refer to following table:" (24 words, passive, no imperative, missing articles, five non-approved words).

Pass 1 (swaps only): "perform" → "do", "within" → "in", "certain" → "some", "detect" → "find", add articles: "If cracks are found during this procedure, the operator must do the repair in some flight hours depending on the crack length. Refer to the following table:" Still passive, still not imperative, "depending" has no drop-in alternative, and the sentence is poor English.

Pass 2 (constructions): "If you find cracks ...", "Refer to the table that follows:", "do the repair", "the number of flight hours that are applicable to the crack length": 23 words, still over the limit, and the table repeats the information.

Pass 3 (move the instruction into the table): "If you find cracks, refer to the table that follows:" with column headings "If the crack is of this length" and "Do the repair before". Every sentence is short, imperative, and non-redundant.

## Key Takeaways
1. When the swap fails, rebuild from the meaning; ask what the word means here and what the reader must do.
2. Approved words have one sense and one role; check both before using.
3. No phrasal verbs; find the single approved verb.
4. Same action, same words; same item, same name; every time.
5. Keep "that"; disambiguate "with", "this", "they"; drop Latin abbreviations and gendered words.

## Connects To
- **Ch 2**: Rules 1.2 and 1.3 on part of speech and approved meaning.
- **Ch 4**: Rule 3.6 passive conversions used in the crack-table rewrite.
- **Ch 11**: Reading restricted meanings and help notes in the dictionary.
- **Ch 12**: Frequent swaps that do and do not work word for word.
