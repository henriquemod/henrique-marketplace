# Chapter 8: Calling the Shot

## Core Idea
You cannot estimate a system by estimating coding and multiplying: coding is only ~1/6 of the effort, effort grows as a *power* of program size, and real productivity data (Portman, Aron, Harr, OS/360, Corbato) shows order-of-magnitude differences by task complexity — plus a ~5× gain from high-level languages.

## Frameworks Introduced
- **Never extrapolate sprint data**: small-program data doesn't apply to programming systems products. Sackman-Erikson-Grant's 3200-word programs extrapolate to 36,000 statements/year — "extrapolation of times for the hundred-yard dash shows that a man can run a mile in under three minutes."
- **Effort as a power of size** (Nanus & Farr at SDC): **effort = (constant) × (number of instructions)^1.5** — confirmed by a second SDC study (Weinwurm). Doubling size much more than doubles effort, even with no communication involved.
- **Portman's 50% rule** (ICL): careful PERT estimates ran 2× under actuals because teams realized only **~50 percent of the working week** as actual programming and debugging — machine downtime, higher-priority short jobs, meetings, paperwork, company business, sickness, personal time ate the rest. Estimate in *technical work-hours per year*, not calendar hours.
- **Aron's interaction bands** (IBM, systems >25 programmers / 30k instructions), design-and-programming effort only:
  - Very few interactions: **10,000** instructions per man-year
  - Some interactions: **5,000**
  - Many interactions: **1,500**
- **Harr's Bell Labs ESS data** (writing + component + system test, debugged words per man-year): control programs ≈ **500–600**; translators/compilers ≈ **2,200–2,300**. Four jobs of similar size — the variation was in group size, duration, and module count. OS/360 confirms: control program groups 600–800 debugged instructions/man-year; translator groups 2,000–3,000.
- **Brooks's complexity ladder**: "compilers are three times as bad as normal batch application programs, and operating systems are three times as bad as compilers."
- **Corbato's constancy + the 5× lever** (MIT Project MAC / MULTICS): ~**1,200 lines of debugged PL/I per man-year** — but lines, not words, and one high-level statement ≈ 3–5 words of handwritten code. Two conclusions: (1) **productivity seems constant in elementary statements**; (2) **productivity may be increased as much as five times by a suitable high-level language.**

## Key Concepts
- **Estimating the whole task**: apply the 1/3–1/6–1/4–1/4 ratios (Ch 2) to the *entire* effort — never estimate coding and scale up, since a small coding error multiplies sixfold.
- **Debugged words per man-year**: the honest productivity unit — includes test, not just writing.

## Mental Models
- **Classify before you estimate**: app / compiler / control program sets your productivity band before any other factor.
- **Halve the calendar**: whatever the technical-hours estimate, people deliver ~50% of the week to it.
- **Constant statements, variable leverage**: people produce roughly fixed *statements* per year; raise the level of the language to raise output.

## Anti-patterns
- **Coding-only estimates** scaled by ratios afterward.
- **Linear size scaling**: pricing a 2× system at 2× the effort (it's ~2.8× by the 1.5 exponent).
- **Borrowed benchmarks**: using translator-group productivity to schedule a control-program team (a 3–4× error), or isolated-program data for systems products.

## Key Takeaways
1. Effort ∝ size^1.5 — big systems are superlinearly expensive.
2. Plan on 50% of the work week being actual technical work.
3. Expect ~1,500–10,000 instructions/man-year depending on interaction density; ~600 for OS-class work, ~2,200 for compilers.
4. Productivity is roughly constant in statements — use the highest-level language suitable and collect the ~5× gain.
5. Publish and share productivity, bug-incidence, and estimating data; the whole profession profits (and estimates grow backbones — Ch 2).

## Connects To
- **Ch 2**: these data put numbers under the man-month critique and the gutless-estimating cure.
- **Ch 12**: high-level language + interactive programming as the two sharpest tools.
- **Ch 1**: the 9× product boundary explains why sprint data misleads.
