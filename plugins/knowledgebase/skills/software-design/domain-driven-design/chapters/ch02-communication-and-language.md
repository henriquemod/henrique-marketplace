# Chapter 2: Communication and the Use of Language

## Core Idea

The domain model must become the backbone of a single shared language — spoken, written, and coded — used relentlessly by developers and domain experts alike; every act of translation between dialects blunts communication, hides schisms, and starves knowledge crunching.

## Frameworks Introduced

- **UBIQUITOUS LANGUAGE**: Use the model as the backbone of a language. Commit the team to exercising that language relentlessly in all communication within the team and in the code. Use the same language in diagrams, writing, and especially speech.
  - When to use: On every project where domain experts speak their jargon, developers speak design terms, and a few "bilingual" members bottleneck all information flow — i.e., whenever the language is fractured.
  - How: (1) Build the language's vocabulary from the model: class names, prominent operations, terms for explicit rules, names of applied patterns, and high-level organizing principles; model relationships become the combinatory rules. (2) Iron out difficulties by experimenting with alternative expressions, which reflect alternative models. (3) Refactor the code — renaming classes, methods, and modules — to conform to the new model. (4) Resolve confusion over terms in conversation, the way people agree on the meaning of ordinary words. (5) Recognize that a change in the LANGUAGE **is** a change to the model; when a term's meaning shifts, update diagrams, rename code, even change behavior. (6) Assign watch duties: domain experts object to terms awkward or inadequate for conveying domain understanding; developers watch for ambiguity or inconsistency that will trip up design.
  - Why it works / failure mode: Persistent use forces the model's weaknesses into the open — gaps in the language surface as gaps in the model, driving refinement. It fails when the team tolerates translation: bilingual intermediaries produce inexact translations, concepts get muddled, and different members use the same terms differently without realizing it, yielding unreliable software that doesn't fit together.
- **Modeling Out Loud** (addendum to UBIQUITOUS LANGUAGE): Play with the model as you talk about the system.
  - When to use: In requirements and design discussions, and whenever refining the model — speech is the most-overlooked modeling medium despite humans' genius for spoken language.
  - How: Describe scenarios out loud using the elements and interactions of the model, combining concepts only in ways the model allows. Try successive phrasings until rough edges disappear ("vague and technical" → "verbose" → "A Routing Service finds an Itinerary that satisfies a Route Specification"). Find easier ways to say what you need, then take those new ideas back down to the diagrams and code.
  - Why it works / failure mode: Rough edges are easy to *hear*; like speakers inventing a pidgin, talkers naturally discover and resolve interpretation differences. Fails if people revert to business jargon or technical artifact-talk in speech, so the sharpest domain expressions stay transient and never reach the code.
- **One Team, One Language**: Never split the team into a developer language and a business-expert language.
  - When to use: Whenever someone argues the model is "too abstract for the experts" or that requirements must be collected in separate user terminology.
  - How: Put the core of the model in front of the experts — if sophisticated domain experts don't understand it, the model is wrong. Have experts adopt the evolving language, retrofit important old documents, write use cases in it, and specify acceptance tests with it. Walk through scenarios together using model objects step-by-step as informal tests. Allow technical jargon and deep business jargon as *extensions*, but never as alternative vocabularies for the same domain reflecting distinct models.

## Key Concepts

- **Linguistic divide**: The gap in which experts vaguely describe, developers vaguely understand, and bilingual team members become inexact translation bottlenecks.
- **Fractured language**: A project state where daily-discussion terminology is disconnected from the terminology embedded in the code — the most important product of the project.
- **Model as language backbone**: The model's terms and relationships supply the semantics (words) and combinatory rules (grammar) of the team language.
- **Language change = model change**: Renaming or redefining a term in conversation obligates renaming classes/methods or changing behavior in code.
- **Pidgin**: The task-suited common language people spontaneously invent across language backgrounds — the natural mechanism UBIQUITOUS LANGUAGE harnesses.
- **Extension dialects**: Legitimate technical jargon and deep business jargon that extend the shared language without competing with it.
- **Explanatory model**: A separate, often non-object model (pictures, metaphors, prose) used purely to teach the domain — deliberately broader in scope than the pared-down design model, and deliberately not in UML to avoid false impressions of correspondence with the software.
- **Executable bedrock**: Code is closer to the ground than any document — its behavior never lies — yet names and organization can still mislead; saying the right thing, not just doing it, takes discipline.
- **Document vitality test**: A design document earns its keep only if its terms show up in current conversation and code.

## Mental Models

- Think of the model as a language, not a diagram: vocabulary from class and operation names, grammar from model relationships — fluency comes from speaking it, the way an immersion Spanish class beats paper exercises.
- Use the "hear the rough edges" test when refining: say a scenario aloud in model terms; if the sentence is vague, verbose, or needs technical plumbing-talk, the model (not just the phrasing) needs work.
- Think of diagrams as skeletons of ideas: sketch three to five central objects to anchor a discussion; the code holds the detail, speech and text carry the meaning. The model is not the diagram.
- Use the UBIQUITOUS LANGUAGE as a document health monitor: documents whose terms stop appearing in speech and code are dead — archive them; documents kept alive only by discipline are wasted effort.

## Anti-patterns

- **Two languages on the team**: "Shielding" experts from the model ("too abstract for them") removes the only check that the abstractions are sound and lets distinct models coexist unnoticed.
- **Translation as standard practice**: Developers translating for experts (and for each other) muddles concepts, causes destructive refactoring, and conceals schisms until the software doesn't fit together.
- **The all-encompassing UML diagram**: Comprehensive object-model diagrams are too complete (no one sees the forest) yet leave out the two most important things — what concepts mean and what objects are meant to do.
- **UML as programming language / code generation**: Crucial rules don't fit box-and-line notation; an executable diagram is just another view of the program, and the very meaning of "model" is lost.
- **Documents that don't work for a living**: Persistent documents left behind by the code and language create confusion; keeping an unused document current through sheer will wastes effort.
- **Code-only documentation absolutism**: Code overwhelms with detail; unambiguous behavior is not obvious meaning, and developers aren't the only people who need to understand the model.
- **Conflating explanatory and design models**: Using the teaching model's format (especially UML) for both invites false assumptions that the education aid mirrors the software design.

## Worked Example

**The cargo router dialogs.** Evans stages the same conversation twice — a user and developer discussing what happens when a customs clearance point changes on a cargo's routing plan.

*Scenario 1 (minimal domain abstraction):* The developer answers in mechanism: "delete all the rows in the shipment table with that cargo id," pass origin/destination/clearance point to the Routing Service, keep a Boolean on Cargo to flag that shipment data exists. When the user adds a business nuance — don't reroute if the old clearance point still happens to be right, because every new itinerary costs supporting-plan work — the developer groans and improvises more mechanism: query the table for the old derived clearance point and compare. The user says "Delete the rows? OK, whatever" — the language has excluded them.

*Scenario 2 (model enriched to support discussion):* Same opening, but now the model has **Route Specification** and **Itinerary** as first-class objects. The developer answers in the model: change any attribute of the Route Specification, delete the old Itinerary, ask the Routing Service to generate a new one. When the user raises the same reroute-cost nuance, the enriched language *absorbs* it cleanly: add functionality so that whenever the Spec changes, check whether the current Itinerary still **satisfies** the Route Specification; regenerate only when it doesn't. The whole policy compresses into one precise sentence: an Itinerary is regenerated only when the Route Specification is no longer satisfied.

The payoff: "itinerary" appeared in both dialogs, but only in the second is it an object both parties can discuss precisely and concretely; the "route specification" is discussed explicitly rather than re-described each time as attributes and procedures. The model-based terminology makes the dialog concise and lets the domain expert's intent drive the design decision.

**Coda — the explanatory-model example:** For the same shipping domain, a rigorous class diagram of ports, voyages, and routes leaves the uninitiated cold. A non-UML explanatory drawing — each line representing a port operation, cargo sitting in storage, or cargo on a ship en route — doesn't correspond in detail to the class diagram, but reinforces the key domain points; together the two views teach better than either alone.

## Key Takeaways

1. Commit to one model-based language across speech, diagrams, documents, and code — and treat every language change as a model change requiring code refactoring (rename classes, methods, modules).
2. Exploit speech deliberately: describe scenarios out loud in model terms until they flow; awkwardness you can hear is a model defect you can fix.
3. If sophisticated domain experts don't understand the model, fix the model, not the audience — experts objecting to awkward terms and developers flagging ambiguity are the language's quality controls.
4. Keep diagrams minimal and informal: 3–5 central objects to anchor discussion; write text documents illustrated with selective diagrams rather than diagrams annotated with text.
5. Let documents complement code and speech — never duplicate what code specifies exactly — and judge every document by whether its terms live in current conversation and code; archive the ones that don't.
6. Trust code as the executable bedrock but not blindly: behavior can't lie, yet names and structure can mislead, so write code that *says* the right thing in the same language the team speaks.
7. Use separate, deliberately non-UML explanatory models to teach domain context, keeping everyone conscious that they are not the design model.

## Connects To

- **Ch 1 (Crunching Knowledge)**: UBIQUITOUS LANGUAGE is what makes knowledge crunching non-anemic — translation overhead was the identified killer of the knowledge-rich feedback loop.
- **Ch 3 (Binding Model and Implementation)**: The demand that code express the model transparently is fulfilled by MODEL-DRIVEN DESIGN; requirements become scenarios stated in the LANGUAGE that connect directly to it.
- **Ch 14 (Maintaining Model Integrity)**: This chapter assumes one model in play; BOUNDED CONTEXTs and CONTEXT MAPS govern the legitimate coexistence of multiple models and languages.
- **Ch 16 (Large-Scale Structure)**: Large-scale structures are among the design aspects that live primarily in the LANGUAGE rather than the code.
- **Ch 10 (Supple Design)**: Declarative design pursues the same goal — eliminating discrepancy between what code says and what it does.
- **Extreme Programming**: Evans accepts XP's "code as truth" but rejects code-only documentation; documents should complement, not compete with, code and conversation.
- **Refactoring (Fowler)**: Rename-class/method refactorings are the mechanical arm of language evolution — the LANGUAGE gives renaming its direction.
