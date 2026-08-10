# Chapter 15: Distribution Patterns

## Core Idea
Any inter-process call is orders of magnitude more expensive than an in-process call — even on the same machine — so remote interfaces must be coarse-grained. Keep your fine-grained object model intact and layer distribution on top of it with a thin facade and serializable data carriers.

## Frameworks Introduced

- **Remote Facade**: Provides a coarse-grained facade on fine-grained objects to improve efficiency over a network.
  - When to use: Whenever you need remote access to a fine-grained object model — most commonly between a presentation and a Domain Model running in different processes. Applies to any inter-process boundary, even two processes on one box. Not needed for in-process access, and rarely needed over Transaction Script (already coarse-grained).
  - How: Keep all complex logic in fine-grained objects collaborating in one process. Add a separate facade object that only translates coarse methods onto them — bulk accessors (one getter/setter replacing many fine-grained accessors), or per-screen load/save methods. Transfer data via serializable copies of domain classes when both sides share them, otherwise via Data Transfer Objects. Prefer few, large facades (one for a moderate app, maybe half a dozen for a large one) with many tiny methods, designed around client usage, not internal structure. Facade methods are the natural seam for security checks (access control lists per method) and transaction demarcation (open, work, commit per call — never hold a transaction across a return to the client). Can be stateless (poolable, better for B2C scale) or stateful (easy Server Session State, but risky at thousands of users).
  - Why it works / failure mode: It works because it decouples network granularity from object granularity — you keep small-object design and pay wire cost only at the boundary. It fails the moment domain logic leaks into it; the mantra is "Remote Facade has no domain logic." You should be able to run the whole application locally without the facades and without duplicating code.

- **Data Transfer Object**: An object that carries data between processes in order to reduce the number of method calls.
  - When to use: Whenever you need to transfer multiple items of data between two processes in a single call. Especially valuable for XML-based communication (encapsulate the painful DOM) and as a shared data carrier flowing across layers.
  - How: A serializable bundle of fields with getters/setters — primitives, strings, dates, or other DTOs — arranged in a simple hierarchy, never the tangled graph of a Domain Model. Deploy the DTO classes on both sides of the wire. Aggregate generously: one DTO for an order carries order, customer, line items, products, delivery info — err toward too much data rather than a second call. Design DTOs around client needs (often one per screen or web page). Use a separate **assembler** object (a Mapper) on the server to build DTOs from domain objects and apply updates back, keeping the domain model independent of interface formats.
  - Why it works / failure mode: It works because latency dominates — one fat call beats many thin ones. The failure mode is version skew: pure binary serialization breaks completely on any structural change (even adding an optional field), so mismatched client/server DTOs kill communication; XML or map-based serialization tolerates drift.

## Key Concepts

- **Bulk accessor**: A single getter/setter on the facade that reads or writes many fine-grained properties in one remote call.
- **Assembler**: A server-side Mapper that creates DTOs from the domain model and updates the model from incoming DTOs, keeping both independent.
- **Marshaling**: Packaging data for transport across process boundaries — part of what makes remote calls so expensive.
- **Facade granularity**: How many facades to have; Fowler prefers very few coarse facades with many small methods over one-per-use-case.
- **Session Facade**: The J2EE pattern that wraps entity beans with session beans; unlike Remote Facade it contains workflow logic — really several Transaction Scripts behind a remote interface, and (Fowler argues) not truly a facade.
- **Service Layer vs. Remote Facade**: A Service Layer coarsens methods for clarity, not network efficiency; it needn't be remote and can return real domain objects. If used both locally and remotely, layer a Remote Facade on top; if only remote and the Service Layer has no application logic, fold them together.
- **Value Object name collision**: The J2EE community's "Value Object" means DTO; Fowler's Value Object (486) is a different pattern entirely.
- **Record Set as DTO**: A set of tabular records is the DTO of a SQL database; useful when client tools bind to it, and pairs naturally with Table Module.
- **Serialization tolerance**: How gracefully a wire format survives a schema change — binary is brittle, XML and dictionary-based forms are forgiving.
- **Synchronous vs. asynchronous distribution**: Remote Facade implies RPC style; message-based async communication can be far more responsive but is outside the book's scope.

## Mental Models

- **First Law of Distributed Object Design: don't distribute your objects.** Design the application as if it were local, then bolt distribution on at a few chosen boundaries with Remote Facade + DTO. Never give fine-grained objects remote interfaces.
- **Think of the facade as skin, not muscle.** Every method is one or two lines that delegate; if a method thinks, the logic belongs in a fine-grained object or a nonremotable Transaction Script.
- **Design the wire interface from the client's seat.** Facade methods and DTO shapes mirror screens and use cases, not the domain's internal structure — two client commands that do the same internal work can legitimately be two facade methods.
- **When in doubt, send more.** Because latency dwarfs bandwidth, over-fetch into the DTO rather than risk a follow-up round trip.

## Anti-patterns

- **Domain logic in the Remote Facade**: The single biggest mistake. It duplicates or strands workflow at the boundary, and the app can no longer run locally without the facades.
- **Fine-grained remote interfaces**: Exposing small objects with small methods remotely multiplies round trips; every remote call carries marshaling, routing, and security cost.
- **Serializing the Domain Model directly**: The web of interconnected objects is hard or impossible to serialize, and it forces the whole model onto the client.
- **Arrays as generic DTOs**: Indices obscure meaning; if you must go schemaless, a dictionary with string keys is better — but an explicit generated class beats both for typed inter-component protocols.
- **Long-lived transactions spanning client round trips**: Never leave a transaction open when a facade call returns; each call is one transaction.
- **Over-featured DTO generators**: Build the generator only as complicated as you need; hand-write the first classes, then let them drive the generator.

## Code Examples

```java
class AlbumServiceBean...
  public AlbumDTO getAlbum(String id) throws RemoteException {
      return new AlbumAssembler().writeDTO(Registry.findAlbum(id));
  }
  public String getAlbumXml(String id) throws RemoteException {
      AlbumDTO dto = new AlbumAssembler().writeDTO(Registry.findAlbum(id));
      return dto.toXmlString();
  }
  public void createAlbum(String id, AlbumDTO dto) throws RemoteException {
      new AlbumAssembler().createAlbum(id, dto);
  }
  public void updateAlbum(String id, AlbumDTO dto) throws RemoteException {
      new AlbumAssembler().updateAlbum(id, dto);
  }
```
- **What it demonstrates**: A Remote Facade in its ideal form — a long list of one-line methods that only delegate to assemblers and the registry, with zero domain logic.

```java
class TrackDTO...
  public Map writeMap() {
      Map result = new HashMap();
      result.put("title", title);
      result.put("performers", performers);
      return result;
  }
  public static TrackDTO readMap(Map arg) {
      TrackDTO result = new TrackDTO();
      result.title = (String) arg.get("title");
      result.performers = (String[]) arg.get("performers");
      return result;
  }
```
- **What it demonstrates**: Map-based serialization that tolerates schema drift — an old client simply ignores fields it doesn't know, instead of failing deserialization as raw binary would.

## Reference Tables

| Decision | Options | Fowler's lean |
|---|---|---|
| Facade granularity | One per use case vs. few coarse facades | Few coarse facades with many tiny methods |
| Facade state | Stateless (poolable) vs. stateful | Stateless for B2C scale; session state via Client/Server/Database Session State |
| DTO scope | One DTO per interaction vs. per request | One if data is largely common; split for divergent requests — no blanket rule |
| Request/response DTOs | Shared class vs. separate | Shared if similar, separate if very different |
| DTO mutability | Immutable vs. mutable | Mutable (easier gradual assembly); immutability arguments stem from Value Object naming confusion |
| Serialization | Binary vs. text (XML) vs. dictionary | Built-in automatic if available; XML/dictionary for tolerance; binary is compact but fragile across versions |
| Related pattern | Session Facade | Contains workflow logic = Transaction Scripts behind a remote interface, not a true facade |

## Worked Example

The album service: a Domain Model of Artist, Album, and Track objects lives inside an EJB container as plain Java objects (they need not be entity beans). `AlbumDTO` and `TrackDTO` flatten the model — artist collapses into a name field on the album DTO, performers become a string array on the track DTO; no artist DTO exists because its data fits on the other two. An `AlbumAssembler` does all mapping: `writeDTO` walks the album, copying title, artist name, and tracks; `createAlbum` looks up artists in a Registry (missing artist = error, a per-use-case decision); `updateAlbum` mutates the existing album in place (other objects hold references to it) but wholesale-replaces track titles and performers. A stateless session bean `AlbumService` is the Remote Facade: paired methods accept either a DTO or an XML string so clients choose their format, and every method is one or two delegating lines. Because the bean holds no logic, JUnit tests instantiate `AlbumServiceBean` directly and run entirely outside the container. The C# rerun of the same example shows the identical layering holds for Web services: .NET auto-serializes the DTOs, Visual Studio generates the WSDL, and the lesson is the layering, not the SOAP — design without distribution, then add Remote Facade + DTO on top.

## Key Takeaways

1. Never ignore distribution cost: an inter-process call is orders of magnitude slower than an in-process call, even on one machine — coarsen every remote interface.
2. Keep domain logic in fine-grained in-process objects; the Remote Facade is a thin skin of one-line delegating methods, and the app must run locally without it.
3. Use DTOs as serializable, hierarchy-shaped data bundles designed around client screens; aggregate more data than asked for to avoid extra round trips.
4. Put mapping in a separate assembler so neither the domain model nor the DTO depends on the other — DTOs can then be code-generated.
5. Choose serialization for tolerance, not just speed: binary breaks on any DTO change; XML or map-based forms survive client/server version skew.
6. Use facade methods as the seams for security checks and one-call-one-transaction demarcation.
7. Testability is a design signal: a logic-free facade lets you test the implementation class in memory without a container.

## Connects To

- **Ch 7 (Distribution Strategies)**: The narrative companion — states the First Law of Distributed Object Design and when to accept distribution boundaries at all.
- **Ch 9 (Domain Logic)**: Remote Facade fronts a Domain Model; Service Layer is the local analogue, and Transaction Script is what Session Facade really wraps.
- **Ch 11 (Object-Relational Behavioral)**: Lazy Load enables the async DTO trick — return a lazy DTO that blocks only on access.
- **Ch 17 (Session State)**: Stateful vs. stateless facades push session data to Client, Server, or Database Session State.
- **Ch 18 (Base Patterns)**: The assembler is a Mapper; Record Set is the tabular DTO; Value Object explains the naming collision; Layer Supertype hosts reflective serialization; Registry supplies domain lookups.
