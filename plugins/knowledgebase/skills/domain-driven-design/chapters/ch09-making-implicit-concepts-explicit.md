# Chapter 9: Making Implicit Concepts Explicit

## Core Idea
Deep models are built by recognizing concepts that are implicit in conversation, awkward code, or expert contradictions, and promoting them to explicit objects and relationships in the model. Beyond obvious "things," three less obvious categories — constraints, processes, and specifications — can be made explicit to sharpen a design.

## Frameworks Introduced
- **LISTEN TO LANGUAGE**: When domain experts use vocabulary that is nowhere in the design, treat it as a warning sign — and an opportunity to improve the model.
  - When to use: Experts have a term that succinctly states something complicated, correct your word choice, or their puzzled looks vanish when you use a particular phrase.
  - How: (1) Treat the new word as a lead, not an instant object ("nouns are objects" is not the point). (2) Follow up with conversation and knowledge crunching to carve out a clean concept. (3) Add it to the model with explicit objects/relationships. (4) Refactor code to match; the UBIQUITOUS LANGUAGE expands.
  - Why it works / failure mode: Experts' vocabulary encodes years of distilled domain knowledge, so importing a term imports its structure. Fails when you mechanically objectify every noun without crunching what the term actually means.

- **SCRUTINIZE AWKWARDNESS**: Dig where the design is most awkward — where procedures do complicated things that are hard to explain and every new requirement adds complexity.
  - When to use: Objects are doing all the work but responsibilities feel forced; a missing concept is suspected but no name has surfaced.
  - How: (1) Locate the clumsiest area. (2) Actively engage a domain expert; propose candidate models on a whiteboard. (3) Watch for discomfort or recognition on the expert's face as validation. (4) Iterate sketches until the model mirrors how the business actually thinks (e.g., "interest earned" vs. "payment" as separate postings).
  - Why it works / failure mode: Awkwardness is usually the friction of a missing concept pushing against the wrong decomposition. Fails if you settle for shuffling responsibilities ("you just moved it from one place to another") instead of finding the business's own concept.

- **CONTEMPLATE CONTRADICTIONS**: Use apparent contradictions between expert statements (or within one expert's statements) as clues to deeper models.
  - When to use: Two factual statements by experts seem irreconcilable after variations in terminology and misunderstandings are filtered out.
  - How: Ask how both statements could be true of the same external reality (Galileo's dropped-ball thought experiment reconciling a "stationary" Earth with Copernican motion). Not every contradiction must be reconciled (Ch 14), but contemplating the reconciliation is revealing either way.

- **READ THE BOOK**: Mine the literature of the domain for fundamental concepts and conventional wisdom before reinventing them.
  - When to use: Always worth doing; essential when domain experts are unavailable or disengaged.
  - How: (1) Find an introductory text in the field (accounting, finance, etc.). (2) Extract its system of well-defined concepts. (3) Crunch with your own experts to distill the relevant part into an object model. (4) Optionally consult software-oriented sources such as Fowler's *Analysis Patterns* for starting points, not off-the-shelf answers.

- **EXPLICIT CONSTRAINTS**: Factor implicit invariants into named methods, then into their own objects when they outgrow their host.
  - When to use: Warning signs — (1) evaluating the constraint needs data that doesn't fit the object's definition; (2) related rules are duplicated across objects that aren't otherwise a family; (3) conversation revolves around the constraints but they're buried in procedural code.
  - How: First factor the constraint into a separate method with an intention-revealing name (e.g., `constrainedToCapacity`); if it still distorts the host, promote it to an explicit object or set of objects (e.g., the Ch 1 Overbooking Policy class).

- **PROCESSES AS DOMAIN OBJECTS**: Represent domain-meaningful processes explicitly — as a SERVICE, or as STRATEGY objects when there are multiple ways to carry the process out.
  - When to use: Litmus test — is this something domain experts talk about, or just computer-program mechanism? Only the former belongs in the model.
  - How: A single well-defined process → SERVICE encapsulating the algorithm (e.g., Routing Service). Multiple alternative processes → each algorithm becomes a STRATEGY object; choosing a process becomes choosing an object (Ch 12).

- **SPECIFICATION**: Create explicit predicate-like VALUE OBJECTS for specialized purposes. A SPECIFICATION is a predicate that determines if an object does or does not satisfy some criteria.
  - When to use: Boolean test methods outgrow simple forms like `isOverdue()`; a rule (e.g., `isDelinquent()`) drags in grace periods, account status, and payment history, threatening to swamp the host object's basic meaning — yet moving it to the application layer would strip rules from the domain.
  - How: (1) Factor the truth test into its own VALUE OBJECT with an `isSatisfiedBy(candidate)` method. (2) Give it the context it needs at construction (e.g., evaluation date) rather than coupling the evaluated object to those sources; a FACTORY can configure it. (3) Use one consistent concept for its three roles: validation, selection/querying, and building to order. (4) Combine simple SPECIFICATIONS with logical operators when rules get complex (Ch 10).
  - Why it works / failure mode: Borrows the logic-programming idea of combinable predicates without the cost of implementing full logic-in-objects (a major undertaking that has derailed projects). Fails when pushed toward a general rules engine — the value is in specialized, intention-revealing tests.

## Key Concepts
- **Implicit concept**: A domain idea hinted at in discussion or latent in the design but not represented by any explicit model element.
- **Predicate**: A function evaluating to true/false, combinable with AND/OR — the logic-programming notion SPECIFICATION borrows in object form.
- **Validation**: Using a SPECIFICATION to test one object against criteria so a client can act on the result.
- **Selection (querying)**: Using a SPECIFICATION to pick the subset of a collection satisfying criteria — same concept as validation, different implementation (often SQL via a REPOSITORY).
- **Building to order (generating)**: Using a SPECIFICATION to describe objects not yet present, constraining a generator's products without dictating how they're produced.
- **Double dispatch (for queries)**: `repository.selectSatisfying(spec)` delegates to `spec.satisfyingElementsFrom(repository)`, keeping SQL in the REPOSITORY while the SPECIFICATION owns the rule's declaration.
- **ASSERTION (preview)**: A stated post-condition — e.g., the packer's contract that every Drum's ContainerSpecification is satisfied at the end of `pack()` (detailed in Ch 10).
- **Intention-revealing constraint method**: A constraint factored into a named method so the rule becomes a discussable, named thing with room to grow.
- **MODEL-DRIVEN prototype**: A crude but rule-honoring implementation behind a well-characterized interface, used to unblock parallel work.

## Mental Models
- **Treat missing vocabulary as a bug in the model**: when developers and experts both use a term the design lacks, that's a doubly strong warning — and a concrete refactoring target.
- **Think of awkwardness as the friction of a missing concept**: the place where every new requirement adds complexity is where to dig.
- **Think of a SPECIFICATION as a fighter-jet spec**: it states what the product must satisfy (Mach 2, 1800-mile range) without being the design; validation, querying, and generation are the same spec worn three ways.
- **Use experimentation as the primary discovery mechanism**: expect to follow half a dozen conversational leads per keeper and replace even the keeper later; avoiding missteps yields lower-quality results based on less experience.

## Anti-patterns
- **Moving rules to the application layer to "save" a swelling domain class**: leaves a dead data object behind; the domain code no longer expresses the model.
- **Full logic-programming-in-objects**: seductive but a major undertaking; general rule engines communicate intent less than specialized SPECIFICATIONS and have derailed projects.
- **"Nouns are objects" literalism**: hearing a new word yields a lead to crunch, not an automatic class.
- **Constraints buried in case logic**: rules that dominate requirements conversations but hide in procedural code can't be discussed, named, or grown.
- **Table structure leaking into the domain layer**: an `asSQL()` on a SPECIFICATION duplicates mapping knowledge; changes must then be tracked in multiple places.
- **Getting attached to your own model ideas**: a modeler/designer who can't discard concepts blocks the successive refactorings that produce depth.

## Code Examples
```java
class DelinquentInvoiceSpecification extends InvoiceSpecification {
   private Date currentDate;
   // An instance is used and discarded on a single date
   public DelinquentInvoiceSpecification(Date currentDate) {
      this.currentDate = currentDate;
   }
   public boolean isSatisfiedBy(Invoice candidate) {
      int gracePeriod = candidate.customer().getPaymentGracePeriod();
      Date firmDeadline = DateUtility.addDaysToDate(candidate.dueDate(), gracePeriod);
      return currentDate.after(firmDeadline);
   }
}
```
- **What it demonstrates**: A SPECIFICATION as a small VALUE OBJECT — the delinquency rule lives in the domain layer, carries its own context (evaluation date), and can test any Invoice without coupling Invoice to customer-account policy.

## Reference Tables

Chemical warehouse container SPECIFICATIONS (validation rules made explicit before writing the packer):

| Chemical | Container Specification |
|---|---|
| TNT | Armored container |
| Sand | (none) |
| Biological Samples | Must not share container with explosives |
| Ammonia | Ventilated container |

## Worked Example
**Earning interest the hard way (investment tracking).** Before: a nightly batch script iterates Assets, calling `calculateInterestForDate()`, then passes each amount plus a ledger name to an accounting SERVICE; a parallel pass handles fees. The Interest Calculator grows unmanageable — especially the "special cases" of off-schedule payment. The developer probes her expert for a name for "interest due but unpaid within an accounting period." The expert's reply is the pivot: "We don't really do it like that — the interest earned and the payment are quite separate postings." A first sketch separating Payment merely relocates the problem ("you just moved it from one place to another"), but it triggers the expert to explain **accrual basis accounting**: each day (or per schedule) an interest *accrual* posts to a ledger; payments post separately; fees work identically against a different ledger. After: each Asset gets `calculateAccrualsThroughDate()`, returning a collection of Accruals, each knowing its ledger; the script just posts them. Payoffs: "accrual" enters the UBIQUITOUS LANGUAGE; accrual is decoupled from payment; ledger knowledge moves from script to domain layer; fee/interest duplication collapses into one accrual concept; new fee and interest variations become new Accrual Schedules. Because the Calculators were loosely coupled, the refactoring took about a day. The parallel "by the book" scenario shows the fallback: with a disengaged expert, the same developer finds "accrual basis accounting" in an introductory accounting text and reaches a somewhat shallower but still improved model — and earns the expert's attention by asking better questions.

## Key Takeaways
1. When experts use a term absent from the design, chase it — carving that concept into the model routinely yields cleaner designs and more precise conversations.
2. Dig at the most awkward part of the design; propose models to experts and watch for recognition or discomfort rather than waiting for the concept to surface on its own.
3. Expert contradictions are clues: ask how both statements could describe the same reality before dismissing either.
4. Read the domain's literature — an introductory textbook can hand you a coherent, deeply considered concept system for free.
5. Model constraints explicitly: named method first, dedicated object when the rule needs data, breeds duplication, or dominates conversation while hiding in code.
6. Make a domain process explicit (SERVICE or STRATEGY) only if experts talk about it; keep pure program mechanism hidden.
7. Reach for SPECIFICATION when boolean rules outgrow test methods — one concept unifies validation, selection, and building to order, keeping rules in the domain layer.
8. A crude MODEL-DRIVEN prototype behind a SPECIFICATION-backed interface (the warehouse packer) unblocks parallel teams and makes final integration trivial.

## Connects To
- **Ch 1**: The Overbooking Policy is the canonical explicit-constraint object reviewed here.
- **Ch 2**: LISTEN TO LANGUAGE is the discovery engine that feeds the UBIQUITOUS LANGUAGE.
- **Ch 3**: MODEL-DRIVEN DESIGN demands each explicit concept have a faithful implementation (the Bucket refactoring, the SQL placement choices).
- **Ch 8**: Making concepts explicit is how you set up breakthroughs; usually several explicit concepts accumulate before things snap into focus.
- **Ch 10**: Extends SPECIFICATION with composite operators, and develops ASSERTIONS and declarative style previewed by the packer contract.
- **Ch 11**: "Read the Book" applied to software literature — Fowler's *Analysis Patterns* as a source of starting points.
- **Ch 12**: STRATEGY (GoF) reinterpreted as a domain pattern for processes with multiple variants.
- **Ch 14**: Deciding which contradictions to reconcile and which to leave in place across contexts.
- **GoF patterns / Fowler**: SPECIFICATION was developed with Martin Fowler (Evans and Fowler 1997); REPOSITORY-with-SPECIFICATION implementation issues appear in Fowler 2002.
