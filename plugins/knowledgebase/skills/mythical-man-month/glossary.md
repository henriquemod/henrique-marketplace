# Glossary — The Mythical Man-Month

**Architecture** — the complete and detailed specification of the user interface; *what* happens, as opposed to *how*. The architect is the user's agent. (Ch 4)

**Barely legitimate / barely illegitimate cases** — test cases probing the input domain boundary from inside (largest/smallest valid values) and outside (invalid inputs must raise proper diagnostics). (Ch 15)

**Brooks's Law** — "Adding manpower to a late software project makes it later." (Ch 2)

**Brownie-point pathology** — team members suboptimizing their pieces to hit targets rather than building for the customer's total experience. (Ch 9)

**Conceptual integrity** — the system reflecting one set of design ideas, from one mind or a few resonant minds; the most important consideration in system design. (Ch 4)

**Conway's Law** — organizations that design systems are constrained to produce systems that copy their communication structures. (Ch 10)

**Critical documents** — the small set of pivots for any management task: what (objectives, specs), when (schedule), how much (budget), where (space), who (org chart). (Ch 10)

**Direct incorporation** — enforcing interface definitions by requiring implementations to include the shared declaration at compile time. (Ch 6)

**Documented-bug approach** — entering system test with known, unfixed component flaws; wishful thinking that confuses testing. (Ch 13)

**Dual ladder** — parallel management and technical advancement ladders of equal salary and prestige. (Ch 11)

**Formal definition vs. prose definition** — precise/complete vs. comprehensible/why-explaining spec forms; one must be the standard, the other clearly derivative ("never go to sea with two chronometers"). (Ch 6)

**Gutless estimating** — false scheduling to match the patron's desired date, defended by hunches instead of data. (Ch 2)

**Hustle** — running faster than necessary; the cushion that lets teams absorb routine mishaps. (Ch 14)

**Interactive discipline** — the architect's bid-cycle with the builder: suggest not dictate, always have an implementation in mind, deal privately, forego credit. (Ch 5)

**Man-month** — a false unit of job size, implying men and months are interchangeable; true only for perfectly partitionable tasks. (Ch 2)

**Milestone (100-percent event)** — a concrete, specific, measurable event defined with knife-edge sharpness; the antidote to "90 percent finished." (Ch 14)

**Multiple implementations** — building ≥2 implementations of a spec simultaneously so the manual can win disputes with any one machine. (Ch 6)

**Pilot system** — the first-built system, to be planned as a throwaway; delivering it to customers trades time for user agony and reputation. (Ch 11)

**Plans and Controls team** — small staff group that maintains milestone paperwork and renders imperceptible delays visible. (Ch 14)

**Producer / Technical director** — the two leadership roles of any subtree: resource-and-schedule outward-facing vs. design-conceiving inward-facing; may be same person (tiny teams), producer-boss (large), or director-boss (small/surgical). (Ch 7)

**Program / Programming product / Programming system / Programming systems product** — the 1× / 3× / 3× / 9× cost ladder of generalization, testing, documentation, and integration. (Ch 1)

**Program clerk** — surgical-team member owning all machine- and human-readable project records; makes programming "from private art to public practice." (Ch 3)

**Programming systems product** — a generalized, documented, integrated program usable by anybody within a system; ~9× a debugged program's cost. (Ch 1)

**Project workbook** — a structure imposed on all project documents from the start, with tree-structured distribution and timely, change-barred updates. (Ch 7)

**Purple wire** — conspicuous marking, logging, and later formal replacement of quick fixes during test. (Ch 13)

**Regenerative schedule disaster** — adding people to a late project → training + repartitioning + system-test costs → later still → add more people. (Ch 2)

**Regression testing** — rerunning the previously passing test bank after each fix or added component. (Ch 11, Ch 13)

**Representation** — the data structures and tables at the heart of a program: "Show me your tables, and I won't usually need your flowcharts." (Ch 9)

**Scaffolding** — programs and data built for debugging, never shipped (dummy components, miniature files, generators, analyzers); may be half as much code as the product. (Ch 13)

**Scheduled vs. estimated dates** — the PM's consistent plan vs. the cognizant manager's unbiased forecast; the PM must keep his fingers off the latter. (Ch 14)

**Second-system effect** — the tendency to over-design one's second system with all the frills sidetracked from the first. (Ch 5)

**Self-documenting program** — source code carrying its own documentation via names, format, and paragraph comments; merging the files that always diverge. (Ch 15)

**Sharp milestone** — see Milestone. Fuzzy milestones are "millstones" that deceive about lost time. (Ch 14)

**Status vs. action information** — the two kinds a boss needs; acting during status review teaches managers to hide problems. (Ch 14)

**Supreme court sessions** — periodic multi-day meetings resolving the backlog of architectural appeals before freeze dates. (Ch 6)

**Surgical team** — Mills's chief-programmer team: one surgeon cuts, nine roles support; few minds design, many hands build. (Ch 3)

**System test rule of thumb** — 1/3 planning, 1/6 coding, 1/4 component test, 1/4 system test. (Ch 2)

**Tar pit** — the accumulation of simultaneous, interacting difficulties that slows large-system programming. (Ch 1)

**Target / vehicle machines** — the machine software is written for vs. the machines used to build it (simulators, compile hosts, library systems). (Ch 12)

**Technical cavalry** — two or three top programmers kept ready to gallop wherever the battle is thickest. (Ch 11)

**Telephone log** — the architect's record of every interpretation question and answer, distributed weekly. (Ch 6)

**Throwaway** — see Pilot system. "Plan to throw one away; you will, anyhow." (Ch 11)

**Toolsmith** — per-team builder and guarantor of tools and services, in addition to common project tools. (Ch 3, Ch 12)

**Top-down design** — Wirth's stepwise refinement of task definition, algorithm, and data representation together. (Ch 13)

**Uno animo** — the surgical team acting as one mind; the product of one or at most two designers. (Ch 3)

**Value budgeting** — pricing every capability: worth not more than m bytes and n microseconds. (Ch 5)

**Workbook** — see Project workbook.
