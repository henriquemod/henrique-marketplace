# Chapter 22: I Need to Change a Monster Method and I Can't Write Tests for It

## Core Idea
Monster methods (hundreds/thousands of lines you don't dare touch) are broken down safely by choosing extractions whose risk you can bound — via automated tools used exclusively, sensing variables, low-coupling-count extractions, and method objects — extracting small pieces to the current class first and expecting to redo some extractions.

## Frameworks Introduced
- **Tackling Monsters with Automated Refactoring Support**: When a tool can extract methods safely, you don't need tests to verify the extractions.
  - When to use: You have a refactoring tool with verified extract-method support.
  - How: Make a series of changes *solely with the tool* — no manual edits mixed in, not even statement reordering or expression splitting (no tool verifies reordering is safe). Goals of each extraction: (1) separate logic from awkward dependencies, (2) introduce seams that make it easier to get tests in place. After the tool-only pass, get tests in place, then do manual edits under test.
- **Introduce Sensing Variable**: Add a temporary instance variable (e.g., `public boolean nodeAdded`) set inside the code you're about to extract, so tests can confirm the code path survives the extraction.
  - When to use: Manual refactoring without a tool, when the effects you need to verify are only sensed indirectly.
  - How: (1) Add the variable to the class; set it at the point of interest. (2) Engineer test inputs that exercise that condition (positive and negative cases). (3) Extract the code; tests should still pass. (4) Keep sensing variables across a whole refactoring session (easy to redo extractions differently), then delete them and delete/refactor their tests at the end.
- **Extract What You Know**: Extract tiny chunks (2–5 lines, easily named) whose **coupling count** — number of values passing into and out of the extracted method — is small.
  - When to use: Manual refactoring; you want safe headway without full test coverage.
  - How: Find a small chunk; count variables in + out (instance-variable accesses don't count). Favor low counts; count 0 is safest — parameterless, no-return "command" methods. Check where each passed variable is declared to get the signature right (type-conversion errors are the key danger). If count > 0, consider a sensing variable. After extracting, write a few tests for the new method.
- **Gleaning Dependencies**: Write tests for the logic you must not break, then extract the code the tests do *not* cover.
  - When to use: Secondary, obvious-if-broken code (e.g., display calls) is tangled with critical logic (e.g., add/persist logic) you can't risk.
  - How: (1) Identify the critical behavior. (2) Pin it down with tests. (3) Extract the uncovered secondary code, confident the covered behavior is preserved. Not all behaviors are equal — protect the critical ones.
- **Break Out Method Object** (Ward Cunningham): Move the monster method into its own class whose sole job is doing that work.
  - When to use: Local variables would be perfect sensing variables, but turning them into instance variables of the original class would be confusing.
  - How: Create a class; monster method's parameters become constructor parameters; the body goes into a `run()`/`execute()` method. Now temporaries can legitimately become instance variables to sense through — and unlike sensing variables, these are production variables, so the tests you build can be kept.

## Key Concepts
- **Monster method**: A method so long and complex (hundreds–thousands of lines) that you don't feel comfortable touching it.
- **Bulleted method**: Nearly no indentation — a sequence of code chunks like a bulleted list; less intimidating, but chunks often share temporaries so they don't extract by copy/paste.
- **Snarled method**: Dominated by one large indented section (nested conditionals); if lining up the blocks gives you vertigo, it's a snarl.
- **Coupling count**: Number of values into plus out of a candidate extraction; the risk metric for tool-free extraction.
- **Sensing variable**: Temporary production-class variable used only to let tests observe an internal condition during refactoring.
- **Skeletonize Methods**: Extract a conditional's condition and body to *separate* methods, leaving only control structure and delegations — best when the control structure itself will need refactoring later.
- **Find Sequences**: Extract a conditional's condition and body *together* into one method — best when revealing an overarching sequence of operations will clarify the method. (Yes, this conflicts with skeletonizing; you alternate based on design insight. Bulleted methods lean toward sequences, snarled ones toward skeletonizing.)
- **Extract to the Current Class First**: Even when a chunk clearly belongs on another class (the tell: you want to name it after a variable it uses, e.g. `recalculateOrder` → `Order.recalculate`), extract locally with the awkward name first — it's undoable and less error-prone; move it later.

## Mental Models
- Squint at a long method: flat like a bulleted list, or a nested snarl? That shape picks your strategy (sequences vs skeletonizing).
- Treat coupling count as your risk gauge: 0-count extractions are free moves; use them to learn the method's structure before anything riskier.
- Think of names you're tempted to use as design hints — wanting a variable's name in the method name means the code wants to live on that variable's class.
- Expect extraction rework: undoing and re-extracting isn't waste, it's the price of the insight the first extraction bought you.

## Anti-patterns
- **Mixing manual edits into a tool-only refactoring pass**: Destroys the clean separation between changes known safe and changes that aren't.
- **Reordering statements to group code for extraction (untested, untooled)**: No tool verifies reordering safety; it's a classic bug source.
- **Extracting big chunks first**: It's never as easy or safe as it looks — the details make the code work, and big chunks miss details.
- **Extracting directly to another class**: Tempting but harder to undo; extract to the current class with an awkward name first.
- **Promoting locals to instance variables of the original class for sensing**: State shared only between the monster method and its extractions is confusing; break out a method object instead.
- **Common extraction mistakes to watch for**: forgetting to pass a variable (and accidentally shadowing/declaring it locally), naming an extracted method so it hides/overrides a base-class method, wrong parameters/returns/types.

## Code Examples
```java
public boolean nodeAdded = false;   // sensing variable
...
if (node.type() == TF_G || node.type() == TF_H ||
        (node.type() == TF_GLOT && node.isChild())) {
    paraList.add(node);
    nodeAdded = true;               // sense the path
}
```
```java
void testAddNodeOnBasicChild() {
    DOMBuilder builder = new DomBuilder();
    List children = new ArrayList();
    children.add(new XDOMNNode(XDOMNNode.TF_G));
    Builder.processNode(new XDOMNSnippet(), children);
    assertTrue(builder.nodeAdded);
}
```
- **What it demonstrates**: Introduce Sensing Variable — pin down that a code path still executes, extract the condition into `isBasicChild(node)`, tests still pass, then remove flag and test.

```java
// Skeletonize: condition and body to separate methods
if (orderNeedsRecalculation(order)) {
    recalculateOrder(order, rateCalculator);
}
// Find Sequences: condition and body together
recalculateOrder(order, rateCalculator);   // contains the if inside
```
- **What it demonstrates**: The two opposite extraction strategies for conditionals, chosen by whether you'll refactor control structure or expose a sequence.

## Worked Example
`CommoditySelectionPanel.update()` mixed filtering logic into a display class — hard to untangle, and testing via list-box state wouldn't improve the design. Using only an automated tool, Feathers extracts named pieces: `commoditiesAreReadyForUpdate()`, `clearDisplay()`, `updateCommodities()`, `singleBrokerCommodity(commodity)`, `displayCommodity(view)`. Structurally `update()` is still just an if-statement, but it now reads as a skeleton at a higher level, and the extractions are *seams*: Subclass and Override Method can sense through `displayCommodity`/`clearDisplay` to get tests in place. With tests, the logic methods (`update`, `updateCommodities`) can move to a new logic class while the display methods stay on the panel; hokey names get fixed as methods settle. Lesson: do coarse, safe, tool-verified work first; handle details after tests exist; methods that "don't fit" point at classes waiting to be extracted.

## Key Takeaways
1. With a refactoring tool: tool-only edits until tests are in place; without one: bound every move's risk yourself.
2. Extraction goals are always dependency separation and seam introduction, not beauty.
3. Sense indirect effects with temporary sensing variables; keep them through the session, delete after.
4. Prefer extractions with low coupling count; 0-count command methods are the safest way to learn a monster's structure.
5. Protect critical behavior with tests and glean the rest — behaviors are not all equal.
6. Extract small pieces, to the current class, with awkward names; progress sneaks up on you.
7. Be prepared to undo and redo extractions — the first cut buys insight, not a final structure.

## Connects To
- **Ch 6 (Sprout Method/Class)**: The avoidance techniques — use them when you can; this chapter is for when you must go in.
- **Ch 13 (Targeted Testing)**: Guidance on how much testing to do during a method extraction.
- **Ch 20 (This Class Is Too Big)**: Extracted methods that don't fit the class point to class extraction — Ch 20's territory.
- **Ch 23 (Not Breaking Anything)**: Preserve Signatures and Lean on the Compiler are the hand-tools backing these manual extractions.
- **Ch 25 catalog**: Subclass and Override Method (401), Break Out Method Object (330), Expose Static Method (345).
