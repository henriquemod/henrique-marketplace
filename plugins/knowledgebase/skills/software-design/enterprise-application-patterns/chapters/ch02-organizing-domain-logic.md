# Chapter 2: Organizing Domain Logic

## Core Idea
Domain logic can be organized three ways — Transaction Script, Domain Model, or Table Module — and the right choice hinges on domain complexity: procedures win when logic is simple, objects win as complexity grows, and the crossover point can only be judged, not measured.

## Frameworks Introduced
- **Transaction Script (110)**: one procedure per user action (business transaction) that takes presentation input, validates, calculates, stores to the database, and replies — subroutines may be shared, but the organizing unit is the action.
  - When to use: simple domain logic; teams most comfortable with procedural code; simple data source layers (Row Data Gateway 152 or Table Data Gateway 144); when transaction boundaries should be obvious (open at start, close at end).
  - How: write a script per action (checkout, add-to-cart, show delivery status); factor shared steps into subroutines; keep each script self-contained.
  - Why it works / failure mode: everyone understands it and tooling is trivial — but as logic grows, duplication across scripts becomes tricky to remove and harder to spot, ending in a tangled web of routines with no clear structure.
- **Domain Model (116)**: an object model of the domain organized around its nouns (lease, asset, contract), with validations and calculations living on the objects themselves; each object handles the part of the logic relevant to it.
  - When to use: complex domain logic; when you keep adding variations (e.g., new revenue-recognition algorithms) and want to add strategy objects instead of piling conditionals; when a capable team can absorb the paradigm shift.
  - How: model classes after domain nouns; push behavior onto the data it uses; let procedures that remain (e.g., "calculate a bill") quickly delegate into model methods; pair with a sophisticated data source layer, usually Data Mapper (165).
  - Why it works / failure mode: complexity is absorbed by adding objects, not conditions, so effort grows roughly linearly — but it costs a paradigm shift (months for newcomers; a significant minority never make it) and a complex, fixed-cost database mapping layer.
- **Table Module (125)**: one class per database table with a *single instance* operating on a Record Set (508); clients query the database into a Record Set, hand it to the module, and pass row IDs to act on individual records.
  - When to use: middle-ground complexity, and above all when your platform has strong Record Set tooling (COM, .NET/Visual Studio) — without such tooling, don't bother.
  - How: build the Record Set from queries; construct the table module around it; invoke operations on it (passing IDs for row-level work); feed the manipulated Record Set straight to GUI controls, and reuse the module for validations on the way back.
- **Service Layer (133)**: a layer over a Domain Model or Table Module through which all presentation logic interacts with the domain — an API for the application and the natural spot for transaction control and security declarations.
  - When to use: when you need a clear use-case-oriented API, or a single place to declare per-method transactional and security characteristics; rarely worthwhile over Transaction Script alone.
  - How: choose the thickness deliberately — (a) minimal facade forwarding to underlying objects; (b) all logic as Transaction Scripts in the layer over trivial domain objects (then Active Record 160 suffices below); (c) controller-entity style: use-case-specific logic in "use-case controllers", shared behavior on entities. Fowler's preference: the thinnest Service Layer you can, added only when needed.

## Key Concepts
- **Business transaction**: the user-visible action that a Transaction Script scripts, end to end.
- **Paradigm shift**: the OO reorientation from "one routine holds the logic for an action" to "each object holds the part relevant to it".
- **Record Set (508)**: a generic tabular data structure mimicking database tables, central to Table Module and GUI data-binding environments.
- **Use-case controller**: the controller in controller-entity style — a Transaction Script for logic specific to one use case (distinct from MVC's input controller and from Application Controller 379).
- **Entity**: in controller-entity style, a domain object carrying behavior used by more than one use case.
- **Active Record (160)**: the simpler data source layer that suffices when domain objects are one-to-one with tables (e.g., under a script-heavy Service Layer).
- **Data Mapper (165)**: the mapping layer a rich Domain Model usually requires — a fixed cost that pays off in capability.
- **Effort curve**: Fowler's unquantified graph — Domain Model starts costlier but rises gently; the other two hit a wall where features become exponentially harder.

## Mental Models
- Use the complexity/effort curve: Transaction Script and Table Module start cheap and hit a wall; Domain Model starts expensive and stays flat. Your whole problem is locating your app on the (unmeasurable) x-axis — "use a Domain Model whenever complexity is greater than 7.42" is the joke that makes the point: it's a judgment call by experienced people.
- Think of Table Module as one instance per *table*, Domain Model as one instance per *row* — that single difference drives everything else (Record Set orientation vs. inheritance/strategies).
- Think of a sophisticated data source layer as a fixed cost: expensive to buy or build once, then cheap to exploit.
- Refactoring is asymmetric: Transaction Script → Domain Model is a reasonable move when cracks show; Domain Model → Transaction Script is rarely worthwhile unless it also simplifies the data source layer.

## Anti-patterns
- **Growing a Transaction Script past its ceiling**: duplication between scripts is tricky to remove and harder to spot; the app degrades into a tangled web of routines.
- **Handling new logic variants with conditionals**: with Transaction Script each new revenue-recognition algorithm adds conditions to a script; a Domain Model adds a strategy object instead.
- **Table Module without Record Set tooling**: its biggest advantage is fit with Record-Set-based environments; absent that, skip it.
- **Controller-entity style as a fixed architecture**: use-case controllers, like any Transaction Script, encourage duplicate code — if you commit to a Domain Model, make it dominant; use procedural service objects as needed, not as an architectural layer.
- **A mandatory thick Service Layer**: assume you don't need one and add it only when the application demands it (though Fowler concedes good designers — e.g., Randy Stafford — succeed with rich ones).

## Code Examples
(No code in this chapter — the contrast is drawn with sequence diagrams over the revenue-recognition example.)

## Reference Tables

Pattern selection (synthesized from the chapter's advice):

| Concern | Transaction Script (110) | Table Module (125) | Domain Model (116) |
|---|---|---|---|
| Instances | One procedure per action | One instance per table | One instance per row |
| Domain complexity fit | Simple | Moderate | Complex / growing |
| Data source pairing | Row/Table Data Gateway | Table Data Gateway + Record Set | Data Mapper (or Active Record if simple) |
| Handles new variants by | More conditionals | Table-level methods | New objects (strategies, inheritance) |
| Startup cost | Lowest | Low (with Record Set tooling) | Highest (paradigm shift + mapping layer) |
| Scaling behavior | Hits a wall | Hits a wall later | Effort stays roughly flat |
| Environment sweet spot | Anywhere procedural | .NET/COM (Record Set tooling); pointless without it | OO teams; Fowler: no reason for Transaction Script in .NET |

Service Layer thickness options:

| Style | Where logic lives | Domain objects | Data source |
|---|---|---|---|
| Thin facade | Underlying objects | Rich | Data Mapper |
| Script-heavy | Transaction Scripts in the layer | Trivial, table-shaped | Active Record |
| Controller-entity | Use-case controllers (per use case) + entities (shared) | Moderate | Mixed — Fowler dislikes this style |

## Worked Example
Revenue recognition: different product kinds recognize revenue on a contract by different algorithms; the calculation must identify the product kind, apply the right algorithm, and create revenue-recognition objects. As a Transaction Script (Fig 2.1), one method does all the work while the underlying objects are mere Table Data Gateways passing data up. As a Domain Model (Fig 2.2), multiple objects each forward part of the behavior until a *strategy* object creates the results — so the 15th algorithm is a new strategy class, not a 15th branch in the script. As a Table Module (Fig 2.3), the client queries the database into a Record Set, constructs a contract module around it, and calls operations passing contract IDs.

## Key Takeaways
1. Pick the domain-logic pattern by complexity, judged by experienced people — no metric exists.
2. Team skill shifts the curve: a Domain-Model-fluent team lowers its initial cost (never all the way, because of data source complexity).
3. Record Set tooling decides Table Module: obvious in .NET, pointless without platform support.
4. The choice is sticky but not cast in stone — refactor script → model freely; model → script rarely pays.
5. The patterns mix: Transaction Script for parts of the domain, Domain Model or Table Module for the rest is common.
6. If you adopt a Domain Model, go whole hog — a fixed layer of logic-bearing service objects breeds duplication.
7. Keep Service Layer as thin as you can, and only if you need it; it earns its keep as a use-case API and a hook for transactions and security.

## Connects To
- **Ch 1**: these patterns organize the domain layer defined by the three-layer scheme.
- **Ch 3**: the domain-logic choice drives the data source architecture — Gateways for scripts, Active Record or Data Mapper for models.
- **Ch 4**: use-case controllers here are explicitly distinct from MVC's input controller and Application Controller (379).
- **Ch 9**: the pattern catalog chapter with full write-ups of Transaction Script (110), Domain Model (116), Table Module (125), Service Layer (133) and the revenue-recognition example's background.
