# Cheatsheet — GoF Design Patterns

## Select by what must vary (Table 1.2, condensed)
| You want to vary… | Pattern |
|---|---|
| families of product objects | Abstract Factory |
| how a composite object gets created | Builder |
| subclass of object instantiated | Factory Method |
| class of object instantiated | Prototype |
| the sole instance of a class | Singleton |
| interface to an object | Adapter |
| implementation of an object | Bridge |
| structure and composition of an object | Composite |
| responsibilities without subclassing | Decorator |
| interface to a subsystem | Facade |
| storage costs of objects | Flyweight |
| how/where an object is accessed | Proxy |
| object that can fulfill a request | Chain of Responsibility |
| when and how a request is fulfilled | Command |
| grammar and interpretation of a language | Interpreter |
| how an aggregate's elements are accessed | Iterator |
| how and which objects interact | Mediator |
| what private state is stored outside, and when | Memento |
| number of dependents; how they stay current | Observer |
| states of an object | State |
| an algorithm | Strategy |
| steps of an algorithm | Template Method |
| operations applicable without changing classes | Visitor |

## Diagnose by cause of redesign (Ch 1)
| Symptom | Reach for |
|---|---|
| `new ConcreteClass` scattered in client code | Abstract Factory, Factory Method, Prototype |
| hard-coded dependence on specific operations | Chain of Responsibility, Command |
| platform/API dependence | Abstract Factory, Bridge |
| clients know object representation | Abstract Factory, Bridge, Memento, Proxy |
| objects depend on changeable algorithms | Builder, Iterator, Strategy, Template Method, Visitor |
| tight coupling / dense mass | Abstract Factory, Bridge, Chain, Command, Facade, Mediator, Observer |
| subclass explosion to extend | Bridge, Chain, Composite, Decorator, Observer, Strategy |
| can't modify a class (no source / too many subclasses) | Adapter, Decorator, Visitor |

## Look-alike disambiguation (decision rules)
- **Adapter vs. Bridge**: existing incompatible interfaces, after design → Adapter. Planned interface/implementation split, before design → Bridge. "Adapter makes things work after they're designed; Bridge before."
- **Adapter vs. Decorator vs. Proxy vs. Facade**: changes the interface → Adapter. Same interface, adds responsibilities → Decorator. Same interface, controls access → Proxy. *New, simpler* interface over many classes → Facade.
- **Composite vs. Decorator**: representation of many-as-one → Composite. Embellishment without subclassing → Decorator. Together: decorator is a Leaf to the composite; composite is a ConcreteComponent to the decorator.
- **Strategy vs. State**: client picks the algorithm → Strategy. Object switches its own behavior as state changes → State. An object has one state but many strategies.
- **Strategy vs. Template Method**: vary the *whole* algorithm at run-time by delegation → Strategy. Vary *steps* at compile time by inheritance → Template Method.
- **Strategy vs. Decorator**: change the guts → Strategy. Change the skin → Decorator.
- **Mediator vs. Observer**: centralize the interaction (readable flow, heavier hub) → Mediator. Distribute it (reusable pieces, hard-to-trace web) → Observer.
- **Mediator vs. Facade**: multidirectional cooperation, colleagues know the hub → Mediator. Unidirectional convenience, subsystem unaware → Facade.
- **Command vs. Chain**: known binding sender→receiver as an object → Command. Unknown handler found by forwarding → Chain of Responsibility.
- **Abstract Factory vs. Builder vs. Prototype vs. Factory Method**: family consistency → AF. Stepwise assembly, product at end → Builder. Run-time registration / vary-by-value → Prototype. Just defer the class choice to subclasses → Factory Method.
- **Visitor vs. operations-in-elements**: element classes stable, operations growing → Visitor. Element classes growing → keep operations in the elements.

## Thresholds & defaults
- Default reuse mechanism: **composition**, not inheritance; designs "are often made more reusable (and simpler) by depending more on object composition."
- Start creation with **Factory Method**, "evolve toward the other creational patterns" where flexibility proves needed.
- Interpreter only for **simple grammars** + non-critical efficiency; else parser generators.
- Flyweight requires **all five** applicability conditions — treat as a checklist, not a vibe.
- Apply any pattern **only when its flexibility is actually needed** — patterns add indirection and cost performance.
- Delegation "only when it simplifies more than it complicates" — best in stylized, patterned form.

## Tells & smells
- Long `switch`/conditional on a *type code* → State (if state-driven) or Strategy (if behavior-selection); "code containing many conditional statements often indicates the need to apply the Strategy pattern."
- Class hierarchy multiplying along two axes (WindowType × Platform) → Bridge.
- Subclasses named like feature combinations (`BorderedScrollableTextView`) → Decorator.
- Do-nothing creator subclasses proliferating → replace Factory Method with Prototype.
- A widget/colleague that can't be reused because it names its siblings → Mediator.
- Every new analysis/report touches every node class → Visitor.
- `SELECT`-like read of another object's internals to save/restore it → Memento.
- Request sender that must not know its receiver → Chain (dynamic set) or Command (bound object).

## The two principles (recite before designing)
1. **Program to an interface, not an implementation.**
2. **Favor object composition over class inheritance.**
