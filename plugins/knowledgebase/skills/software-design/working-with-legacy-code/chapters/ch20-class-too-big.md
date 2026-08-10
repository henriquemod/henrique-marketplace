# Chapter 20: This Class Is Too Big and I Don't Want It to Get Any Bigger

## Core Idea
Big classes breed confusion, scheduling collisions, and untestability; hold the line with Sprout Class/Sprout Method, learn to *see* the responsibilities already in the class using seven heuristics, and then extract classes incrementally — as-needed, not in a binge — applying SRP first at the implementation level.

## Frameworks Introduced
- **Single-Responsibility Principle (SRP)**: "Every class should have a single responsibility: It should have a single purpose in the system, and there should be only one reason to change it."
  - When to use: Judging whether a class needs breaking down and what the extracted classes should be.
  - How: Distinguish two violation levels. *Interface level*: the class's interface looks responsible for many things. *Implementation level*: the class actually does all that work itself rather than delegating. Fix implementation-level first (extract classes and delegate — the class becomes a facade); fixing the interface level means letting clients use the delegate classes directly, which requires changing and testing client code.
- **Interface Segregation Principle (ISP)**: When a class is large, rarely do all clients use all methods; create an interface per client grouping and have the big class implement them.
  - When to use: Whittling down a big class's interface after implementation-level SRP.
  - How: (1) Find method groupings that particular clients use. (2) Extract an interface per grouping (e.g., `JobController` for clients that only run `ScheduledJob`s). (3) Clients see the class only through their interface — hides information, cuts dependency and recompilation. (4) Later, flip the dependency: move code into a new class (`StandardJobController`) that *uses* the original class, removing those methods from the big class entirely.
- **Seven heuristics for Seeing Responsibilities**:
  1. **Group Methods**: Write down all method names with access types; find ones that seem to go together. Also a team exercise — poster boards of method names that members mark up over time.
  2. **Look at Hidden Methods**: Many private/protected methods indicate "another class in the class dying to get out." The urge to test a private method means it belongs public on another class.
  3. **Look for Decisions That Can Change**: Hunt already-made decisions (which database, which API) hard-coded in the class; extract intention-revealing methods around them — you may fully encapsulate a resource and break low-level dependencies.
  4. **Look for Internal Relationships**: Do some instance variables get used by only some methods? Draw a feature sketch to expose the lumps.
  5. **Look for the Primary Responsibility**: Describe the class's responsibility in a single sentence; extra clauses ("and this, and that") mark responsibilities to factor out.
  6. **When All Else Fails, Do Some Scratch Refactoring** (212): An artificial exercise — what you see when you scratch isn't necessarily what you'll end up with.
  7. **Focus on the Current Work**: The change you're making right now may itself reveal one responsibility worth extracting and substituting — don't be overwhelmed by every responsibility you can name.
- **Feature sketch**: A drawn map of a class's internals.
  - When to use: Heuristic #4 — finding variable/method clusters and candidate extractions.
  - How: (1) Circle each instance variable. (2) Circle each method (skip constructors). (3) Draw a line from each method to every variable and method it accesses or modifies. (4) Look for clusters joined by few lines — internal pinch points (180). (5) Circle groups of features to explore extractions: the lines you cross define the new class's interface; try to name each group. Arrows point *toward what is used* (the reverse of effect sketches (155), which point toward what is impacted). Disposable: draw with a partner in ~10 minutes, then throw away.
- **Safe Extract Class without tests (7 steps)**: A conservative manual procedure when the class can't be tested first.
  - When to use: You can't get tests around the affected methods but must still break up the class.
  - How: (1) Identify the responsibility to separate. (2) Move any instance variables that go with it to a separate part of the class declaration. (3) For whole methods to move, extract each body into a new method named old-name + a unique `MOVING` prefix — Preserve Signatures (312) — and place it in that section. (4) For partial methods, extract those parts the same way. (5) Text-search the class and all subclasses to ensure moved variables aren't used elsewhere — do NOT Lean on the Compiler (315) here, because variable shadowing hides uses. (6) Move the section to the new class, instantiate it in the old class, and Lean on the Compiler to fix call sites. (7) Remove the `MOVING` prefixes, again leaning on the compiler.

## Key Concepts
- **Sprout Class (63) / Sprout Method (59)**: The holding tactics — new code goes into a new class (stops growth) or at least a new named method (names another thing the class does, hinting at future decomposition).
- **Method grouping**: Categorizing method names by shared purpose — the by-rote way responsibilities were found in `RuleParser` ("Why is this method here? What is it doing for the class?").
- **Feature sketch**: Circles for variables and methods with lines showing internal use; maps a class's internal dependency structure.
- **Pinch point (180), internal form**: A small set of lines connecting large clusters in a feature sketch — the natural cut line for extraction.
- **Interface-level vs. implementation-level SRP violation**: Looking responsible for everything vs. actually doing everything; a delegating facade violates only the former.
- **Shadowing**: A derived class declaring variables with the same name as base-class variables; the reason compiler-leaning is unsafe for variable moves.
- **Edit and Pray (9)**: What over-encapsulated big classes force people back into when effects of change can't be sensed.
- **Refactoring binge**: A dedicated large-scale breakdown effort; in nearly every case Feathers saw, system stability broke down for a while even with careful test-writing.

## Mental Models
- Think of every new method name as a clue: Sprout Method doesn't shrink the class, but it names one more thing the class does, and names drive decomposition.
- Use the single-sentence test: if describing the class needs "and… and… and…", each clause is a candidate class.
- Treat private-method testing urges as design feedback, not a tooling problem: `nextTerm`/`hasMoreTerms` are odd as public `RuleParser` methods but perfectly fine as public `TermTokenizer` methods — and `RuleParser` is no less encapsulated for using that class privately.
- Read a feature sketch like a map of countries: dense clusters are nations, sparse connecting lines are borders — circle a cluster, and the crossed lines are the treaty (the new class's interface).
- Remember the structure you have works: aim extractions at a *better direction*, not the ideal castle-in-the-sky design you sketched.

## Anti-patterns
- **Just adding code to the existing class**: The easy path (the data's already there) that turns software into a swamp of long methods and large classes.
- **Over-encapsulation**: "When we encapsulate too much, the stuff inside rots and festers" — nobody can sense change effects, so it's back to Edit and Pray.
- **The refactoring binge**: Whacking all big classes at once destabilizes the system; break classes down as-needed after the team agrees on the responsibilities, spreading the risk.
- **Leaning on the compiler across shadowed variables**: Commenting out a shadowed variable's declaration silently rebinds uses to the shadowed one — behavior changes without a compile error.
- **Moving overriding methods between classes**: Callers silently bind to the base-class method of the same name; extract-with-`MOVING`-prefix exists precisely to dodge this.
- **Getting overambitious after Extract Class**: The scratch-refactored ideal is for discovery; forcing the system toward it ignores what's actually there and working.
- **Naïve SRP ("one method per class")**: Responsibility means main purpose, not method count.

## Reference Tables

| RuleParser method group | Responsibility |
|---|---|
| `evaluate` (public entry point) | Expression evaluation |
| `...Expression`-suffixed methods (take `Node`s, return int) | Expression evaluation |
| `nextTerm`, `hasMoreTerms` | Term tokenization |
| `addVariable` + `variables` field | Variable management |
| `current` string + `currentPosition` field | Parsing |

Extracted hypothetically to: `Parser`, `Evaluator`, `TermTokenizer`, `SymbolTable` — with the caveat that `SymbolTable` mapping names to ints barely beats a hash table, and merged parse/evaluate is common in small interpreters ("nice design, but... a castle in the sky" unless you're rewriting).

## Worked Example
Feature sketch of the `Reservation` class (rental domain). Fields: `duration`, `dailyRate`, `date`, `customer`, `fees` list. Methods: `extend`, `extendForWeek`, `addFee`, `getAdditionalFees`, `getPrincipalFee` (package-private), `getTotalFee`.

1. Draw circles for the five variables, then a circle per method (skip the constructor), with lines to everything each uses: `extend` → `duration`; `extendForWeek` → `extend`, `date`, `dailyRate`, `customer`; `getPrincipalFee` → `dailyRate`, `customer`, `duration`; `addFee`/`getAdditionalFees` → `fees`; `getTotalFee` → `getPrincipalFee` + `getAdditionalFees`.
2. Read the clusters: {`duration`, `dailyRate`, `date`, `customer`, `extend`, `extendForWeek`, `getPrincipalFee`} vs. {`fees`, `addFee`, `getAdditionalFees`, `getTotalFee`} — connected only by `getTotalFee`'s call to `getPrincipalFee`. That single line is a pinch point.
3. Option A: extract the big cluster. Its natural name is… `Reservation`, already taken — a naming dead end.
4. Option B: flip it — extract the fee cluster as `FeeCalculator`. Problem: `getTotalFee` needs `getPrincipalFee`. Resolution: compute `getPrincipalFee()` in `Reservation` and pass the value in:
```java
public void addFee(FeeRider fee) {
    calculator.addFee(fee);
}

public getTotalFee() {
    int baseFee = getPrincipalFee();
    return calculator.getTotalFee(baseFee);
}
```
5. Considered moving `getPrincipalFee` into `FeeCalculator` for name alignment, but it depends on several `Reservation` variables — better left where it is. Lesson: feature sketches reveal both responsibilities and the internal dependency structure that decides which extraction is actually cheap.

## Key Takeaways
1. Stop the bleeding first: Sprout Class and Sprout Method keep big classes from getting bigger while you plan.
2. Responsibilities are discovered, not invented — the class's pieces already do identifiable things; practice the seven heuristics even on code you don't have to change.
3. Draw feature sketches with a partner (10 minutes, disposable) to find clusters and internal pinch points; circled groups' crossed lines define new interfaces.
4. Wanting to test a private method means it belongs on another class.
5. Apply SRP at the implementation level first (extract and delegate); interface-level SRP via ISP interfaces comes later and needs client tests.
6. Prefer as-needed breakdown with team-shared understanding over refactoring binges.
7. Extracting without tests is possible but demands the conservative `MOVING`-prefix procedure — never move overriding methods directly, and text-search (don't compiler-lean) for variable uses because of shadowing.
8. After extraction, resist chasing the ideal design; move what exists in a better direction.

## Connects To
- **Ch6 (Sprout Method/Sprout Class)**: The holding tactics referenced here for not making things worse.
- **Ch9 / Ch10 (Test harness chapters)**: Where to turn when the big class can't be instantiated or its methods can't run under test.
- **Ch11 / Ch12**: Effect sketches (155) are feature sketches with arrows reversed; pinch points (180) recur inside classes.
- **Ch16 (Scratch refactoring, 212)**: Heuristic #6's fallback for seeing responsibilities.
- **Ch15 (All API Calls)**: Ch15 explicitly borrows these responsibility-separation heuristics for API-heavy code.
- **Fowler's Refactoring — Extract Class**: The straightforward path once tests are in place.
- **SOLID (Martin)**: SRP and ISP here are the working-code formulations of two of the five principles.
