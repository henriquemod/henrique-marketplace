# Chapter 9: Domain Logic Patterns

## Core Idea
There are three fundamental ways to organize domain logic — Transaction Script, Domain Model, and Table Module — and the right one depends almost entirely on the complexity of the business rules; Service Layer sits on top of any of them to define the application's boundary.

## Frameworks Introduced
- **Transaction Script**: Organizes business logic by procedures where each procedure handles a single request from the presentation.
  - When to use: Applications with only a small amount of logic; simple problems where speed of delivery matters and rules are mostly get-input → query-DB → munge → save.
  - How: One script per database transaction (to a first approximation). Group related scripts in classes by subject area, or give each script its own class via the Command pattern. Keep scripts separate from presentation and data source; never call presentation logic from a script.
  - Why it works / failure mode: Zero conceptual overhead — each transaction is independent, so you never worry about what other transactions do. Fails through duplication: common logic gets copy-pasted between scripts, and as rules multiply (conditionals varying by product AND date), the design degrades faster than careful factoring can save it. Refactoring to Domain Model later is harder than starting there.
- **Domain Model**: An object model of the domain that incorporates both behavior and data.
  - When to use: Complicated, ever-changing business rules involving validation, calculations, and derivations. Team comfort with OO design is a real prerequisite — it's a paradigm shift that takes practice and coaching.
  - How: Insert a whole layer of objects modeling the business area; cluster process close to the data it works on. Two styles: a *simple* Domain Model (roughly one object per table, works with Active Record) and a *rich* one (inheritance, Strategy, webs of small objects — requires Data Mapper). Minimize coupling to other layers; pull only the working object graph into memory per session.
  - Why it works / failure mode: Conditional logic dissolves into polymorphism and object relationships — wire the decision once at construction, then algorithms just follow the network. Failure mode: behavior scattered across many small classes means "hunting from class to class," and O/R mapping cost is real and significant.
- **Table Module**: A single instance that handles the business logic for all rows in a database table or view.
  - When to use: Environments built around table-oriented data structures — Record Sets flowing between layers, data-aware UI widgets (classic in COM/.NET with ADO data sets). Middle ground: more structure than Transaction Script, less than Domain Model.
  - How: One class per table/view/query — the "table" is the virtual table the application perceives, not strictly the schema. No object identity: every method takes an ID (`getAddress(employeeID)`). A Table Data Gateway assembles a Record Set; you construct Table Modules around it; multiple modules can collaborate on the same Record Set; the modified set flows to the UI and back for validation.
- **Service Layer** (by Randy Stafford): Defines an application's boundary with a layer of services that establishes a set of available operations and coordinates the application's response in each operation.
  - When to use: More than one kind of client (UI, integration gateway, data loader) or use-case responses spanning multiple transactional resources needing atomic coordination. Skip it when a single UI client with single-resource responses can let Page Controllers manage transactions directly.
  - How: Two variations — *domain facade* (thin facades, all logic in the Domain Model) or *operation script* (thicker service classes hold application logic, delegate domain logic to domain objects; several scripts per class by subject area, extending a Layer Supertype). Identify operations from the use case model — CRUD use cases map almost one-to-one to operations. Start locally invocable with domain-object signatures; add remoting later via Remote Facade if ever needed.

## Key Concepts
- **Domain logic vs. application logic**: Domain logic is pure problem-domain rules (revenue calculation strategies); application logic is workflow responsibilities (notify administrators, publish to middleware) — Service Layer separates them into layers.
- **Object identity**: What distinguishes Domain Model (one order object per order) from Table Module (one object for all orders, rows addressed by key).
- **Record Set**: In-memory mimic of a SQL table; the central data structure Table Module organizes behavior around.
- **Simple vs. rich Domain Model**: Simple mirrors the DB schema and can use Active Record; rich diverges with inheritance and GoF patterns and demands Data Mapper.
- **Revenue recognition**: When received money may legally be counted on the books — the chapter's running example domain.
- **POJO**: Plain old Java object — Fowler/Parsons/MacKenzie's name for domain objects free of EJB container coupling; testable without deployment.
- **Bloated domain object**: An object accumulating usage-specific responsibilities; Fowler's advice is to keep behavior on the natural object anyway and fix bloat only if it actually occurs, because separated behavior gets duplicated instead.
- **Coarse-grained interface**: What Service Layer exposes (making it remotable-in-principle) vs. the fine-grained interfaces a Domain Model needs (which perform terribly over the wire).
- **Session Facade vs. Service Layer**: Session Facade is a J2EE performance workaround for chatty entity beans; Service Layer is a technology-transcending responsibility-factoring pattern — not the same thing.

## Mental Models
- **The complexity-vs-effort curves**: Picture effort-to-enhance plotted against logic complexity. Transaction Script (and Table Module) start with a low, flat curve that turns sharply upward as rules grow; Domain Model starts higher (paradigm cost, O/R mapping) but climbs gently. The lines cross somewhere — the problem is nobody can measure where, and familiarity biases your estimate of the crossover. Since refactoring Script → Model is expensive, err toward Domain Model early if you suspect complexity is coming.
- **Use Transaction Script when** each request is nearly self-contained; **use Domain Model when** the same rules and relationships recur across many operations — that recurrence is what pays back the object web.
- **Think of Table Module as** "Domain Model with the identity removed": you keep behavior-near-data encapsulation but trade instance relationships and polymorphism for frictionless integration with tabular infrastructure.
- **Think of Service Layer as** the application's front door: clients see a fixed menu of coarse operations; behind the door, transactions are controlled and responses (persistence + email + middleware) are coordinated atomically. Domain objects model the domain; the door handles the use case.

## Anti-patterns
- **Calling presentation logic from a Transaction Script**: Kills testability and makes the script hard to modify — keep scripts in their own classes.
- **Separating usage-specific behavior out of domain objects preemptively**: The separated behavior is harder to find, so it gets duplicated; bloat is rarer and cheaper to fix than the duplication.
- **Entity beans (EJB 2.0 CMP) as a rich Domain Model**: No re-entrancy, remotable fine-grained interfaces perform terribly, and you can't test without a container — use POJOs with Data Mapper instead.
- **Putting application logic in domain objects** (e.g. `Contract.calculateRevenueRecognitions()` sending emails): Makes domain classes application-specific, non-reusable, and blocks later reimplementation of workflow in a dedicated tool.
- **Remoting your Service Layer by default**: Data Transfer Object plumbing is painful — second only to O/R mapping. Start colocated; add Remote Facade only when actually needed.
- **Naive money division**: Splitting an amount three ways with plain division loses pennies — use Money's allocate.

## Code Examples
```java
class Contract...
   public void calculateRecognitions() {
      product.calculateRevenueRecognitions(this);
   }

class Product...
   void calculateRevenueRecognitions(Contract contract) {
      recognitionStrategy.calculateRevenueRecognitions(contract);
   }

class ThreeWayRecognitionStrategy...
   void calculateRevenueRecognitions(Contract contract) {
      Money[] allocation = contract.getRevenue().allocate(3);
      contract.addRevenueRecognition(new RevenueRecognition(
         allocation[0], contract.getWhenSigned()));
      contract.addRevenueRecognition(new RevenueRecognition(
         allocation[1], contract.getWhenSigned().addDays(firstRecognitionOffset)));
      contract.addRevenueRecognition(new RevenueRecognition(
         allocation[2], contract.getWhenSigned().addDays(secondRecognitionOffset)));
   }
```
- **What it demonstrates**: Domain Model's successive forwarding — Contract → Product → Strategy — replacing type conditionals with polymorphic dispatch wired at product creation; new recognition rules are just new strategy subclasses.

## Reference Tables
| | Transaction Script | Table Module | Domain Model |
|---|---|---|---|
| Logic organized by | Procedure per request | Class per table/view | Object per domain concept |
| Object identity | None | None (pass row IDs) | Yes — one instance per entity |
| Complexity ceiling | Low — duplication grows fast | Medium — no polymorphism or instance links | High — inheritance, Strategy, object webs |
| Initial effort | Minimal | Low, if platform has Record Sets | High (paradigm + mapping) |
| Data source pairing | Table Data Gateway / raw SQL | Table Data Gateway + Record Set | Active Record (simple) / Data Mapper (rich) |
| Sweet spot | Simple CRUD-ish apps | .NET/COM table-centric stacks | Complex, volatile business rules |

Service Layer decision: one client kind + single transactional resource → skip it (Page Controller suffices); a second client kind or second transactional resource → design it in from the start.

## Worked Example
Revenue recognition, four ways. Rules: a word processor contract books all revenue on signing; a spreadsheet books thirds at signing/+60/+90 days; a database books thirds at signing/+30/+60. Schema: `products`, `contracts`, `revenueRecognitions(contract, amount, recognizedOn)`.
- **Transaction Script**: A `RecognitionService` with two procedures — `calculateRevenueRecognitions` reads the contract via a Table Data Gateway, branches on the product-type string (`"S"`, `"W"`, `"D"`), allocates with Money, and inserts recognition rows; `recognizedRevenue` sums gateway-returned rows. Simple to read — but imagine rules also varying by signing date, and the if-chain rots.
- **Domain Model**: `RevenueRecognition` knows `isRecognizableBy(asOf)`; `Contract` sums its own recognitions; `Product` holds a `RecognitionStrategy` (Complete vs. ThreeWay) chosen by factory methods (`newWordProcessor`, `newSpreadsheet`, `newDatabase`). No conditionals remain at calculation time — the decision was wired at construction. Database mapping is deliberately hidden.
- **Table Module (C#)**: `Contract`, `Product`, `RevenueRecognition` classes each wrap a DataTable from one shared DataSet (constructed via a Layer Supertype). `Contract.CalculateRecognitions(id)` branches on a product-type enum and calls `RevenueRecognition.Insert(...)`; summation uses ADO.NET filters or `table.Compute("sum(amount)", filter)`.
- **Service Layer**: Use cases now demand that calculation also email the contract administrator and publish to middleware. `RecognitionService` (operation script, extending an `ApplicationService` supertype exposing `EmailGateway`/`IntegrationGateway`) scripts that application logic and delegates `contract.calculateRecognitions()` for domain logic — all transacted atomically, e.g. as an EJB stateless session bean with local interfaces.

## Key Takeaways
1. Choose by rule complexity: trivial logic → Transaction Script; table-centric platform → Table Module; complicated, changing rules → Domain Model. Don't let object bigotry (or fear) override the fit.
2. The Script→Model refactor is harder than it looks, so when in doubt about future complexity, take the early shot at a Domain Model.
3. In a Domain Model, put behavior on the object that naturally owns the data; resist splitting out usage-specific behavior until bloat actually hurts.
4. Separate application logic (workflow, notifications, transaction coordination) from domain logic; that's the whole reason Service Layer exists as a layer.
5. Keep the Service Layer thin-to-moderate and locally invocable with domain-object signatures; remotability and DTOs are a cost you add only when forced.
6. Derive Service Layer operations from use cases — expect near one-to-one mapping with CRUD use cases — and group them per subsystem.
7. Pattern pairings matter: Transaction Script + Table Data Gateway, Table Module + Record Set, simple Domain Model + Active Record, rich Domain Model + Data Mapper.

## Connects To
- **Ch 2 (Organizing Domain Logic)**: The narrative companion — introduces the three-way choice and the complexity-vs-effort crossover argument this chapter's patterns implement.
- **Ch 10 (Data Source Architectural Patterns)**: Each domain logic pattern pairs with a data source pattern — Table Data Gateway, Active Record, Data Mapper.
- **Ch 11 (Object-Relational Behavioral Patterns)**: Unit of Work registers objects read `forUpdate` in the Service Layer example.
- **Ch 15 (Distribution Patterns)**: Remote Facade and Data Transfer Object are how a Service Layer goes remote; the First Law of Distributed Object Design warns you not to.
- **Ch 18 (Base Patterns)**: Money, Record Set, Layer Supertype, and Gateway all appear as load-bearing helpers in this chapter's examples.
