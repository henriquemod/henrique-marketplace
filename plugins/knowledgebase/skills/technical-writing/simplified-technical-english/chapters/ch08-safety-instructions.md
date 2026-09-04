# Chapter 8: Safety Instructions (Section 7, Rules 7.1 to 7.3)

## Core Idea
A safety instruction has a fixed anatomy: a level-of-risk word (warning for injury or death, caution for damage to objects), then a clear command or condition, then the risk or possible result. It obeys the procedural limits, uses the imperative, and may repeat "DO NOT" per item.

## Frameworks Introduced
- **Definitions**: A **warning** tells the reader there is a risk of injury or death. A **caution** tells the reader there is a risk of damage to objects. These match aerospace and defense publication specifications; other domains may use "danger", "attention", "notice", or graphical symbols, provided the content still obeys Rules 7.1 to 7.3 (see ISO 45001:2018, ANSI Z535, ISO 3864). Safety instructions belong in procedures; in descriptions only as quoted text or when the text itself describes safety risks.
- **Rule 7.1, name the level of risk**: Do a risk analysis, then decide: risk of injury or death → warning; risk of damage to machines, tools, equipment → caution; both → warning. "CAUTION: EXTREME CLEANLINESS OF OXYGEN TUBES IS IMPERATIVE" is wrong twice: oxygen plus grease explodes, so the level is warning, and the sentence is abstract. STE: "WARNING: MAKE SURE THAT THE OXYGEN TUBES ARE FULLY CLEAN. OXYGEN AND GREASE MAKE AN EXPLOSIVE MIXTURE. AN EXPLOSION CAN CAUSE INJURY OR DEATH." The words "explosion", "injury", "death" tell the reader how serious it is.
- **Rule 7.2, open with a clear command or condition**: "WARNING: DO NOT SWALLOW THE SOLVENT. ALWAYS MAKE SURE THAT YOU KNOW THE SAFETY PRECAUTIONS AND FIRST AID INSTRUCTIONS FOR SOLVENTS. ..." When the reader must know a circumstance first, lead with it: "WARNING: WHILE YOU USE THE SPRAY PAINT, POINT THE SPRAY AWAY FROM YOUR FACE. ..."; "CAUTION: WHEN YOU ASSEMBLE THE UNIT, DO NOT LET THE PARTS FALL. ...".
- **Rule 7.3, explain the risk or possible result**: Tell the reader what happens if they do not obey. "SOLVENTS ARE POISONOUS AND CAN CAUSE INJURY OR DEATH." "THESE CLEANING AGENTS CAN CAUSE CORROSION." "IF THEY FALL, PERMANENT DAMAGE TO THE PARTS CAN OCCUR." A concrete, specified risk makes the person doing the task more careful.
- **Template**: `LEVEL: [condition,] command. Risk or result.` Every sentence at most 20 words (Rule 5.1). Uppercase in the standard's examples is formatting, which STE does not regulate.

## Key Concepts
- **Warning**: Risk of injury or death.
- **Caution**: Risk of damage to objects.
- **Risk analysis**: The assessment that decides the level word; done before writing.
- **Command or condition lead**: The instruction (or the circumstance plus instruction) that opens the safety text.
- **Explanation**: The sentence naming the hazard or consequence that justifies the instruction.

## Mental Models
- Level word first, because the reader decides how much attention to pay before reading the rest.
- If a hazard can hurt a person and break a machine, the person wins: warning.
- A safety instruction is a procedure step with a reason attached. It inherits every procedural rule.
- Abstract safety text ("cleanliness is imperative") is a policy, not an instruction. Rewrite as an action the reader can perform.

## Anti-patterns
- **Under-leveling**: a caution for a hazard that can injure.
- **Abstract statements** without a command ("Extreme care is required").
- **Reason before command**, or no reason at all.
- **Hazards buried in notes** (see Rule 5.5).
- **List items without their own "DO NOT"** (see Rule 4.3).

## Worked Example
Source: "NOTE: When you connect the lines, do not bend them too much. If you bend the lines too much, you can cause damage to them."

Diagnosis: it contains an imperative and prevents damage, so it is not a note. Risk analysis: damage to objects, no injury → caution. Anatomy check: command first ("do not bend them too much") with its condition ("when you connect the lines"), then the result. Rewritten:

"CAUTION: WHEN YOU CONNECT THE LINES, DO NOT BEND THEM TOO MUCH. IF YOU BEND THE LINES TOO MUCH, YOU CAN CAUSE DAMAGE TO THEM."

Both sentences are under 20 words; the condition leads; the result closes.

## Key Takeaways
1. Warning = injury or death; caution = damage; both = warning.
2. Do the risk analysis before choosing the word.
3. Order: level word, condition (if any), command, risk or result.
4. Twenty words per sentence; imperative; "DO NOT" per list item.
5. Concrete hazards and outcomes, named in plain approved words.
6. Other level words or symbols are allowed if the content keeps this anatomy.

## Connects To
- **Ch 6**: Rule 5.1 length, Rule 5.3 the "must" exception, Rule 5.5 notes versus safety instructions.
- **Ch 5**: Rule 4.3 safety vertical lists, Rule 4.4 connectors ("THIS PRECAUTION WILL PREVENT INJURY").
- **Ch 11**: Dictionary help category 3, words approved for safety instructions only (for example SWALLOW).
- **ISO 45001, ANSI Z535, ISO 3864**: External references for signal words and safety signs.
