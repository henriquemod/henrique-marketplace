# Chapter 18: Base Patterns

## Core Idea
Eleven small, layer-independent patterns that the rest of the catalog builds on: wrappers for external resources, well-known object finders, value semantics, null-safe defaults, and configuration-time linking that together make enterprise code readable, swappable, and testable.

## Frameworks Introduced
- **Gateway**: An object that encapsulates access to an external system or resource.
  - When to use: any awkward interface to something external (messaging, JDBC/SQL, XML APIs) — hardly any downside.
  - How: ask what the application actually needs from the resource, define a simple explicit API for that usage only, translate calls (and error codes → exceptions) inside the Gateway. Keep it minimal and dumb; consider code generation from metadata, or a two-object back-end/front-end split when adaptation is complex.
  - Why it works / failure mode: it localizes resource knowledge (change of resource touches one class) and gives a clean stubbing point for Service Stub. It fails when logic creeps in — a Gateway with business logic is no longer a swap point. Distinct from Facade (written by service author, general use), Adapter (matches an existing interface), Mediator (both sides know the mediator; a wrapped resource never knows its Gateway).
- **Mapper**: An object that sets up communication between two independent objects (subsystems) that must stay ignorant of each other.
  - When to use: only when neither subsystem may depend on the interaction — in practice mostly database mapping (Data Mapper).
  - How: an insulating layer shuffles data between subsystems; since neither side can invoke it, drive it from a third subsystem or make it an observer of one side. Prefer Gateway for everything else — it's simpler.
- **Layer Supertype**: A type that acts as the supertype for all types in its layer.
  - When to use: common features (e.g., Identity Field handling) duplicated across a layer's objects.
  - How: one superclass per kind of object in the layer (multiple supertypes if the layer has multiple kinds); mapping-layer supertypes can rely on the domain supertype existing.
- **Separated Interface**: Defines an interface in a separate package from its implementation.
  - When to use: breaking a dependency — framework calling application code, domain calling Data Mapper, calling another team's code without depending on their APIs.
  - How: interface lives in the client's package (client defines what it needs) or a third package (multiple clients, or interface ownership shouldn't sit with one client); implementation package depends on the interface package, never vice versa. Bind at startup via a knowing third package, or at configuration time via Plugin. An abstract class works too and can carry optional shared behavior.
  - Why it works / failure mode: implementations know their interface but not vice versa, so dependency arrows only point one way. Fails as dogma: an interface for every class is excessive — separate only when you need the break, or refactor to it later.
- **Registry**: A well-known object that other objects can use to find common objects and services.
  - When to use: last resort, when you have no object to navigate from (e.g., need a finder by customer ID) and threading a parameter through call stacks that mostly ignore it is worse.
  - How: static methods as the interface (easy to reach, encapsulate anything), but almost never static mutable fields. Choose implementation by data scope: process-scoped → singleton (immutable data only in multi-threaded apps); thread-scoped → thread-local storage; session-scoped → map keyed by session ID. Prefer an explicit class over a bare map for type safety and discoverability.
- **Value Object**: A small simple object, like money or a date range, whose equality isn't based on identity.
  - When to use: any small, easily created object where field values, not identity, determine equality.
  - How: override equality/hash on field values, pass by value, and make it immutable to kill aliasing bugs (change by replacement, not mutation). Persist with Embedded Value (or Serialized LOB), never as a full record. C# structs give it first-class treatment.
- **Money**: Represents a monetary value.
  - When to use: essentially all monetary calculation — encapsulates rounding and makes multi-currency safe.
  - How: fields for amount (integral or fixed decimal — never floating point) and currency; it's a Value Object, so value-based equals/hash; addition/subtraction assert same currency; multiplication takes an explicit rounding mode; allocation across targets uses an `allocate(ratios)` method that scatters remainder cents instead of multiplying; conversion goes through a convertor object because real exchange rules (e.g., euro-fixing) aren't simple multiplication.
- **Special Case**: A subclass that provides special behavior for particular cases.
  - When to use: the same conditional/null check with the same response appears in many places.
  - How: subclass the expected type (null customer, unknown customer, occupant), override methods with harmless defaults, return it instead of null. Often a flyweight; its methods typically return further Special Cases (unknown customer → unknown bill). Distinguish "missing" from "unknown" with separate cases. Null Object is a special case of Special Case; IEEE 754's NaN/infinities are the canonical example.
- **Plugin**: Links classes during configuration rather than compilation.
  - When to use: behaviors need different implementations per runtime environment (test vs. production key generation, stub vs. real service).
  - How: define the behavior as a Separated Interface, then a single factory reads linking rules from one external text/properties file (interface name → implementation class) and instantiates via reflection at runtime — new configuration without rebuild or scattered conditional factories.
- **Service Stub**: Removes dependence upon problematic services during testing.
  - When to use: a third-party or remote service (tax, credit scoring, pricing) is slow, flaky, or undelivered and blocks tests — a broken test run breaks the development process.
  - How: access the service through a Gateway defined as a Separated Interface, load real vs. stub implementation with Plugin, and keep the stub brutally simple (flat rate → hardcoded exemption → ~10-line dynamic stub with test setup methods). XP's "Mock Object" names the same idea.
- **Record Set**: An in-memory representation of tabular data.
  - When to use: your platform's data-aware UI tooling revolves around it (ADO.NET data sets, JDBC row sets) — then pair with Table Module for domain logic.
  - How: use the vendor-supplied structure that looks exactly like an SQL result but can be built and manipulated by any layer; disconnect it to pass over the network (doubling as a Data Transfer Object), let it act as a Unit of Work with Optimistic Offline Lock on commit; prefer generated explicit interfaces (typed data sets) over string-keyed implicit access.

## Key Concepts
- **Reference object**: An object whose equality rests on identity (system identity or a database key), unlike a Value Object.
- **Aliasing bug**: Two owners share one mutable object; one mutates it and silently changes the other's value — the reason Value Objects must be immutable.
- **Foemmel's Conundrum**: Allocating 5 cents 70/30 loses or gains a penny under any uniform rounding rule — the argument for an allocator over multiplication.
- **Money bag**: Cunningham's object holding monies of multiple currencies that participates in arithmetic and is valued into a currency on demand.
- **Data scope**: Whether Registry data is process-, thread-, or session-global; it changes the implementation, never the static-method interface.
- **Implicit vs. explicit interface**: `aReservation["passenger"]` (generic, stringly, type-losing) vs. `aReservation.passenger` (discoverable, compiler-checked) — Fowler frowns on implicit.
- **Back end / front end Gateway**: Two-object Gateway split: a minimal overlay on the raw resource plus a front end that reshapes the API for the application.
- **Stubbing point**: A deliberate seam (Gateway + Separated Interface + Plugin) where a Service Stub can replace the real dependency.
- **Flyweight Special Case**: One shared immutable Special Case instance serves all uses — unless cases accumulate state (an occupant accrues charges).

## Mental Models
- Choose the wrapper by direction of knowledge: client wraps a resource for its own use → Gateway; author simplifies their own service for everyone → Facade; two subsystems must stay mutually ignorant → Mapper.
- Think of Separated Interface + Plugin + Service Stub as one testing machine: the interface makes the seam, Plugin selects the implementation at configuration time, the stub fills the seam in tests.
- Ask "does equality mean same fields?" — yes → Value Object: make it immutable, override equals/hash, pass it by value.
- Treat a Registry like global state on parole: "guilty until proven innocent" — reach for object references or parameters first, Registry last.
- When multiplying money, name your intent: proportional charge (tax) → multiply with a rounding mode; splitting a sum across accounts → `allocate()`, never repeated multiplication.

## Anti-patterns
- **Floating point for money**: `0.10` summed ten times isn't `1.00` — rounding drift loses pennies; use integral cents or fixed decimal.
- **Null checks everywhere**: The same `if (x != null)` with the same fallback duplicated across the codebase — return a Special Case instead.
- **Conditional-riddled factories**: Environment `if`-logic scattered through many factory methods, forcing rebuilds per deployment configuration — centralize with Plugin.
- **Static mutable fields / mutable process singletons in threaded apps**: Unsubstitutable for testing, and synchronization of shared mutable registries "will drive you into an insane asylum."
- **Interface for every class**: Speculative Separated Interfaces double your classes (plus factories); split only to break a real dependency.
- **Bare map as global holder**: Keys are undiscoverable, unencapsulated, un-refactorable, and untyped — an explicit Registry class beats a dictionary.
- **Business logic in a Gateway**: The Gateway stops being a thin swap/stub point; push complexity to its clients.

## Code Examples
```java
class Money...
   public Money[] allocate(long[] ratios) {
       long total = 0;
       for (int i = 0; i < ratios.length; i++) total += ratios[i];
       long remainder = amount;
       Money[] results = new Money[ratios.length];
       for (int i = 0; i < results.length; i++) {
           results[i] = newMoney(amount * ratios[i] / total);
           remainder -= results[i].amount;
       }
       for (int i = 0; i < remainder; i++) {
           results[i].amount++;
       }
       return results;
   }
```
- **What it demonstrates**: Ratio allocation that distributes leftover cents one-by-one so no penny is ever lost or invented — the fix for Foemmel's Conundrum (`dollars(0.05).allocate([3,7])` → $0.02 + $0.03).

## Reference Tables
| Situation | Base pattern |
|---|---|
| Awkward external API (DB, messaging, XML) | Gateway |
| Two subsystems must not know about each other | Mapper |
| Duplicated behavior across a layer's objects | Layer Supertype |
| Client must call code it shouldn't depend on | Separated Interface |
| Need a well-known place to find finders/services | Registry (last resort) |
| Equality by field values, small object | Value Object |
| Any monetary amount or multi-currency math | Money |
| Same null/conditional check repeated everywhere | Special Case |
| Implementation varies by deployment environment | Plugin |
| Flaky/remote service blocks tests | Service Stub |
| Data-aware UI tools over tabular data | Record Set (+ Table Module) |

| Gateway vs. neighbors | Distinction |
|---|---|
| Facade | Written by the service's author for general use; Gateway written by the client for its use, may mirror the wrapped API |
| Adapter | Matches an implementation to an existing interface; Gateway usually defines a fresh interface (an adapter may live inside one) |
| Mediator | Both parties know the mediator; a wrapped resource never knows its Gateway |
| Mapper | Full mutual ignorance, more machinery — Gateway is the default choice |

## Worked Example
Messaging Gateway (Java): a proprietary EAI service exposes only `int send(String messageType, Object[] args)` with numeric return codes. The Gateway replaces it with `sendConfirmation(String orderID, int amount, String symbol)` — method name says which message, arguments are typed and named, so the compiler finds every caller when a message changes. Internally it packs the args array, calls a protected `doSend`, and translates return codes into Java exceptions: `NULL_PARAMETER` → `NullPointerException` (unchecked programmer error), any other non-success → `IllegalStateException`; `UNKNOWN_MESSAGE_TYPE` can't escape because clients only call explicit methods. `doSend` exists purely as a test seam: `MessageGatewayStub` overrides it to validate messages in memory and count sends, so `testSendNullArg` asserts the exception and that zero messages left the building — no messaging service required. Clients reach the gateway through a well-known Environment (Registry), switchable to the stub at test setup or via Plugin.

## Key Takeaways
1. Wrap every external resource in a client-owned Gateway — it costs almost nothing and buys readability, swap-ability, and a stubbing point.
2. Build the test seam as a stack: Gateway defined as a Separated Interface, implementation chosen by Plugin from one config file, Service Stub loaded in test mode — no rebuilds, no scattered conditionals.
3. Make Value Objects immutable and equality field-based; mutable shared values breed aliasing bugs.
4. Never compute money in floating point; use a Money class with currency-aware arithmetic, explicit rounding on multiply, and `allocate()` for splitting sums.
5. Replace repeated null/conditional checks with a Special Case subclass whose overrides return harmless defaults (and further Special Cases).
6. Treat Registry as guilty-until-proven-innocent global data: static-method interface, scope-appropriate implementation, only after references and parameters lose.
7. Don't create Separated Interfaces speculatively — split when a dependency must break; the refactoring is cheap later.

## Connects To
- **Ch 9 (Domain Logic)**: Record Set is the data structure Table Module organizes logic around.
- **Ch 10 (Data Source)**: Mapper generalizes Data Mapper; Layer Supertype hosts Identity Field handling; Row Data Gateway/Table Data Gateway are Gateways specialized for databases.
- **Ch 11 (Object-Relational Behavioral)**: A disconnected Record Set can act as a Unit of Work.
- **Ch 12 (Object-Relational Structural)**: Value Object/Money persist via Embedded Value or Serialized LOB.
- **Ch 15 (Distribution)**: A serialized Record Set doubles as a Data Transfer Object; note the Value Object vs. J2EE "value object" (= DTO) name clash.
- **Ch 16 (Offline Concurrency)**: Committing a disconnected Record Set uses Optimistic Offline Lock.
