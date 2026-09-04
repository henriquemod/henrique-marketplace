# Chapter 6: Procedural Writing (Section 5, Rules 5.1 to 5.5)

## Core Idea
A procedure tells the reader how to do a task. Each sentence is at most 20 words, carries one instruction in the imperative, states any condition first, and keeps notes for information only. If the reader cannot complete the procedure with the notes removed, the notes are hiding instructions.

## Frameworks Introduced
- **Rule 5.1, 20 words per sentence**: Applies to work steps and to warnings and cautions. "Put preservation oil into the unit through the vent hole until the oil level is approximately 6 mm (0.24 inches) below the surface of the flange cover" (25 words) → "Put preservation oil into the unit through the vent hole. (10) Continue until the oil level is approximately 6 mm (0.24 in) below the surface of the flange cover. (16)". The two sentences stay in one step because the actions are simultaneous. Notes are exempt: 25 words.
- **Rule 5.2, one instruction per sentence, unless simultaneous**: "Set the TEST switch to the middle position and release the SHORT-CIRCUIT TEST switch" → two steps, because the actions are sequential. Simultaneous actions may share a sentence: "Hold the panel in its open position and install the fastener"; "Slowly extend the rod fully and make sure that it does not touch other parts"; "Cut and remove the wire"; "Remove and discard the seal". A step may hold more than one sentence when actions are simultaneous or when a result follows immediately: "Measure the leakage from the outlet port. The leakage must not be more than 0.5 cc/minute." Use as many steps as you need; show sequence with numbers or letters.
- **Rule 5.3, imperative form**: "Set the switch to ON." "Remove the four bolts." "Increase the pressure to 60 psi." Non-imperative phrasing ("The test can be continued") leaves the reader unsure whether the step matters, whether someone else did it, or whether someone else will. "must" before an imperative only for safety or an important condition: not "you must disconnect the hose" in a plain step, but "WARNING: IF YOU MUST CUT THE WIRE, ALWAYS USE A PROTECTIVE MASK."
- **Rule 5.4, condition first, then a comma, then the command**: "Set the switch to NORMAL when the light comes on" → "When the light comes on, set the switch to NORMAL". "Apply the primer when the surface is dry" → "When the surface is dry, apply the primer". The comma carries meaning: "If the CSD does not operate correctly, disconnect it from the gearbox" (correctly modifies operate) versus "If the CSD does not operate, correctly disconnect it from the gearbox" (correctly modifies disconnect).
- **Rule 5.5, notes give information only**: Notes are descriptive text (Section 6 rules), maximum 25 words per sentence, no imperative, no requirements, limits, tolerances, or results. "NOTE: The gyroscope will become stable after approximately 15 seconds." A note with an imperative is a mislabeled work step. A note that prevents damage or injury is a mislabeled safety instruction ("NOTE: When you connect the lines, do not bend them too much..." → "CAUTION: WHEN YOU CONNECT THE LINES, DO NOT BEND THEM TOO MUCH. ..."). A limit belongs in the step right after the action, not in a note.
  - **The notes test**: Read the procedure with every note removed. If the reader can still do it correctly, the notes are correct. If information is missing, move it out of the note into a new work step at the right place, and test again.
  - Notes appear in procedures; in descriptions only when an illustration or table needs one.

## Key Concepts
- **Work step**: One numbered or lettered unit of a procedure, normally one action.
- **Simultaneous actions**: Two actions the reader performs at the same time; the only case for two instructions in one sentence.
- **Condition**: The circumstance the reader must know before acting; always leads the sentence.
- **Note**: Information that helps but is not needed to perform the step; never an instruction or a limit.
- **Limit / tolerance / result**: Acceptance data for a step; written in the step, immediately after the action.

## Mental Models
- Count words like a budget: 20 for an instruction, 25 for a note or a description. Over budget means split, not compress.
- Sequence lives in the numbering, not in the sentence. "Then" inside a step is a sign of two steps.
- The reader executes each sentence as read. A condition after the command arrives too late.
- A note is optional by definition. Anything the reader must not skip is a step or a safety instruction.

## Anti-patterns
- **Compound steps** joined with "and" or "then" for sequential actions.
- **Passive or modal steps**: "can be continued", "is to be removed", "should be checked".
- **Command before condition**: "Apply the primer when the surface is dry."
- **Instructions, limits, or hazards in notes.**
- **Routine "you must"** outside safety and critical conditions.

## Worked Example
Source (one step plus a note):

"B. Measure the leakage from the outlet port.
NOTE: The leakage must not be more than 0.5 cc/minute."

The notes test fails: without the note, the reader does not know the acceptance limit. The limit is a result of the step, so it moves into the step:

"B. Measure the leakage from the outlet port. The leakage must not be more than 0.5 cc/minute."

Second source: "NOTE: Before closing the hatch, it is mandatory to ensure that no persons are in the crew rest compartment. When the hatch is closed, there is no airflow to the compartment and therefore there is a risk of suffocation." No imperative, yet it prevents death, so it is a safety instruction: "WARNING: BEFORE YOU CLOSE THE HATCH, MAKE SURE THAT NO PERSONS ARE IN THE CREW REST COMPARTMENT. WHEN THE HATCH IS CLOSED, THERE IS NO AIRFLOW TO THE COMPARTMENT AND THERE IS A RISK OF SUFFOCATION."

## Key Takeaways
1. 20 words per procedural sentence, warnings and cautions included; notes get 25.
2. One instruction per sentence; two only when the actions are simultaneous.
3. Imperative always; "must" only for safety or an important condition.
4. Condition, comma, command. Watch where the comma falls.
5. Notes inform; steps instruct; safety instructions protect. Sort every sentence into one of the three.
6. Run the notes test before releasing a procedure.

## Connects To
- **Ch 4**: Rule 3.6, passive to imperative; Rule 3.4, no modal passives.
- **Ch 5**: Rule 4.3, vertical lists for step sequences.
- **Ch 7**: Descriptive rules that govern the text inside notes.
- **Ch 8**: When a note is really a warning or caution.
- **Ch 9**: Section 8 word-count mechanics.
