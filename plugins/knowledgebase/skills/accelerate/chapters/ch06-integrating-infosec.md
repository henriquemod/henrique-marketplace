# Chapter 6: Integrating Infosec into the Delivery Lifecycle

## Core Idea
Shifting security left — building it into daily development rather than bolting it on as a downstream gate — improves both delivery performance and security itself: high performers spend 50% less time remediating security issues.

## Frameworks Introduced
- **Shift left on security**:
  - When to use: whenever security is a bottleneck between "dev complete" and "live," or vulnerabilities keep surfacing late.
  - How: (1) security reviews for all major features, run so they don't slow development; (2) infosec integrated across the whole lifecycle — contributing to design, attending demos, ensuring security tests are in the automated suite; (3) make it easy to do the right thing: preapproved, easy-to-consume libraries, packages, toolchains, and processes for developers and ops.
- **From inspectors to enablers**: infosec's shift from doing security reviews themselves to giving developers the means to build security in — necessary because (a) building it right beats inspecting nearly-finished systems needing architectural rework, and (b) infosec headcount can't review at deployment frequency (typical ratio: 1 infosec per 10 infrastructure per 100 developers).
- **Rugged DevOps / DevSecOps**: the Rugged Manifesto's stance — "I recognize that my code will be used in ways I cannot anticipate… attacked by talented and persistent adversaries… I choose to be rugged." Being rugged is everybody's responsibility.

## Key Concepts
- **DevOps is poorly named**: the original intent was win-win collaboration toward system-level goals wherever functions throw work over walls — testing, product, and infosec included.
- **OWASP Top 10**: the common risks many developers are ignorant of — developer security education is part of the capability.
- **Platform-level compliance**: shared platforms can absorb most controls, shrinking per-system compliance work.

## Mental Models
- **Security as a quality concern**: like testing, it belongs continuously in-process, not as terminal inspection — the same Deming logic as "build quality in."
- **Capacity math kills the gate model**: when deployments are frequent, a review-gate staffed at 1:110 cannot keep up; the only scalable design is enablement plus automation.

## Anti-patterns
- **Security as a downstream phase**: involvement only at the end of delivery, when changes are painful and expensive.
- **Compliance theater begun after "dev complete"**: months-long control documentation and assessment serialized after development.
- **Infosec as adversary**: reviews that slow delivery breed workarounds; integration improves information flow — a win-win.

## Worked Example
The cloud.gov case: US federal systems under FISMA must follow NIST's Risk Management Framework — a System Security Plan documenting 325 controls for a moderate-impact system, then a security assessment report; the process takes months to over a year and typically starts only after "dev complete." A small 18F team built cloud.gov (a PaaS on an open-source Cloud Foundry atop AWS): 269 of the 325 controls are satisfied at the platform level. Systems hosted there go from dev complete to live in weeks, not months. Lesson: invest in shared platforms that make compliance mostly inherited, and the security gate collapses into ordinary delivery work.

## Key Takeaways
1. Integrate infosec into design, demos, and the automated test suite — for every major feature.
2. Provide preapproved libraries, packages, and toolchains; make the secure path the easy path.
3. Shift-left improves delivery performance *and* halves time spent remediating security issues.
4. Handle compliance at the platform level wherever possible.
5. Security, like quality, is everyone's responsibility — train developers on common risks (OWASP Top 10).

## Connects To
- **Ch 4**: shift-left security is one of the CD driver capabilities.
- **Ch 5**: preapproved security tooling is the standardization that coexists with empowered tool choice.
- **Ch 7**: same logic as lightweight change approval — replace external gates with in-process controls.
