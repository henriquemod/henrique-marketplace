# Chapter 5: Information Hiding (and Leakage)

## Core Idea
The most important technique for creating deep modules is information hiding: each module encapsulates a few pieces of knowledge (design decisions) in its implementation, invisible in its interface. The opposite — information leakage — is one of the most important red flags in design.

## Frameworks Introduced
- **Information hiding** (from David Parnas): each module should encapsulate a few pieces of knowledge representing design decisions; the knowledge is embedded in the implementation and does not appear in the interface.
  - When to use: designing any new module; ask "what information can be hidden in this module?"
  - How: (1) identify design decisions — data structures, algorithms, low-level details (page size), high-level assumptions (most files are small); (2) keep them out of the interface entirely; (3) the more you hide, the simpler the interface and the deeper the module.
  - Why it works: simplifies the interface (less cognitive load) and localizes change (a design change touches only one module). Failure mode: hiding information that IS needed outside the module — then you must expose it; the goal is to *minimize* what's needed outside, not hide what's genuinely needed.
- **Leakage repair question**: on encountering information leakage, ask "How can I reorganize these classes so that this particular piece of knowledge only affects a single class?"
  - When to use: any time the same knowledge (file format, protocol structure) appears in multiple classes.
  - How: if the affected classes are small and closely tied to the leaked info, merge them into one class; or pull the shared knowledge into a new class with a simple interface that abstracts the details. Failure mode: if the new class exposes most of the knowledge through its interface, you've just swapped back-door leakage for interface leakage — no gain.
- **Knowledge-based decomposition**: when designing modules, focus on the knowledge needed to perform each task, not the order in which tasks occur.
  - When to use: every decomposition decision; especially when tempted to structure code as "step 1, step 2, step 3".
  - How: list the pieces of knowledge the application needs; design each module to encapsulate one or a few of them; let execution order live inside modules, not in the module structure.

## Key Concepts
- **Information hiding**: embedding design decisions in a module's implementation so they are invisible and irrelevant to its users.
- **Information leakage**: a design decision reflected in multiple modules, creating a dependency — any change to the decision forces changes in all of them.
- **Back-door leakage**: leakage not visible in any interface (e.g., two classes both know a file format); more pernicious than interface leakage because it isn't obvious.
- **Temporal decomposition**: structuring a system around the time order of operations rather than the knowledge needed.
- **Partial information hiding**: information needed by only a few users, accessed via separate methods so it's invisible in common use cases; creates fewer dependencies than fully visible information.
- **Defaults**: automatically supplied values that make the common case simple; a form of partial information hiding.
- **Private ≠ hidden**: declaring variables private isn't information hiding if getters/setters expose them — nature and usage are as exposed as if public.

## Mental Models
- Think of each module as owning a small set of secrets; a good design is one where every secret has exactly one owner.
- Use the "simpler interface ⇒ better hiding" correlation: if info appears in the interface, it is by definition leaked.
- When designing, ask "who needs to know this?" — never "when does this happen?"
- Think of defaults as the module "doing the right thing" without being asked; the best features are ones users get without knowing they exist.

## Anti-patterns
- **Red Flag: Information Leakage** — "Information leakage occurs when the same knowledge is used in multiple places, such as two different classes that both understand the format of a particular type of file."
- **Red Flag: Temporal Decomposition** — "In temporal decomposition, execution order is reflected in the code structure: operations that happen at different times are in different methods or classes. If the same knowledge is used at different points in execution, it gets encoded in multiple places, resulting in information leakage."
- **Red Flag: Overexposure** — "If the API for a commonly used feature forces users to learn about other features that are rarely used, this increases the cognitive load on users who don't need the rarely used features."
- **Exposing internal representations**: returning internal data structures (e.g., the raw params Map) ties every caller to the representation and lets callers corrupt internal state.
- **Getter/setter false hiding**: private fields exposed via accessors leak just as much as public fields.

## Worked Example
Students in a design course built HTTP-server classes. Failures and fixes:
1. *Too many classes (temporal decomposition)*: one team split request receipt into a class that reads the request into a string and a second that parses it. But HTTP can't be read without parsing (Content-Length header determines body length), so both classes understood most of HTTP's structure; parsing code was duplicated and callers had to invoke two methods in order. Fix: merge into one class that reads and parses — all HTTP-format knowledge in one place, one method for callers. Lesson: information hiding can often be improved by making a class slightly larger.
2. *Parameter handling*: good hiding — students merged header-line and body parameters (callers don't care where a param came from) and decoded URL encoding internally. Bad hiding — `getParams()` returned the internal `Map<String,String>`, exposing the representation, forcing two-step access, and risking caller mutation of internal state. Better: `getParameter(name)` and `getIntParameter(name)`, which hide representation and even the string-to-int conversion.
3. *Response defaults*: one team made callers specify the HTTP protocol version on each response, though it must match the request they already pass in. The library should default the version and the Date header; callers override only in rare cases.

## Key Takeaways
1. When designing a module, actively look for information to hide — more hidden information means a simpler interface and a deeper module.
2. Develop high sensitivity to information leakage; when found, reorganize so each piece of knowledge affects a single class.
3. Never structure modules around execution order; structure around knowledge.
4. Making a class slightly larger is often the fix: it consolidates a capability and raises the interface level (one method for the whole computation instead of one per step).
5. Never expose internal data structures through the interface.
6. Provide sensible defaults so the common case is as simple as possible; classes should "do the right thing" without being asked.
7. Don't hide information that is genuinely needed outside the module — minimize it, but expose what's needed (e.g., tuning parameters that legitimately vary per use).
8. Apply information hiding inside classes too: private methods encapsulate capabilities; minimize the number of places each instance variable is used.

## Connects To
- **Ch 4**: information hiding is the primary technique for making modules deep (hiding more ⇒ more functionality, less interface).
- **Ch 6**: general-purpose interfaces improve information hiding; special-purpose ones leak abstractions between classes.
- **Ch 8**: defaults and "do the right thing" are instances of pulling complexity downward.
- **Ch 9**: limits on "make the class larger" — when separation into smaller classes is warranted.
- External: Parnas (1972) "On the Criteria to Be Used in Decomposing Systems into Modules"; encapsulation in OO design; API design principle of hiding representations.
