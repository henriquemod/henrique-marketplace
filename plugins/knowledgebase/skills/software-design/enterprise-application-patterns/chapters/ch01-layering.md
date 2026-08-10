# Chapter 1: Layering

## Core Idea
Break an enterprise application into three principal layers — presentation, domain, and data source — with a strict dependency rule (domain and data source never depend on presentation), and keep the layers logical rather than physical unless distribution is forced on you.

## Frameworks Introduced
- **Three Principal Layers**: Fowler's canonical decomposition — Presentation, Domain, Data Source (naming from Brown et al.).
  - When to use: every enterprise application, at some level of separation — even a simple script should separate the three at least into subroutines.
  - How: (1) Put user interaction (display, HTTP/CLI/batch request handling) in the presentation layer. (2) Put the "real point of the system" — calculations, validations, deciding which data source operations to dispatch — in the domain layer. (3) Put communication with databases, messaging systems, transaction managers, and other packages in the data source layer. (4) Scale the separation mechanism with complexity: subroutines → separate classes → separate packages. (5) Enforce the dependency rule: no call from domain or data source into presentation.
  - Why it works / failure mode: each layer is understandable alone, substitutable, and reusable by multiple higher layers — but layering doesn't encapsulate everything (adding one field can cascade through every layer) and each layer adds transformation cost.
- **The Duplication Test for Domain Logic**: an informal test for spotting logic that leaked into the wrong layer.
  - When to use: whenever you can't tell whether some code is domain logic or presentation/data-source logic.
  - How: imagine adding a radically different presentation (e.g., a command-line interface to a Web app) or swapping the data store (relational DB → XML file). Any functionality you'd have to duplicate to do it is domain logic that has leaked into presentation or data source. Move it into the domain layer and expose it as a query (e.g., a Boolean method).
- **Hexagonal Architecture** (Cockburn, referenced): a symmetric alternative — the system is a core surrounded by interfaces to external systems.
  - When to use: as a lens when the "user" is another program (Web service, batch client) and presentation/data source look similar.
  - How: treat everything external as an outside interface. Fowler deliberately keeps his layering asymmetric instead: presentation = a service *you offer* to others; data source = your use of *someone else's* service — the difference in clients changes how you design each interface.

## Key Concepts
- **Layer**: a logical subsystem that uses services of the layer below and hides lower layers from the ones above (mostly-opaque layering).
- **Tier**: like a layer but implying *physical* separation (client machine vs. server); layers need not map to tiers.
- **Presentation layer**: displays information and interprets user/client commands into actions on domain and data source.
- **Domain logic (business logic)**: calculations, validations, and dispatch decisions that are the real point of the system.
- **Data source layer**: communication with systems that carry out tasks for the application — databases above all.
- **Dependency rule**: domain and data source must never call into presentation; presentation-to-data-source shortcuts are impure but often work fine in practice.
- **Rich client**: a Windows/Swing/fat-client UI, as opposed to an HTML browser UI.
- **Complexity boosters** (Coldewey): distribution, explicit multithreading, paradigm chasms (object/relational), multiplatform development, extreme performance needs (>100 tps) — each carries heavy development and maintenance cost.
- **B2C constraint**: when any browser can connect, all processing goes on the server and you serve HTML.

## Mental Models
- Think of layers as a layer cake: each layer rests on the one below, uses its services, and is invisible to it — like FTP over TCP over IP over ethernet.
- Use the "swap a layer" thought experiment (new UI, new data store) to locate leaked domain logic before it multiplies.
- Think of presentation vs. data source as *service you provide* vs. *service you consume* — that asymmetry, not technology, is the real boundary.
- Treat distribution as a cost, not a default: keep all layers in a single process (one node or cloned across a cluster) until forced otherwise.

## Anti-patterns
- **Domain logic embedded in UI screens** (the classic two-tier client-server trap): logic gets duplicated across screens, so simple changes mean hunting through many screens.
- **Domain logic in stored procedures**: limited structuring mechanisms produce awkward code, and proprietary SP languages destroy database-vendor portability.
- **Presentation-layer business rules** (the "red product" example): computing "sales up >10%" in the UI couples a domain decision to one presentation; instead the domain exposes an `improvingSales` Boolean and the presentation only decides *how* to highlight.
- **Splitting layers into separate processes without necessity**: degrades performance and forces Remote Facades and Data Transfer Objects into the design.
- **Splitting domain logic across client and server carelessly**: worst of both worlds — nobody knows where any piece of logic lives. If you must, isolate the client-side piece in a self-contained module runnable on either node.

## Code Examples
(No code in this chapter.)

## Reference Tables

Table 1.1 — Three Principal Layers:

| Layer | Responsibilities |
|---|---|
| Presentation | Provision of services, display of information (Windows or HTML); handling user requests (mouse clicks, keystrokes), HTTP requests, command-line invocations, batch API |
| Domain | Logic that is the real point of the system |
| Data Source | Communication with databases, messaging systems, transaction managers, other packages |

Where to run each layer (synthesized from the chapter's advice):

| Layer | Default node | Exception |
|---|---|---|
| Data source | Server, always | Duplicate onto a powerful client only for disconnected operation (with sync pain) |
| Presentation | Follows UI choice: rich client → client, Web UI → server | Rare cases (X servers, desktop Web server) |
| Domain | Server, for ease of maintenance | Client for responsiveness/disconnection; if split, isolate the client piece in a self-contained module |

## Worked Example
The evolution story: batch systems had no layers — a program manipulated ISAM/VSAM files. '90s client-server tools (VB, PowerBuilder, Delphi) made two-tier data-entry apps trivial with SQL-aware widgets, but domain logic ended up embedded in screens (duplicated, unmaintainable) or in stored procedures (unstructured, vendor lock-in). The OO community's answer was three layers — presentation, domain, data source — but it gained little traction while problems stayed simple. The Web was the seismic shock: business logic buried in a rich client had to be entirely redone for a browser, while a well-designed three-layer system just added a new presentation layer. Java then brought mainstream OO with Web tooling untied from SQL. Lesson: layering pays off exactly when a new presentation arrives.

## Key Takeaways
1. Always separate presentation, domain, and data source — scale the mechanism (subroutines → classes → packages) to the app's complexity, but never skip separation entirely.
2. Enforce one hard rule: domain and data source never depend on presentation.
3. Use the duplication test (add a CLI; swap the DB for XML) to detect leaked domain logic.
4. Layers are logical, tiers are physical — three layers run happily on one laptop.
5. Prefer running everything on the server (favor Web presentation "if you can, rich client if you must"); move logic to the client only for responsiveness or disconnected operation.
6. Keep all code in a single process; don't distribute layers unless absolutely necessary — distribution is a complexity booster with permanent maintenance cost.

## Connects To
- **Ch 2**: the domain layer identified here gets its internal organization (Transaction Script, Domain Model, Table Module).
- **Ch 3**: the data source layer's dominant problem — mapping to relational databases — is developed there.
- **Ch 4**: the presentation layer for the Web (MVC, controllers, views).
- **Ch 7 / Ch 15**: the distribution warning here (Remote Facade 388, Data Transfer Object 401) is elaborated in the distribution strategies chapter and catalog.
