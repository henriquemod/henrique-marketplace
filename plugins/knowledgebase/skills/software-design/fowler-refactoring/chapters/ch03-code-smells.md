# Chapter 3: Bad Smells in Code

*(with Kent Beck)*

## Core Idea
Smells are heuristic triggers that tell you *when* to refactor, not rules that tell you when you *must*. As Grandma Beck put it: "if it stinks, change it" — no metric set beats well-informed human intuition, so use smells as prompts to investigate, then consult the catalog for the fix.

## Frameworks Introduced
- **The Smell Catalog**: a lookup table from symptom to remedy. When code feels wrong, identify the closest-matching smell, then apply the refactorings it points to. The chapter deliberately refuses to give exact thresholds ("how many lines is too many") — you develop that judgment; the catalog only guarantees you a direction.

## Key Concepts
- **Mysterious Name**: you have to puzzle out what a function, variable, or class does → Change Function Declaration, Rename Variable, Rename Field. If you can't find a good name, that usually signals a deeper design problem worth fixing.
- **Duplicated Code**: same code structure in more than one place; every read and every change must be done N times → Extract Function (same class); Slide Statements first when copies are similar-but-not-identical; Pull Up Method when duplicates sit in sibling subclasses.
- **Long Function**: the longer a function, the harder to understand. Heuristic: whenever you feel the need to comment, extract a function instead and name it after intent — even for one line. What matters is semantic distance between "what" and "how", not raw length → Extract Function (99% of cases); Replace Temp with Query to clear blocking temps; Introduce Parameter Object / Preserve Whole Object for parameter clutter; Replace Function with Command as heavy artillery; Decompose Conditional for conditionals; Replace Conditional with Polymorphism for repeated switches; Split Loop when a loop does two jobs.
- **Long Parameter List**: confusing signatures born of avoiding globals → Replace Parameter with Query (derivable params), Preserve Whole Object, Introduce Parameter Object, Remove Flag Argument, Combine Functions into Class when several functions share the same values.
- **Global Data**: data modifiable from anywhere with no way to trace who changed it — "spooky action at a distance". Includes globals, class variables, singletons. Paracelsus's maxim: the dose makes the poison → Encapsulate Variable first, then shrink scope into a class or module.
- **Mutable Data**: updates in one place break unseen expectations elsewhere → Encapsulate Variable; Split Variable when one variable holds different things; Slide Statements + Extract Function to isolate side-effect-free logic; Separate Query from Modifier for APIs; Remove Setting Method early; Replace Derived Variable with Query for computable data; Combine Functions into Class/Transform to limit updating code; Change Reference to Value for structured data.
- **Divergent Change**: one module changes in different ways for different reasons ("these three functions for a new database, those four for a new financial instrument") — contexts are tangled → Split Phase if they form a sequence; Move Function into separate modules; Extract Function to untangle mixed processing first; Extract Class to formalize the split.
- **Shotgun Surgery**: the inverse — one change forces many small edits across many classes, easy to miss one → Move Function and Move Field to gather the changes; Combine Functions into Class / into Transform; Split Phase; and don't fear Inline Function / Inline Class to first pile logic together (accepting a temporary Long Function or Large Class), then re-extract sensibly.
- **Feature Envy**: a function talks to another module's data more than its own (the classic: half a dozen getters on someone else's object) → Move Function to put it with the data; Extract Function first if only part of it is envious. When data spans modules: put the function with the module holding most of the data. Legitimate exceptions: Strategy, Visitor, Self Delegation — they trade indirection for isolating behavior that varies.
- **Data Clumps**: the same three or four data items travel together as fields and parameters → Extract Class on the fields, then Introduce Parameter Object / Preserve Whole Object on signatures. Test: delete one item — do the rest still make sense? If not, an object is begging to be born. Prefer a class over a bare record: it attracts behavior (via Feature Envy hunting) and removes duplication.
- **Primitive Obsession**: money as plain numbers, phone numbers as strings ("stringly typed"), ranges as paired comparisons → Replace Primitive with Object; Replace Type Code with Subclasses + Replace Conditional with Polymorphism when the primitive is a type code driving conditionals; Extract Class / Introduce Parameter Object for primitive clumps.
- **Repeated Switches**: the same switch/case or if/else cascade in multiple places, so adding a clause means hunting every copy. (Note: a *single* switch is fine — the 2nd edition narrowed the 1st edition's "switch statements" smell) → Replace Conditional with Polymorphism.
- **Loops**: as dated as bell-bottoms now that first-class functions are everywhere; pipelines show what's included and what's done with it → Replace Loop with Pipeline (filter, map, etc.).
- **Lazy Element**: structure that doesn't pay its way — a function whose body reads like its name, a class that's one simple function, an element that never grew into its ambitions → Inline Function, Inline Class, Collapse Hierarchy.
- **Speculative Generality**: hooks and special cases for "someday" needs that never come; often spotted when the only callers are tests → Collapse Hierarchy (do-little abstract classes), Inline Function/Class (needless delegation), Change Function Declaration (unused parameters), delete the tests and Remove Dead Code.
- **Temporary Field**: a field set only in certain circumstances, baffling readers who expect objects to need all their fields → Extract Class to house the orphans, Move Function for the related code, Introduce Special Case to replace conditional checks for "field not valid".
- **Message Chains**: client asks an object for an object for an object (`getThis().getThat().getOther()`), coupling the client to the navigation structure → Hide Delegate (anywhere along the chain, but beware creating Middle Men); often better: Extract Function on the code using the result, then Move Function down the chain.
- **Middle Man**: half a class's methods just delegate to another class — encapsulation gone too far → Remove Middle Man; Inline Function for the few do-nothing delegators; Replace Superclass/Subclass with Delegate when real behavior exists.
- **Insider Trading**: modules whispering at the coffee machine — trading too much data off the record, raising coupling → Move Function / Move Field to cut the chatter; a third module or Hide Delegate for shared interests; Replace Subclass/Superclass with Delegate when inheritance breeds collusion (subclasses always know more about parents than parents would like).
- **Large Class**: too many fields (duplication won't be far behind) or too much code → Extract Class on cohesive field groups (common prefixes/suffixes are a hint — `depositAmount`/`depositCurrency`); Extract Superclass or Replace Type Code with Subclasses when inheritance fits; deduplicate internally (five 100-line methods → five 10-line methods plus shared extracts); let clients' usage subsets suggest the split.
- **Alternative Classes with Different Interfaces**: classes that ought to be substitutable but have mismatched interfaces → Change Function Declaration to align signatures, Move Function until protocols match, Extract Superclass if that leaves duplication.
- **Data Class**: fields plus getters/setters and nothing else — a dumb data holder manipulated in far too much detail by others → Encapsulate Record (immediately, if fields are public), Remove Setting Method for unchangeable fields, Move Function (or Extract Function then move) to bring behavior home. Exception: immutable result records (e.g., the intermediate structure from Split Phase) are fine and need no encapsulation.
- **Refused Bequest**: subclasses inherit gifts they don't use. Traditional fix: sibling class + Push Down Method / Push Down Field so the parent holds only what's common — but nine times out of ten the smell is too faint to bother. It stinks strongly only when the subclass reuses implementation but *refuses the interface* → then Replace Subclass with Delegate or Replace Superclass with Delegate, not hierarchy surgery.
- **Comments**: not a bad smell themselves — a sweet smell, in fact — but frequently applied as deodorant over bad code → Extract Function for "what this block does" comments, Change Function Declaration (rename) if extraction wasn't enough, Introduce Assertion for state rules. Good comments remain: why you did something, and flagging uncertainty.

## Mental Models
- **Smell, don't measure**: no metric suite beats trained intuition; smells give you a vocabulary and a direction, you supply the judgment on thresholds.
- **The comment-to-function reflex**: the urge to write a comment is a compile-time smell detector — extract and name instead; the comment usually becomes superfluous.
- **Put together what changes together**: the unifying rule behind Divergent Change, Shotgun Surgery, Feature Envy, and Insider Trading. Data and the behavior referencing it usually change together; when they don't, move the behavior.
- **Bigger before smaller**: it's fine to Inline into a temporarily Large Class or Long Function as an intermediate step, then re-extract along better lines.

## Anti-patterns
- **Treating smells as hard rules**: a smell is a prompt to look, not a mandate to change. Refused Bequest usually isn't worth fixing; a single switch is fine; message chains merit "calm and considered moderation".
- **Deodorant comments**: commenting over bad code instead of refactoring it away.
- **Metric worship**: expecting exact line/field counts to decide for you.
- **Fear of renaming**: "not worth the trouble" — a good name saves future hours of head-scratching, and failed naming reveals design flaws.
- **Dogmatic anti-conditional zeal**: replacing *all* conditionals with polymorphism; the target is *repeated* switches.
- **Keeping "someday" hooks**: unused flexibility just gets in the way — delete it.

## Reference Tables

| Smell | Tell (how you spot it) | Primary fixes |
|---|---|---|
| Mysterious Name | You puzzle over what a name means | Change Function Declaration, Rename Variable, Rename Field |
| Duplicated Code | Same structure in 2+ places; edits must be repeated | Extract Function, Slide Statements, Pull Up Method |
| Long Function | Body needs comments to follow; many temps/params | Extract Function, Replace Temp with Query, Introduce Parameter Object, Preserve Whole Object, Replace Function with Command, Decompose Conditional, Split Loop |
| Long Parameter List | Confusing signatures; flag arguments | Replace Parameter with Query, Preserve Whole Object, Introduce Parameter Object, Remove Flag Argument, Combine Functions into Class |
| Global Data | Variable modifiable from anywhere; globals, class vars, singletons | Encapsulate Variable, then shrink scope to class/module |
| Mutable Data | Update here, mysterious failure there | Encapsulate Variable, Split Variable, Separate Query from Modifier, Remove Setting Method, Replace Derived Variable with Query, Combine Functions into Class/Transform, Change Reference to Value |
| Divergent Change | One module edited in different ways for different reasons | Split Phase, Move Function, Extract Function, Extract Class |
| Shotgun Surgery | One change scatters small edits across many classes | Move Function, Move Field, Combine Functions into Class/Transform, Split Phase, Inline Function/Class then re-extract |
| Feature Envy | Function uses another module's data more than its own | Move Function (Extract Function first if partial) |
| Data Clumps | Same 3–4 items recur as fields and parameters | Extract Class, Introduce Parameter Object, Preserve Whole Object |
| Primitive Obsession | Money as number, phone as string, type codes | Replace Primitive with Object, Replace Type Code with Subclasses, Replace Conditional with Polymorphism, Extract Class |
| Repeated Switches | Same switch/if-else cascade in multiple places | Replace Conditional with Polymorphism |
| Loops | Explicit loop where a pipeline would show intent | Replace Loop with Pipeline |
| Lazy Element | Structure that no longer (or never did) pay its way | Inline Function, Inline Class, Collapse Hierarchy |
| Speculative Generality | "We'll need it someday" hooks; only callers are tests | Collapse Hierarchy, Inline Function/Class, Change Function Declaration, Remove Dead Code |
| Temporary Field | Field set only in some circumstances | Extract Class, Move Function, Introduce Special Case |
| Message Chains | a.getB().getC().getD() — client coupled to structure | Hide Delegate; or Extract Function + Move Function |
| Middle Man | Half a class's methods only delegate | Remove Middle Man, Inline Function, Replace Superclass/Subclass with Delegate |
| Insider Trading | Modules trading data privately; colluding subclasses | Move Function, Move Field, Hide Delegate, Replace Subclass/Superclass with Delegate |
| Large Class | Too many fields; too much code; duplication nearby | Extract Class, Extract Superclass, Replace Type Code with Subclasses |
| Alternative Classes with Different Interfaces | Substitutable classes, mismatched protocols | Change Function Declaration, Move Function, Extract Superclass |
| Data Class | Getters/setters and nothing else; others manipulate it in detail | Encapsulate Record, Remove Setting Method, Move Function, Extract Function |
| Refused Bequest | Subclass ignores inherited members; worse: refuses interface | Push Down Method/Field; Replace Subclass/Superclass with Delegate (interface refusal) |
| Comments | Thick comments explaining what bad code does | Extract Function, Change Function Declaration, Introduce Assertion |

## Worked Example
**Feature Envy → Move Function.** You find `calculateCharge()` in module `Billing` calling six getters on a `Site` object and barely touching anything in `Billing`. Spot-it: count where the function's attention goes — data access outside its home module dominates. Fix-it: the function wants to live with the data, so Move Function into `Site`. If only the middle third of `calculateCharge` is envious, Extract Function on that fragment first, then move just the extract. If the function pulls data from *several* modules, place it with the module owning most of the data — and remember the sanctioned exceptions (Strategy, Visitor) when you deliberately want behavior variation isolated at the cost of indirection.

**Duplicated Code → unify.** The same tax-rounding expression appears in two methods of one class. Extract Function, call it from both. A near-duplicate variant (same logic, interleaved with different statements) isn't extractable yet — Slide Statements to herd the similar lines together, then extract. When the copies live in two subclasses of a common parent, extract in each and Pull Up Method into the parent. The payoff compounds: every future read is one careful read instead of a diff-by-eye, and every change lands once.

## Key Takeaways
1. Use smells as triggers to investigate, never as mandates — human judgment sets the thresholds.
2. When you want to write a comment, extract a well-named function instead; name by intent, not mechanism.
3. Put things that change together in the same place — this one rule resolves Divergent Change, Shotgun Surgery, Feature Envy, and Insider Trading.
4. Encapsulate Variable is the universal first move against both Global Data and Mutable Data.
5. Fight repeated switches with polymorphism; leave lone switches alone.
6. Delete speculative structure — unused flexibility (and code only tests call) is pure cost.
7. Some smells are usually not worth fixing (Refused Bequest, mild Message Chains); intensity matters more than presence.

## Connects To
- Chapter 2 (Principles): smells answer the "when to refactor" question that principles leave open.
- Chapter 6+ (the Catalog): every fix named here is a catalog entry — this chapter is the index into it.
- Extract Function and Move Function recur as the workhorse fixes across nearly all smells.
- Split Phase's intermediate data structure is the blessed exception to the Data Class smell.
- The Rule of Three (Ch. 2) calibrates how aggressively to chase Duplicated Code.
