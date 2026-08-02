# Chapter 5: Architecture

## Core Idea
High delivery performance is possible with any type of system — what matters is that architecture and teams are loosely coupled, so teams can test and deploy independently; in 2017 this was the biggest contributor to continuous delivery, bigger than automation.

## Frameworks Introduced
- **Testability and deployability** — the two architectural characteristics that predict performance:
  - We can do most of our testing without an integrated environment.
  - We can and do deploy/release independently of other applications/services.
  - When to use: evaluating any architecture decision, legacy or greenfield.
  - How: check the six statements high performers agree with — large-scale design changes without outside permission; without depending on other teams or creating work for them; work completed without outside communication/coordination; deploy on demand regardless of dependencies; test on demand without integrated environments; deploy during business hours with negligible downtime.
- **Inverse Conway Maneuver**: evolve team and organizational structure to produce the architecture you want (since organizations ship their communication structures). Cross-functional teams with all skills to design, develop, test, deploy, and operate.
- **Deploys per developer per day** — the scaling metric: as developer count grows, low performers deploy less often per developer, medium performers stay flat, high performers deploy significantly *more* — linear-or-better productivity scaling.

## Key Concepts
- **Loosely coupled architecture**: components changeable and validatable independently; enabled by bounded contexts, APIs, test doubles, and virtualization.
- **System type doesn't matter**: greenfield vs system of record vs packaged vs embedded vs mainframe — no significant correlation with performance. Two exceptions: building/integrating against *outsourced custom software* and *working on mainframes* correlate with low performance (integrating against mainframes doesn't).
- **Communication bandwidth budget**: loose coupling isn't anti-collaboration; it frees limited inter-team bandwidth from fine-grained implementation decisions for higher-level shared goals.
- **Empowered tool choice**: teams choosing their own tools drives CD and performance; standardization has its place (infrastructure platform, preapproved security libraries) when the tools genuinely make engineers' lives easier — adoption by free will is the test of a good internal platform.

## Mental Models
- **"Microservices on Kubernetes" guarantees nothing**: a so-called SOA that can't test and deploy services independently delivers none of the benefits; conversely a mainframe system with testability/deployability can be high-performing. Judge outcomes, not tech labels.
- **Architects should focus on engineers and outcomes, not tools**: "which CI server/language/framework" is the wrong question; enabling teams to change their systems without dependencies is the right one.
- **Usability applies to internal tools**: treat engineers as customers; if procurement forces tools chosen for other stakeholders' convenience, expect performance drag.

## Anti-patterns
- **Distributed monolith**: services that must be tested and deployed together in an orchestrated big bang.
- **Integrated-environment dependence**: expensive shared staging environments as the only way to test.
- **Architecture by approved-tools list**: optimizing for vendor leverage and license hygiene while destroying team effectiveness and experimentation.
- **Outsourcing strategic software**: the one system type reliably associated with low performance.

## Worked Example
The scaling result, reconstructed: take only respondents who deploy at least daily; plot deploys/developer/day against team size. Orthodox theory (communication overhead — Brooks) predicts individual productivity falls as teams grow. Low performers match the orthodox curve (per-developer frequency decreases). Medium performers hold constant. High performers *increase* deploy frequency per developer as the org grows — because a goal-oriented generative culture, modular architecture, CD practices, and effective leadership remove the coordination tax. Practical use: if adding engineers slows your org down, the bottleneck is architectural coupling and process, not headcount quality.

## Key Takeaways
1. Optimize for testability and deployability; loose coupling of architecture *and* teams is the goal.
2. Apply the inverse Conway Maneuver: restructure teams to get the architecture you want.
3. Don't accept "we're on mainframes/packaged software" as an excuse — or "we're on microservices" as an assurance.
4. Let teams choose their tools; win adoption of platforms through usability, not mandate.
5. Loose coupling is what lets productivity scale better than linearly with headcount.

## Connects To
- **Ch 4**: architecture is the largest driver of the CD construct.
- **Ch 2**: strategic software belongs in-house (outsourcing finding reinforces it).
- **Conway's law (1968); DDD bounded contexts; Yegge's platform rant**.
