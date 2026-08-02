# Chapter 3: Binding Model and Implementation

## Core Idea
A domain model is worthless unless it directly shapes the running code: demand a single model that serves both analysis and design, and keep the people who model and the people who code from ever fully separating.

## Frameworks Introduced
- **MODEL-DRIVEN DESIGN**: Design a portion of the software system to reflect the domain model in a very literal way, so that mapping is obvious. Revisit the model and modify it to be implemented more naturally in software, even as you seek to make it reflect deeper insight into the domain. Demand a single model that serves both purposes well, in addition to supporting a robust UBIQUITOUS LANGUAGE.
  - When to use: On any complex project where a domain model exists (or should) — whenever you find an "analysis model" living apart from the design, or code whose classes don't correspond to domain concepts.
  - How:
    1. Discard the analysis-model/design-model dichotomy; search for one model that serves both.
    2. Make each design object play a conceptual role described in the model; draw terminology and responsibility assignments straight from the model.
    3. When the model is impractical to implement, change the model. When the model doesn't faithfully express the domain, change the model. Iterate modeling and design as a single loop.
    4. Treat code changes as model changes — ripple them back through the language, diagrams, and the rest of the project's activities.
    5. Work in a paradigm with tool support for direct analogs to model concepts (object-oriented programming for most domains; logic programming like Prolog also fits; plain procedural C mostly doesn't).
  - Why it works / failure mode: One model means the design is a direct outgrowth of carefully crunched knowledge, so code inherits the model's communicativeness and insight flows both ways. It fails when the binding weakens either side — a model fatally compromised by technical concerns, or a clumsy design that parrots domain ideas while ignoring software design principles. Both signal you need a *different* model, not a looser mapping.
- **HANDS-ON MODELERS**: Any technical person contributing to the model must spend some time touching the code, whatever primary role he or she plays on the project. Anyone responsible for changing code must learn to express a model through the code. Every developer must be involved in some level of discussion about the model and have contact with domain experts.
  - When to use: Whenever roles on a team separate modeling/analysis from programming — architects who don't code, coders excluded from model discussions, models delivered as handoff artifacts.
  - How:
    1. Never forbid modelers from programming; have them provide example code and close support so the model's intent survives the handoff.
    2. Route implementation feedback (e.g., a model construct that is wildly inefficient on the platform) back to the model quickly, while small changes can still fix it.
    3. Make programmers accountable for the model: teach them that refactoring code *is* changing the model, so careless refactoring weakens it.
    4. Keep everyone exchanging model ideas through the UBIQUITOUS LANGUAGE; specialized roles are fine, but never split the coupled tasks of modeling and implementation.
  - Why it works / failure mode: Overall design quality is hypersensitive to fine-grained implementation decisions; programmers are modelers whether anyone likes it or not. Ivory-tower modeling fails twice — intent is lost in handoff, and feedback arrives months too late — leaving developers no choice but to ship working software without the model.

## Key Concepts
- **Analysis model**: A model produced purely to understand the business domain, deliberately excluding implementation concerns — and therefore usually impractical as a design and abandoned once coding starts.
- **Single model**: One model that applies to a particular part of the system across all activities, from requirements analysis to code (different subsystems may have different models — see Ch 14).
- **Modeling paradigm**: A programming style (objects, logic) whose tooling lets you create direct, literal analogs of model concepts in code.
- **Analysis/design divide**: The "deadly divide" where insight gained in analysis never feeds the design and implementation discoveries never refine the model.
- **User model vs. design model**: A second harmful model pair — a UI that superimposes an illusion of a different model than the implementation confuses users unless the illusion is perfect.
- **Letting the bones show**: Revealing the domain model's structure to users, giving them predictable behavior and access to the software's real power.
- **Programmers are modelers**: Since code is an expression of the model, every code change is a model change — refactoring either strengthens or weakens the model.
- **Software development is all design**: The manufacturing metaphor (skilled engineers design, laborers assemble) fails for software; there is no low-skill assembly phase to hand a model off to.

## Mental Models
- Think of the astrolabe as the ideal: a mechanical *implementation* of a model of the sky. Tightly relating code to an underlying model gives the code meaning and keeps the model relevant.
- Use the "two roads to the same ruin" test: a meticulously modeled-then-ignored system and a never-modeled hacked system end up equally bloated and unreadable. A paper model that doesn't drive code buys you nothing over no model at all.
- Think of modeling and coding as one iterative loop, not phases: impractical-to-implement and unfaithful-to-the-domain are both grounds to replace the model.
- Use the "explains its actions" test: software lacking a concept at the foundation of its design is, at best, a mechanism that does useful things without explaining why.

## Anti-patterns
- **Separate analysis and design models**: Most knowledge crunched during analysis is lost when developers invent new abstractions for the design; the mapping between the two becomes impossible to maintain, and correctness becomes suspect.
- **Wall-size "correct" models with no borders**: A faithful web of associations that doesn't translate into storable, transactional units gives no guide to implementation — the team abandons it for an ad hoc design.
- **Ivory-tower modeler (hands-off modeling)**: Intent is lost in handoff and platform feedback arrives too late; the model decays into a mere data structure even when partially used.
- **Imperfect UI illusions**: Internet Explorer presents Favorites as named bookmarks but implements them as files, so filename rules leak out as baffling errors and silent data mangling. Either expose the real model or genuinely implement the illusion's model.
- **Fancy data structures instead of models**: Using objects only to organize code — complex types that hold data but capture none of the domain's active behavior or conceptual connections.

## Code Examples
```java
abstract class AbstractNet {
    private Set rules;
    void assignRule(LayoutRule rule) {
        rules.add(rule);
    }
    Set assignedRules() {
        return rules;
    }
}

class Net extends AbstractNet {
    private Bus bus;
    Set assignedRules() {
        Set result = new HashSet();
        result.addAll(super.assignedRules());
        result.addAll(bus.assignedRules());
        return result;
    }
}
```
- **What it demonstrates**: Once "bus" and "net" are explicit model concepts, the core rule-assignment behavior the scripts strained to fake becomes almost trivial code.

## Worked Example
**PCB layout rules: from procedural scripts to MODEL-DRIVEN DESIGN.** PCB engineers think in *buses* — natural groupings of 8/16/256 nets sharing layout rules — but the layout tool only knows individual nets, tens of thousands of them.

*Before (mechanistic)*: Engineers wrote scripts that exploit a net-naming convention: sort the net list file, string-match lines against the bus name prefix, and append a rule row per matching net to the rules file. It works for one operation, but the bus exists only by inference through sorts and string matches. Dozens of such scripts accumulated; a different file format means starting over; the only possible test is end-to-end file-in/file-out comparison; every new capability is paid for "every inch."

*After (model-driven)*: Make the experts' concepts explicit — `Bus`, `Net` (both under `AbstractNet`), `LayoutRule`. `assignRule()` lives on the abstraction; `Net.assignedRules()` combines its own rules with its bus's. Around this core: a Net List import service and a Net Rule export service, a Net Repository and Bus Repository for access by name, and an Inferred Bus Factory that applies the naming convention *once*, at the edge, to group imported nets into buses. A façade method (`assignBusRule(busName, ruleType, parameter)`) serves any UI or the legacy file interface. Crucially, `Bus` is not conceptually dependent on name-based recognition, so its unit tests aren't either — the central behavior (`testBusRuleAssignment`) is tested directly with JUnit. With one operation the script was arguably as practical; with the real 20+ operations the model-driven design scales, accommodates rule-combination constraints, and stays testable. And it wouldn't emerge in one step — it takes several iterations of refactoring and knowledge crunching.

## Key Takeaways
1. Demand one model that serves analysis and design; if it fails either duty, search for a new model rather than tolerating a mapping between two models.
2. Make the code-to-model correspondence literal: model terms become class names, model responsibilities become methods, and code changes ripple back into the model.
3. Choose an implementation paradigm with tool support for the model (objects for most domains); procedural code can only encode steps, not concepts.
4. Explicit concepts beat inferred ones: reifying "bus" turned fragile string-matching scripts into trivial, unit-testable domain logic.
5. Don't superimpose a fake model in the UI — either let the domain model's bones show or truly implement the model users expect.
6. Modelers must touch code and coders must engage the model; separating the two loses model intent in handoff and starves the model of implementation feedback.
7. Programmers are modelers whether anyone likes it or not — structure the project so they do good modeling work.

## Connects To
- **Ch 1 (Crunching Knowledge)**: The PCB nets example continues from Ch 1; knowledge crunching supplies the concepts a MODEL-DRIVEN DESIGN makes literal in code.
- **Ch 2 (Communication and the Use of Language)**: The UBIQUITOUS LANGUAGE is the channel binding developers, experts, and code around the single model.
- **Ch 4–6 (Part II)**: The building blocks (ENTITIES, VALUE OBJECTS, SERVICES, REPOSITORIES, FACTORIES — repositories and factories already appear in this chapter's example) are the design techniques that let code express a model effectively.
- **Ch 13 (Refactoring Toward Deeper Insight)**: The single iterative loop of refining model, design, and code is developed into a full refactoring discipline.
- **Ch 14 (Maintaining Model Integrity)**: "Only one model per context" — BOUNDED CONTEXTS govern where a single model applies when subsystems need different models.
- **Extreme Programming**: Agile roles are compatible with HANDS-ON MODELERS; what breaks MODEL-DRIVEN DESIGN is separating modeling from implementation, not role specialization.
