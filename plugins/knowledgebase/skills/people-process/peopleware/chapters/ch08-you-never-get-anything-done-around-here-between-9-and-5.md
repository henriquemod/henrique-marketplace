# Chapter 8: You Never Get Anything Done around Here between 9 and 5

## Core Idea
People come in early, stay late, or hide at home to work because the office prevents work during normal hours — and the Coding War Games data shows workplace quality correlates with performance far more than language, experience, or salary do.

## Frameworks Introduced
- **Coding War Games**: The authors' public productivity benchmark (1984–1986: 600+ developers, 92 companies; 300+ organizations across all surveys).
  - When to use: As the design template for measuring environment effects on real work — fixed benchmark tasks performed in participants' normal work areas with their normal tools.
  - How: Competing unit is a pair of implementors from the same organization who work separately, not together; both build the same medium-sized program to a fixed spec; participants log time, products face a standard acceptance test; results stay confidential; a pre-exercise questionnaire captures objective workplace data (dedicated square feet, partition height) and subjective assessments ("Is your workplace acceptably quiet?").
  - Why it works / failure mode: Same-organization pairs isolate the environment/culture variable while individual variation washes out. Caveat the authors themselves state: the data doesn't prove better space causes better work — it may show better performers gravitate to organizations with better workplaces. Their answer: it doesn't matter which; either way, a policy of default on the workplace is a mistake.
- **Rules of thumb for individual variation**: Whenever you measure performance across individuals: (1) best outperform worst about 10:1; (2) best performer is about 2.5x the median; (3) the better-than-median half outdo the other half by more than 2:1 — for virtually any performance metric.
  - When to use: Sanity-checking estimates, staffing plans, or any claim that developers are interchangeable.
  - How: Apply to any metric — the better half will do a job in less than half the time; the more defect-prone half will inject more than two-thirds of the defects.

## Key Concepts
- **Policy of default**: Declaring the environment "outside our control" and treating the top-ranked problem as unfixable, like complaining about gravity.
- **Productivity nonfactors**: Language (except assembly), years of experience (beyond 6 months with the language), defect count, and salary — none meaningfully predicted performance.
- **The clustering effect**: Two people from the same organization perform alike (average pair difference only 21%), so best and worst performers cluster by company, not by individual talent distribution.
- **The 10:1 organizational differential**: Harlan Mills' 1981 prediction, confirmed — the best of 92 organizations worked more than ten times faster than the worst, and every competitor from the fastest org passed the acceptance test.
- **Overtime as quality substitute**: Overtime hours exist less to add work time than to obtain, off-hours, the average quality of work time the 9-to-5 office denies.

## Mental Models
- Treat "I get my best work done before anybody else arrives" as a damning indictment of the office, not as personal virtue.
- Think of organization choice as swamping individual talent: hiring great people into a bad environment reproduces the bad cluster.
- When someone claims a factor drives productivity (language, pay, seniority), demand the within-group spread — in the Games it was nearly as wide as the overall spread.

## Anti-patterns
- **The gravity excuse**: Running a survey, learning noise is problem #1, then fixing only problem #2 because the environment is "outside our control."
- **Fatalism about individual differences**: Using innate-talent variance to excuse a 10:1 organizational gap that management created.
- **Paying for performance you don't enable**: The above-median half earned less than 10% more but performed nearly twice as well — salary isn't the lever; environment is.
- **Punishing precision**: Assuming careful work is slow — zero-defect workers (nearly a third of participants) paid no time penalty and were slightly faster.

## Worked Example
Coding War Games environment comparison — top quartile of finishers (2.6x the performance of the bottom quartile) vs. bottom quartile:
| Factor | 1st quartile | 4th quartile |
|---|---|---|
| Dedicated work space | 78 sq. ft. | 46 sq. ft. |
| Acceptably quiet? | 57% yes | 29% yes |
| Acceptably private? | 62% yes | 19% yes |
| Can silence phone? | 52% yes | 10% yes |
| Can divert calls? | 76% yes | 19% yes |
| Often needlessly interrupted? | 38% yes | 76% yes |

One year's first-milestone data matched the general rules: best performance 2.1x the average; above-median half outperformed the below-median half 1.9:1. Subsequent games were nearly identical.

## Key Takeaways
1. If your people flee the office to get work done, the workplace has failed — treat that as actionable, not as folklore.
2. Budget for quiet, privacy, space, and phone control before tools or methodology; they're what separates top-quartile from bottom-quartile environments.
3. Don't select or reward on years of experience or language pedigree; they don't predict performance.
4. Expect and plan around 10:1 individual and 10:1 organizational productivity spreads.
5. The clustering effect means your environment and culture either attract and enable good people or repel and hobble them — measure yours.

## Connects To
- **Ch 7**: The Furniture Police create the bottom-quartile conditions measured here.
- **Ch 9**: Uses this same dataset for space and noise-vs-defects findings.
- **Ch 10**: Explains the mechanism — flow and reimmersion — behind why interruption-heavy environments lose.
- **COCOMO-era factor studies**: Independent confirmation that personnel/team factors dwarf technology factors in software productivity.
