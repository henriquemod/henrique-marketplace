# Chapter 10: Supple Design

## Core Idea

Software must serve developers before it can serve users: a supple design is one that invites change, where a client developer can combine loosely coupled elements with predictable results, and a maintainer can see the consequences of a change. Six patterns — applied to a deep model, not as mechanical rules — produce this quality.

## Frameworks Introduced

- **INTENTION-REVEALING INTERFACES**: Name classes and operations to describe their effect and purpose, without reference to the means by which they do what they promise.
  - When to use: whenever a client developer would otherwise have to read an implementation to know how to use an element — which destroys the value of encapsulation.
  - How: (1) Name types, methods, and arguments in terms of the UBIQUITOUS LANGUAGE; state relationships, events, and rules, never mechanisms. (2) Write a test for the behavior *before* creating it, to force yourself into client-developer mode. (3) In public interfaces, pose the question but don't present the means by which the answer is found.
  - Why it works / failure mode: it frees the client's mind for the client design's own intricacies. Fails when a name suggests a purpose the implementation fulfills only by chance — two developers then work at cross-purposes and the conceptual basis corrodes.
- **SIDE-EFFECT-FREE FUNCTIONS**: Place as much program logic as possible into functions — operations that return results with no observable side effects.
  - When to use: any complex calculation or rule, especially anything you'll want to combine, chain, or test.
  - How: (1) Strictly segregate commands (state modifiers) from queries; commands stay simple and return no domain data (Meyer's command-query separation). (2) Where a concept fits, move complex logic into an immutable VALUE OBJECT whose operations are all functions. (3) Prefer deriving a new VALUE OBJECT over mutating existing state — often the side effect disappears entirely.
  - Why it works / failure mode: functions can be nested arbitrarily deep and still be predictable; commands with hidden effects make deep delegation a tangle of cause and effect that caps feasible complexity.
- **ASSERTIONS**: State post-conditions of operations and invariants of classes and AGGREGATES.
  - When to use: for the residue of commands on ENTITIES that must produce side effects — make those effects explicit rather than implicit in the implementation.
  - How: (1) Declare preconditions, post-conditions, and class/AGGREGATE invariants (design by contract, Meyer). (2) If the language lacks assertion support, write automated unit tests: setup establishes preconditions, checks verify post-conditions. (3) Seek models whose concepts lead developers to *infer* the intended assertions — an unintuitive but "correct" post-condition signals a missing concept.
- **CONCEPTUAL CONTOURS**: Decompose design elements (operations, interfaces, classes, AGGREGATES) into cohesive units aligned with the important divisions in the domain.
  - When to use: whenever choosing granularity — neither "chop everything fine" nor "lump it large" works as a general rule.
  - How: (1) With each decomposition decision ask: "Is this an expedient of the current code, or does it echo some contour of the underlying domain?" (2) Observe axes of change and stability across successive refactorings; align cuts with the domain's own consistency. (3) Keep WHOLE VALUES intact — half a uranium atom is not uranium; don't split what the domain treats as one concept, don't expose detail the users of the software never manipulate.
- **STANDALONE CLASSES**: Reduce a class's dependencies — implicit concepts included — until it can be fully understood by itself, plus primitives and basic library types.
  - When to use: for the most intricate computations; every dependency is suspect until proven basic to the concept.
  - How: (1) Count implicit concepts as dependencies, not just explicit references. (2) Chip away association by association — the goal is eliminating *nonessential* dependencies, not all of them. (3) Factor intricate computation into VALUE OBJECTS held by more connected classes.
- **CLOSURE OF OPERATIONS**: Where it fits, define an operation whose return type is the same as the type of its argument(s).
  - When to use: mostly on VALUE OBJECTS (ENTITIES can't usually be conjured as computation results); also when a receiver's state makes the receiver effectively an argument.
  - How: (1) Model the operation so input, output, and (effectively) implementer share one type — like real numbers under multiplication, or XSLT over XML. (2) Half-closure still helps: if the odd type out is a primitive or basic library type, the mental load stays low (Smalltalk's `select:` with a block). (3) Closed operations chain and combine freely without introducing extraneous concepts.

## Key Concepts

- **Supple design**: A design that is a pleasure to work with — deep model revealed through the interface, effects transparent, change bending at flexible points.
- **Command (modifier)**: An operation that changes observable system state; keep them simple and returning no domain data.
- **Query/Function**: An operation returning results with no observable side effects; safe to call repeatedly and combine.
- **Side effect**: Any change in system state that affects future operations — "side" because deep nesting makes even intentional changes unforeseeable.
- **Post-condition / Precondition / Invariant**: Guaranteed outcome of an operation / conditions required for the guarantee / assertion true after every operation, declarable for whole AGGREGATES.
- **WHOLE VALUE**: Ward Cunningham's pattern — each object a single complete concept at the granularity the domain treats as one.
- **Declarative design**: Program-as-executable-specification; in practice most valuable as narrow frameworks automating tedium (e.g., O/R mapping) while leaving design freedom.
- **Declarative style of design**: What supple design enables short of full declarative machinery — client code composed of communicative, effect-characterized elements that reads like statements of intent.
- **Subsumption**: One SPECIFICATION subsumes another when any candidate satisfying it also satisfies the other — logical implication between specs.

## Mental Models

- Think of a developer as playing **two roles** — client of the design and modifier of it — and judge every design decision by whether it serves both.
- Use the **math analogy** for interfaces: formulate the equation, not the numerical method; pose the question, not the means of answering it.
- Think of dependencies as **compounding mental load**: one dependency = two classes plus a relationship; three dependencies snowball. Every concept held in mind to understand an object is a cost; primitives and standard libraries are free.
- When an assertion feels weird to state ("p2's volume is unchanged" after mixing), treat the awkwardness as a **signal of a missing concept** — look for a new model rather than documenting around it.
- Use **established formalisms** (accounting, arithmetic) when you can: centuries-distilled conceptual systems come pre-supple, and people already know their rules.

## Anti-patterns

- **Flexibility through layers of abstraction and indirection**: overengineering justified as flexibility usually gets in the way; genuinely empowering software is simple — and simple is not easy.
- **Naming after mechanism** (`paint(Paint)`): forces every client and reader to dig into internals; encapsulation's value is lost.
- **Commands that also compute and return results** (`distributePrincipalPayment` calculating shares *and* mutating the Loan): callers can't reuse the calculation for analysis, and side effects hide behind a query-looking call.
- **Uniform granularity rules** ("always fine-grained", "always coarse", "everything the same size"): cookbook decomposition ignores where the grain of the domain actually runs.
- **Full-generality pattern building**: implementing OR/NOT and subsumption together, or elaborate fine-grained composites in an environment that punishes small objects — implement only AND if that's all you need; adding features later is fine as long as concepts stay unmuddled.
- **Declarative frameworks that dumb down the model**: inexpressive declaration languages, destructive code regeneration, and rule engines full of control predicates trap developers into design triage.

## Code Examples

```java
public interface Specification {
    boolean isSatisfiedBy(Object candidate);
    Specification and(Specification other);
    Specification or(Specification other);
    Specification not();
}
```
```java
Specification ventilated = new ContainerSpecification(VENTILATED);
Specification armored = new ContainerSpecification(ARMORED);
Specification both = ventilated.and(armored);
Specification cheap = (ventilated.not()).and(armored.not());
```
- **What it demonstrates**: SPECIFICATIONS combined with logical operators are closed under predicates (CLOSURE OF OPERATIONS), letting client code declare complex rules from simple elements in a declarative style — implemented via a COMPOSITE (`AndSpecification`, `OrSpecification`, `NotSpecification` extending `AbstractSpecification`).

## Worked Example

**Shares Math** (syndicated loan system, continuing Chapter 8's breakthrough). Requirement: a borrower's principal payment is prorated across lenders' shares in the Loan.

1. **Initial design**: `Loan.distributePrincipalPayment(double)` iterates a `Map` of Shares, computes each lender's payment share, *and* mutates the Loan's shares in the same loop, returning the payment map. Intention-revealing name, but a query and a command fused — the calculation can't be run for analysis without changing state.
2. **Separate command and function**: split into `calculatePrincipalPaymentShares(double)` (SIDE-EFFECT-FREE FUNCTION) and `applyPrincipalPaymentShares(Map)` (simple command). Better — but each new transaction type (drawdowns, fee payments) multiplies similar low-level map-walking code. Granularity is too coarse; the contour is wrong.
3. **Make the implicit concept explicit**: the rules don't apply to single Shares but to groups of them as parts of a whole. Introduce **Share Pie**, the total distribution of a Loan, and delegate the calculations to it.
4. **Cascade of insights — Share Pie becomes a VALUE OBJECT**: immutability forbids `increase()`/`decrease()`; instead operations return new Pies. Go to CLOSURE OF OPERATIONS: `plus(SharePie)` and `minus(SharePie)` are closed under Share Pies; `prorated(double)` is partially closed (primitive argument, Pie result — renamed from `prorate()` to signal no side effects). Each method carries an ASSERTION in plain language: "the whole equals the sum of its parts"; "the difference of two Pies is the difference of each owner's share"; "an amount divides proportionately among shareholders."
5. **After**: `Loan.applyPrincipalPayment(paymentShares)` is one line — `setShares(shares.minus(paymentShares))`. Drawdowns become `shares.plus(drawdownShares)`. Lender deviation from agreed contribution is written directly: `actual.minus(facilityShares.prorated(loanAmount))`. Transactions too complicated to list before are now one-line declarations.

Why it worked: complex logic sits in immutable VALUE OBJECTS with SIDE-EFFECT-FREE FUNCTIONS, freely combinable in intermediate calculations; commands are trivial and assertion-characterized; Share Pie is nearly a STANDALONE CLASS (coupled closely only to Share); and the borrowed arithmetic formalism means nobody has to invent or learn a novel protocol.

## Key Takeaways

1. Serve both roles of the developer: interfaces that let clients express scenarios without reading internals, and transparent effects that let modifiers predict consequences.
2. Write the client-side test first — it forces the interface into intention-revealing shape before you commit to a mechanism.
3. Segregate commands from queries ruthlessly, then push complex logic into immutable VALUE OBJECTS until most of the system is side-effect-free.
4. Characterize the commands that remain with post-conditions and invariants; when an honest assertion sounds absurd, hunt for the missing concept instead of documenting the weirdness.
5. Cut along the domain's own contours, not by size rules; localized refactorings signal model fit, while sweeping breakages signal your understanding needs deepening.
6. Suspect every dependency; close operations under their own type where you can — a self-contained class with a rich closed interface beats both a tangled one and a dumbed-down primitive-only one.
7. Don't attack the whole system: carve off subdomains one at a time, and reach for established formalisms (math, accounting) — one supple area beats effort spread thin.

## Connects To

- **Ch 9 (Making Implicit Concepts Explicit)**: supplies the raw material — explicit concepts, SPECIFICATION — that this chapter hammers into supple shape; the declarative SPECIFICATION extensions build directly on Ch 9's chemical-warehouse example.
- **Ch 8 (Breakthrough)**: the Shares Math example details the design behind that chapter's loan-system model breakthrough.
- **Ch 5 (A Model Expressed in Software)**: VALUE OBJECTS and their immutability are the workhorse of SIDE-EFFECT-FREE FUNCTIONS and CLOSURE OF OPERATIONS.
- **Ch 13 (Refactoring Toward Deeper Insight)**: supple design is the target state of that iterative cycle; CONCEPTUAL CONTOURS emerge only through repeated refactoring.
- **Ch 15 (Distillation)**: carving off subdomains, COHESIVE MECHANISMS, and GENERIC SUBDOMAINS extend "angles of attack" to project scale.
- **Design by Contract (Meyer)**: ASSERTIONS adapt Meyer's preconditions/post-conditions/invariants; command-query separation comes from the same source.
- **GoF COMPOSITE / FLYWEIGHT**: the composite SPECIFICATION and its low-object-count alternative implementation.
- **Kent Beck's INTENTION-REVEALING SELECTOR and Ward Cunningham's WHOLE VALUE**: the naming and granularity roots of two of this chapter's patterns.
