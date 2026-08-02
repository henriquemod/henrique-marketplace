# Glossary — A Philosophy of Software Design

**abstraction** — a simplified view of an entity that omits unimportant details; fails by including unimportant details or omitting important ones (Ch 4)

**change amplification** — a seemingly simple change requires modifications in many places; first symptom of complexity (Ch 2)

**classitis** — the belief that "classes are good, so more classes are better"; many small classes multiply interfaces and boilerplate into system-level complexity (Ch 4)

**cognitive leverage** — consistency lets you learn a pattern once and apply that knowledge everywhere it appears (Ch 17)

**cognitive load** — how much a developer must know to complete a task; second symptom of complexity (Ch 2)

**complexity** — anything related to the structure of a software system that makes it hard to understand and modify; weighted by how often developers touch each part (Ch 2)

**conceptual overlap** — two pieces of code fit one simple higher-level category; a signal to combine them (Ch 9)

**conjoined methods** — you can't understand one method's implementation without reading another's (Ch 9)

**consistency** — similar things are done in similar ways, dissimilar things in different ways (Ch 17)

**context object** — a per-instance object holding system-global state, passed only through constructors; replaces pass-through variables (Ch 7)

**critical path** — the minimum code that must execute in the most common case (Ch 20)

**cross-module comment** — documents a design decision spanning multiple classes; lives in a central place with pointer comments at each site (Ch 13)

**death by a thousand cuts** — many small inefficiencies with no single high-impact fix (Ch 20)

**decorator (wrapper)** — extends an object with a similar API, mostly forwarding; usually shallow (Ch 7)

**deep module** — powerful functionality behind a simple interface; maximize functionality per unit of interface (Ch 4)

**define errors out of existence** — redefine API semantics so the error case becomes normal behavior (Ch 10)

**dependency** — code that can't be understood or modified in isolation; a root cause of complexity (Ch 2)

**design it twice** — sketch 2–3 radically different alternatives for every major design decision before committing (Ch 11)

**designNotes file** — central file of labeled cross-module topics, referenced by pointer comments (Ch 13, Ch 16)

**dispatcher** — same signature as its targets but real functionality: selecting which method handles the task; not a pass-through (Ch 7)

**event-driven programming** — handlers invoked indirectly via registration, hiding control flow; inherently obscure (Ch 18)

**exception aggregation** — one handler high in the stack handles exceptions from many sites (Ch 10)

**exception masking** — detect and handle a condition at a low level so higher levels never see it (Ch 10)

**false abstraction** — omits details that are important to users; appears simple but isn't (Ch 4, Ch 6)

**general-purpose vs special-purpose** — broad-range mechanism vs today-only code; keep them separated (Ch 6, Ch 9)

**implementation comment** — inside a method; explains what and why, never how (Ch 13)

**implementation inheritance** — parent supplies method bodies; creates dependencies and information leakage across the hierarchy (Ch 19)

**information hiding** — design decisions embedded in a module's implementation, invisible in its interface (Parnas) (Ch 5)

**information leakage** — one design decision is reflected in multiple modules, coupling their changes (Ch 5)

**interface (formal + informal)** — everything a developer must know to use a module; signatures plus behavior/constraints only comments can convey (Ch 4)

**interface comment** — defines the abstraction: behavior, args, return, side effects, exceptions, preconditions (Ch 13)

**interface inheritance** — parent defines signatures only; multiple implementations deepen the interface (Ch 19)

**invariant** — a property that is always true, cutting special cases (Ch 17)

**investment mindset** — spend 10–20% of time continually on design; pays back within months (Ch 3, Ch 21)

**just crash** — for rare unhandleable errors, print diagnostics and abort rather than propagate (Ch 10)

**modular design** — dividing a system into relatively independent modules so working on one needs no knowledge of others' internals (Ch 1)

**module** — any unit with an interface and an implementation: class, method, subsystem, service (Ch 4)

**obscurity** — important information is not obvious; a root cause of complexity (Ch 2)

**obvious code** — readable quickly with correct first guesses about behavior; judged by the reader, not the writer (Ch 18)

**pass-through method** — does nothing but forward arguments to a similar-signature method (Ch 7)

**pass-through variable** — threaded through a chain of methods that never use it (Ch 7)

**pull complexity downward** — the implementer takes extra work so users have a simple interface (Ch 8)

**red flag** — a symptom that code is probably more complicated than it needs to be (Ch 1)

**shallow module** — interface complex relative to the functionality it provides (Ch 4)

**side effect** — a consequence affecting future behavior that isn't part of the result; must appear in the interface comment (Ch 13)

**somewhat general-purpose** — functionality reflects current needs, interface does not; the design sweet spot (Ch 6)

**strategic programming** — the primary goal is a great design that also happens to work (Ch 3)

**tactical programming** — getting things working fast, accepting kludges; makes good design nearly impossible (Ch 3)

**tactical tornado** — a prolific, totally tactical programmer treated as a hero while leaving destruction others clean up (Ch 3)

**temporal decomposition** — code structure mirrors execution order instead of knowledge; leaks shared information (Ch 5)

**the ideal** — the hypothetical minimum code for the common case, ignoring existing structure; the target for critical-path design (Ch 20)

**unknown unknowns** — it isn't obvious which code must change; the worst symptom of complexity, discovered only via bugs (Ch 2)
