# Patterns — ASD-STE100 Simplified Technical English, Issue 9

## Word Selection Procedure
**When to use**: Any word you are not certain is approved.
**How**: Look it up. UPPERCASE: check part of speech and approved meaning, then use. Lowercase: take an alternative with the same part of speech (word-for-word), else rebuild the sentence, else justify the word as a technical noun (22 categories) or technical verb (4 categories) in this context. Absent: English dictionary → best approved synonym → use or rebuild, or justify as a technical term.
**Trade-offs**: Slower than writing freely; the cost is paid once per term if you record decisions in the company glossary.

## Word-for-Word Replacement vs Different Construction
**When to use**: Every non-approved word.
**How**: Same part of speech and same meaning → swap ("acceptable" → "permitted"). Different part of speech ("visible" → "see"), meaningless result ("uncertain" → "cannot be sure"), or meaning drift ("just" → "immediately") → ask what the word means here and what the reader must do, then write that with approved words.
**Trade-offs**: Rebuilding often cascades into splitting sentences or moving content into a table.

## Passive to Active, Four Methods
**When to use**: Any sentence that answers "by whom or by what?", especially with "by" or an auxiliary plus participle.
**How**: (1) Put the agent first as subject. (2) Turn an infinitive into the main verb ("are used by the computer to calculate" → "The computer calculates"). (3) In procedures, use the imperative ("can be continued" → "Continue"). (4) Supply "you" (reader) or "we" (your organization).
**Trade-offs**: In descriptions with an unknown agent, keep the passive rather than invent an agent.

## Unpack a Long Multi-word Noun
**When to use**: Any noun string over three words that is not an official technical noun.
**How**: Read from the head noun backwards; insert "of", "on", "in", "for", or a "that" clause so each chunk is three words or fewer.
**Trade-offs**: Longer sentence, fewer misreadings.

## Introduce a Long Official Technical Noun
**When to use**: An approved term over three words from a parts catalog or drawing.
**How**: Write it in full at first occurrence. Then either add a parenthetical alias ("referred to as the 'safety connector pin'") or the official abbreviation, or hyphenate the units that belong together ("main-gear-door retraction-winch handle"). Never abbreviate or hyphenate three-word terms; never edit official hyphens.
**Trade-offs**: Abbreviation-dense procedures are shorter and harder to read; prefer aliases.

## Condition, Comma, Command
**When to use**: Any step that applies only under a circumstance.
**How**: "When the light comes on, set the switch to NORMAL." Check where the comma falls; an adverb next to it attaches to the nearest verb.
**Trade-offs**: None; the reader receives the condition before acting.

## Split or Keep the Step
**When to use**: A step with two actions.
**How**: Sequential actions → two steps with numbers or letters. Simultaneous actions ("Hold the panel open and install the fastener") → one sentence. Action plus immediate result or limit ("Measure the leakage. The leakage must not be more than 0.5 cc/minute.") → one step, two sentences.
**Trade-offs**: More steps, each unambiguous.

## Vertical List Construction
**When to use**: A sentence listing many items or actions.
**How**: Lead-in ending in a colon (counted as a period); one identifier per item (dash, bullet, letter, number); uppercase first letter; article before the item's subject noun; period only after full sentences and after the last item; no commas or semicolons; never mix procedural and descriptive items; flatten sub-lists; repeat "DO NOT" per safety item.
**Trade-offs**: Uses vertical space; each item must still read correctly after the lead-in.

## The Notes Test
**When to use**: Any procedure that contains notes.
**How**: Read the procedure with every note removed. If the reader can still do it correctly, the notes are correct. Otherwise move the missing information into a work step (limits and results go right after their action; hazards become warnings or cautions) and test again.
**Trade-offs**: Fewer notes, more steps; nothing critical is optional.

## Safety Instruction Template
**When to use**: Any step where a hazard can hurt a person or damage equipment.
**How**: Risk analysis → level word (injury or death → WARNING; damage → CAUTION; both → WARNING). Then `[condition,] command. Risk or result.` Each sentence 20 words or fewer, imperative, concrete hazard words ("explosion", "injury", "death", "corrosion").
**Trade-offs**: Longer than an abstract statement; actionable.

## Word Count Method
**When to use**: Checking the 20-word (procedural) or 25-word (descriptive, notes) limit.
**How**: Count one for each number, number plus unit, abbreviation, alphanumeric identifier, quoted text, title or heading, proper noun, hyphenated group, and parenthetical (then count the parenthetical as its own sentence). Do not count step or paragraph numbers. The colon of a vertical list ends the sentence; each item is a new sentence.
**Trade-offs**: The count is mechanical; over budget means split, not delete words.

## Key-Word Chaining
**When to use**: Writing or repairing a descriptive paragraph.
**How**: Reuse at least one noun or key phrase from the previous sentence or the topic sentence in every sentence, verbatim; add exactly one increment of new information per sentence; mark relations with approved connectors.
**Trade-offs**: Deliberate repetition, which readers of technical text prefer to variation.

## Topic-Sentence Paragraphing
**When to use**: Any description longer than a few sentences.
**How**: One topic per paragraph; first sentence states it and links back; at most six sentences; if the topic sentences read as an outline, the structure is right.
**Trade-offs**: More, shorter paragraphs.

## Consistent Wording for Repeated Steps
**When to use**: Procedures with recurring step types (remove, install, torque, lubricate).
**How**: Choose one sentence pattern per step type and one noun per item; reuse them unchanged throughout the document.
**Trade-offs**: Monotony by design; readers pattern-match and act faster.

## Un-verb a Noun, Un-noun a Verb
**When to use**: A technical noun used as a verb ("oil", "grease", "clamp", "wire") or an action written as a noun ("removal", "indication").
**How**: Noun → "Apply oil to", "Put clamps on", "Attach ... with wire". Nominalization → the approved verb ("Before you remove", "shows 450 ohms"). Unapproved verb → "Do a [noun] of" ("Do a check of the battery").
**Trade-offs**: A few more words; the action becomes explicit.

## Remove "-ing" Constructions
**When to use**: Any "-ing" word that is not part of a technical noun.
**How**: Progressive → simple tense ("When you are doing" → "When you do"). Participial chains → a lead-in plus numbered imperatives. Keep "-ing" only in titles ("Troubleshooting") and function modifiers ("welding torch").
**Trade-offs**: Sentences multiply; ambiguity disappears.
