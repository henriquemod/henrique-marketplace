# Chapter 21: I'm Changing the Same Code All Over the Place

## Core Idea
Zealously removing duplication in small mechanical steps doesn't just shrink code — it makes designs *emerge*: abstractions like "field" and "command body" surface on their own, and the result is orthogonal code where each behavior has exactly one place to change.

## Frameworks Introduced
- **Zealous Duplication Removal**: Remove even tiny pieces of duplication, in small steps, running tests after each refactoring.
  - When to use: You keep making the same change in many places, or two classes/methods look "roughly the same."
  - How: (1) Get tests in place first. (2) Start with the smallest duplications — extracting tiny pieces makes larger areas of duplication visible. (3) When two methods look roughly the same, extract the differences into other methods; often the originals become exactly identical and one can be removed or pulled up to a superclass. (4) Pull up common data and methods; use abstract methods (e.g., `getCommandChar()`) for the values that differ per subclass. (5) Keep going until only true differences remain in subclasses.
- **Deciding Where to Start**: Different starting points yield different groupings (`aa(); b(); a(); bb();` vs `a(); ab(); ab(); b();`) — structurally it barely matters; these aren't final decisions.
  - When to use: You see several possible ways to chunk the duplication.
  - How: Pick the grouping you can *name* best in context; and prefer starting small — tiny extractions clarify the big picture.
- **Orthogonality (the knob metaphor)**: Independence — exactly one place to go to change each behavior.
  - When to use: As the goal-test for whether duplication removal was worth it.
  - How: Picture the app as a box with knobs. Ask "if requirement X changed (e.g., field terminator becomes `0x01`), how many places would I edit?" One place = one knob = orthogonal. Duplication means multiple knobs per behavior.
- **Open/Closed Principle** (Bertrand Meyer): Code should be open for extension but closed to modification.
  - When to use: Evaluating a design after refactoring — play out change scenarios.
  - How: Check that new features (new command type, new body format) can be added by subclassing/overriding with few or no edits to existing methods. Duplication removal naturally moves code toward this principle.

## Key Concepts
- **Duplication removal as design distillation**: Refactoring away duplication isn't designing — it's "noticing what was there and moving the code closer to its essence."
- **Emergent design**: Knobs (extension points) you never planned appear naturally as duplication is squeezed out.
- **Extract the differences**: When two methods are roughly alike, extract what differs (e.g., `writeBody`) so the remainders become identical and can be unified.
- **Abstract getter for differing constants**: Replace a per-class constant that varies (`commandChar`) with an abstract method each subclass overrides.
- **Pull up**: Move now-identical methods/data into a common superclass (here, `Command`).
- **Generalize with a collection**: Replace per-field code with a `fields` list populated in constructors, letting one loop handle body size and body writing for every command.
- **Consistent naming**: Rename `AddEmployeeCmd` → `AddEmployeeCommand`; consistent names mean fewer wrong guesses. Avoid abbreviations — a team using `Mgr`/`Mngr` inconsistently had to look names up over half the time.
- **Thin subclasses are fine**: After removal, subclasses may be near-empty shells (constructor + one override); that doesn't hurt anything — keeping them avoids forcing all client code to change.

## Mental Models
- Think of your application as a big box with knobs: one knob per behavior means change is easy; duplication means several knobs must be turned together for one behavior.
- Use "can I name it?" to choose between equally valid extraction groupings — the grouping with the better contextual name wins.
- Treat duplication removal as archaeology, not architecture: concepts like "field" and "body" were already in the code; extraction just names them.
- When judging whether refactoring paid off, replay concrete change scenarios (add a command, change a terminator, nest commands) against both the old and new structure.

## Anti-patterns
- **Copy/paste to create the next variant**: Adds more duplication and is error-prone — you can mess up variable substitutions.
- **Over-thinking the end state up front**: Stepping back to plan the final class structure before starting; instead remove small pieces and let the larger structure reveal itself.
- **Forcing clients to change to make classes "cleaner"**: Replacing the two thin subclasses with static `Command.send(...)` methods would touch every construction site for no real gain.
- **Inconsistent abbreviations in names**: `XXXXMgr` vs `XXXXMngr` — makes every use of a class a lookup.

## Code Examples
```java
// After extracting differences, both write methods became identical and moved up:
public void write(OutputStream outputStream) throws Exception {
    outputStream.write(header);
    outputStream.write(getSize());
    outputStream.write(commandChar);
    writeBody(outputstream);          // the extracted difference, abstract in Command
    outputStream.write(footer);
}
```
- **What it demonstrates**: Extract the differences (`writeBody`) so roughly-similar methods become exactly the same, then pull up.

```java
// The payoff — a new command format needs only a subclass, nothing else changes:
public class AggregateCommand extends Command {
    private List commands = new ArrayList();
    protected char [] getCommandChar() { return new char [] { 0x03 }; }
    public void appendCommand(Command newCommand) { commands.add(newCommand); }
    protected void writeBody(OutputStream out) {
        out.write(commands.getSize());
        for(Iterator it = commands.iterator(); it.hasNext(); ) {
            Command innerCommand = (Command)it.next();
            innerCommand.write(out);
        }
    }
}
```
- **What it demonstrates**: Open/Closed in action — nested commands added purely by extension because duplication was gone.

## Worked Example
`AddEmployeeCmd` and `LoginCommand` both wrote a binary protocol (header, size, command char, null-terminated string fields, footer) with fully duplicated logic. The removal sequence:
1. **Smallest first**: extract `writeField(stream, field)` for the repeated string-write + `0x00` pair in `LoginCommand`.
2. Introduce superclass `Command`; pull `writeField` up; reuse it in `AddEmployeeCmd`.
3. Both `write` methods now have the same *shape*; extract the differing middle into per-class `writeBody`; the `write` methods become identical.
4. Pull up shared constants (`header`, `footer`, `SIZE_LENGTH`, `CMD_BYTE_LENGTH`); replace the differing `commandChar` with abstract `getCommandChar()`; pull `write` up.
5. In `getSize`, extract the differing part as `getBodySize()`; pull `getSize` up. Extract `getFieldSize(field)` to kill the small `length + 1` duplication.
6. Generalize: declare a `fields` list in `Command`, have constructors add their strings to it; now one loop implements `getBodySize` and `writeBody` for everyone — pull both up and make internals private.
End state: `Command` holds all behavior; each subclass is just a constructor plus `getCommandChar()`. Tests run after every step. Verdict via scenarios: adding a command is now a tiny subclass; changing the field terminator is a one-method edit; nesting commands is a `writeBody` override.

## Key Takeaways
1. Get tests in place before duplication removal, and run them after each small step.
2. Start with tiny duplications — removing them exposes the larger ones.
3. When two methods look roughly the same, extract the differences until they're exactly the same, then unify.
4. Don't agonize over which grouping to extract first; pick the one you can name best — groupings are reversible.
5. Duplication removal produces orthogonality: one knob per behavior, so changes are fast and localized.
6. Designs emerge from zealous duplication removal — you discover extension points instead of planning them.
7. Use consistent, unabbreviated names; rename for consistency as a finishing step.

## Connects To
- **Ch 8 (How Do I Add a Feature?)**: Programming by Difference — add features by subclassing, then integrate by removing duplication, exactly the cycle shown here.
- **Ch 20 (This Class Is Too Big)**: The complementary problem — this chapter merges scattered sameness; Ch 20 splits overgrown classes.
- **Ch 22 (Monster Method)**: Small named extractions there serve the same "notice what's already in the code" purpose.
- **Open/Closed Principle (Meyer)**: Duplication-free code naturally supports extension without modification.
- **DRY (Pragmatic Programmer)**: Same principle; Feathers adds the emergent-design and orthogonality payoff argument.
