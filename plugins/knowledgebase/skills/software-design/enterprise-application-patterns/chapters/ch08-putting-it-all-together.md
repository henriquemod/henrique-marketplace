# Chapter 8: Putting It All Together

## Core Idea
Fowler's decision guide for assembling an architecture: choose the domain logic pattern first (driven by domain complexity and your tooling), then let that choice cascade downward into data source patterns and outward into presentation — and treat all of it as revisable advice, not gospel, kept changeable by continuous integration, TDD, and refactoring.

## Frameworks Introduced
- **Domain-layer-first decision cascade**: The central architectural decision is Transaction Script (110) vs. Table Module (125) vs. Domain Model (116); everything else is shaped by it.
  - When to use: At the start of any enterprise application design.
  - How: (1) Gauge domain logic complexity — unquantifiable, but the strongest force. (2) Weigh database-connection difficulty. (3) Weigh your tooling (a Record Set-centric platform pulls hard toward Table Module). (4) Pick the domain pattern, then derive data source and concurrency patterns from it per the tables below.
  - Why it works / failure mode: Each domain pattern has a natural data-source partner, so deciding top-down avoids mismatched layers. Failure mode: Transaction Script's difficulties "multiply exponentially" as logic grows; Domain Model "done poorly is a disaster" and drags in the full O/R mapping complexity.
- **Advice-as-prod, not replacement**: Fowler's meta-framework for using the chapter.
  - When to use: Whenever applying any of these recommendations.
  - How: You know your project better than any pundit; use the advice to prod thinking, make your own decisions — and invest in continuous integration, test-driven development, and refactoring so you can change your mind when (not if) you need to.
- **Stored procedures as optimization, not architecture**: Keep business logic out of stored procedures for modularity and portability.
  - When to use: Move a domain-layer method into a stored procedure only on a clear, measured performance problem — an optimization step, never a principle.
  - How: Isolate database access behind the same patterns (e.g., Table Data Gateway) whether access is via stored procedures or regular SQL.
- **Web services as Remote Facades**: Build the application whole, then expose parts of it as web services.
  - When to use: Application *integration*, never application construction.
  - How: Treat each exposed web service as a Remote Facade (388); never break one application into web services talking to each other unless truly forced; remember the First Law of Distributed Object Design; prefer asynchronous, message-based interaction.

## Key Concepts
- **Tool-architecture feedback**: In theory you pick tools to fit the architecture; in practice you often must match architecture to tools — Table Module rises most when tooling (e.g., .NET data sets) matches it.
- **Record Set (508)**: The in-memory table structure whose platform support is the deciding vote for Table Module + Table Data Gateway.
- **POJO**: Plain Java objects — Fowler's repeated counterweight to EJB: "you don't need EJB to build a good J2EE application."
- **Mediating layer**: An optional extra layer (Application Controller between presentation and domain; Data Mapper between domain and data source) added only when a base layer grows too complex.
- **Service Layer (133)**: A split of the domain layer separating use-case/workflow logic from pure domain logic — occasionally useful, not mandatory (respected designers disagree with Fowler here).
- **Architectural refactoring**: Hard and costly but not impossible — the reason CI, TDD, and refactoring are the three practices to adopt regardless of your view of XP.
- **Rich client vs. HTML**: Prefer an HTML browser interface if you can get away with it; rich clients cost more mainly because they're more sophisticated, not because the technology is inherently harder.

## Mental Models
- Think of **the domain logic decision as the trunk and everything else as branches** — data source, concurrency, and even remoting choices are contextualized by Transaction Script / Table Module / Domain Model.
- Use **"complexity tolerance shifts with tooling"**: on .NET, tolerate more domain complexity before abandoning Table Module, because the tools subsidize it; with no Record Set tooling, Domain Model earns its keep sooner.
- Think of **one process as the default topology**: run presentation, domain, and data source together if you can; only when you can't, wrap the domain in Remote Facade (388) and talk via Data Transfer Object (401).
- Use **fine-grained local, coarse-grained remote for EJB**: never give entity beans a remote interface — as Domain Models or Row Data Gateways they need fine-grained interfaces, and remote interfaces must always be coarse-grained.

## Anti-patterns
- **Transaction Script for growing logic**: fine for a simple catalog-and-cart app, but complex business logic breeds duplicate code and exponential difficulty.
- **Domain Model without skill or mapping strategy**: requires real skill and a complicated database connection; without a strong team or an O/R mapping tool, Data Mapper by hand is a trap.
- **Remote interfaces on entity beans**: they play fine-grained roles; remote interfaces must be coarse-grained — wrap with session beans as Remote Facades instead (Composite Entity being the exception Fowler finds not very useful).
- **Breaking one application into chatty web services**: buzz-driven decomposition that violates the First Law of Distributed Object Design.
- **Business logic in stored procedures as a principle**: vendor lock-in and poor structuring mechanisms make maintenance harder; acceptable only as targeted optimization (Nilsson argues the opposite; Fowler stays uncomfortable).
- **Mandatory mediating layers**: Application Controller and Service Layer are "frequently but not always useful" — add them when a base layer gets too complex, not by default.

## Reference Tables

### Data source pattern by domain layer choice

| Domain layer | Data source recommendation | Concurrency / extras |
|---|---|---|
| Transaction Script (110) | Row Data Gateway (152) or Table Data Gateway (144) — separate DB logic even in simple cases; Record Set tooling tilts toward Table Data Gateway | Wrap script in one transaction; Unit of Work rarely needed; Optimistic Offline Lock (416) for edit-then-save across requests |
| Table Module (125) | Table Data Gateway (144) — "a match made in heaven" with Record Set (508) | Record Set's built-in concurrency control effectively acts as a Unit of Work (184) |
| Domain Model (116), simple | Active Record (160); optionally decouple with Table/Row Data Gateway | Either way is fine — not a huge deal |
| Domain Model (116), complex | Data Mapper (165) — most independence, most complexity; strongly consider buying an O/R mapping tool | Unit of Work (184) heartily recommended as the focal point for concurrency control |

### Presentation layer choices

| Decision | Recommendation |
|---|---|
| Rich client vs. HTML | HTML browser if you can get away with it |
| Base structure | Model View Controller (330) |
| Controller — document-oriented site, static+dynamic mix | Page Controller (333) |
| Controller — complex navigation/UI | Front Controller (344) |
| Tooling defaults | Visual Studio → Page Controller + Template View; Java/Struts → Front Controller + Template View |
| View | Template View (350) has the edge; Transform View (361) for XSLT teams and testability; Two Step View (365) for multi-look-and-feel sites |
| Layer communication | Same process if possible; else Remote Facade (388) + Data Transfer Object (401) |

### Technology-specific defaults (early-2002 vintage)

| Platform / situation | Recommended assembly |
|---|---|
| J2EE, modest logic, EJB | Session beans as Transaction Script + entity beans as Row Data Gateway |
| J2EE, modest logic, no EJB | POJO Transaction Script + Row/Table Data Gateway (JDBC row sets as Record Sets → Table Data Gateway) |
| J2EE, simple Domain Model | Entity beans as Active Record, wrapped by session-bean Remote Facades |
| J2EE, complex Domain Model | POJO Domain Model + POJO Data Mappers (tool or hand-rolled), wrapped by session-bean Remote Facades; without EJB, run everything in the web server, no remote calls |
| .NET | Table Module (125) is the default — Transaction Script pointless except trivially (and then on data sets); tolerate more complexity before shifting to Domain Model; Remote Facade less useful since domain logic needn't be a separate process |

### Other layering schemes mapped to Fowler's three layers

| Scheme | Layers → Fowler equivalent |
|---|---|
| Brown | Presentation; Controller/mediator → Presentation (Application Controller 379); Domain; Data mapping → Data source (Data Mapper 165); Data source |
| Core J2EE | Client → presentation on client; Presentation → presentation on server; Business → Domain; Integration → Data source; Resource → external resources |
| Microsoft DNA | Presentation; Business → Domain; Data access → Data source — with record sets from SQL acting as the Data Transfer Object between all layers, enabling data-aware GUI controls |
| Marinescu | Presentation; Application → Presentation (Application Controller); Services → Domain (Service Layer 133); Domain → Domain (Domain Model); Persistence → Data source |
| Nilsson | Consumer; Consumer helper → Application Controller; Application → Service Layer; Domain → Domain Model; Persistence access → Data source; Public/Private stored procedures → Data source (may include some domain logic) |

## Worked Example
Fowler's own end-to-end walkthrough *is* this chapter — trace one path: a moderately complex Java system. Domain logic is too intricate for Transaction Script, so choose Domain Model (116). That choice makes the database connection the big weakness, so pick Data Mapper (165) — and since the team isn't specialist-strong, buy an O/R mapping tool rather than hand-roll; add Unit of Work (184) as the concurrency focal point. Keep the Domain Model as POJOs, independent of the EJB container, so logic can be written, run, and tested outside it; if remote access is required, wrap with session beans as Remote Facades (388) — otherwise run the whole application in the web server with no remote calls. For presentation: HTML over rich client, MVC underneath, Struts-style Front Controller (344) with Template View (350). Compare the .NET twin: the Record Set-centric tooling flips the domain choice to Table Module (125) + Table Data Gateway (144) — same method, different answer, because tools are a legitimate force.

## Key Takeaways
1. Decide the domain logic pattern first — it's the central decision that shapes data source, concurrency, and distribution choices.
2. Match data source to domain layer: Gateways for Transaction Script, Table Data Gateway for Table Module, Active Record → Data Mapper (with Unit of Work) as Domain Model complexity grows.
3. Let real tooling weigh in honestly — a strong Record Set environment legitimately favors Table Module even if object purists sneer.
4. Prefer HTML + MVC; pick Page vs. Front Controller by navigation complexity, and run all layers in one process unless forced otherwise (then Remote Facade + DTO).
5. Keep complex domain logic in plain objects (POJOs) independent of container frameworks so it can be tested without the container.
6. Treat stored procedures and web services alike: targeted optimization and integration surface respectively — never the internal structure of your application.
7. Add mediating layers (Application Controller, Service Layer, Data Mapper) only when a base layer's complexity demands it.
8. Adopt continuous integration, TDD, and refactoring regardless of methodology — they're what make architectural decisions reversible when you discover you were wrong.

## Connects To
- **Ch 2**: Organizing Domain Logic — this chapter deliberately repeats and operationalizes its Transaction Script / Table Module / Domain Model discussion.
- **Ch 7**: Distribution Strategies — the one-process preference, Remote Facade + DTO fallback, and First Law of Distributed Object Design all carry forward into the recommendations here.
- **Ch 9–10**: Domain Logic and Data Source patterns — full write-ups of every pattern this decision guide selects among (Transaction Script 110, Domain Model 116, Table Module 125, Service Layer 133, Gateways, Active Record 160, Data Mapper 165).
- **Ch 14 (Web Presentation)**: MVC 330, Page Controller 333, Front Controller 344, Template View 350, Transform View 361, Two Step View 365, Application Controller 379.
