# Chapter 6: Stability Summary

## Core Idea
In time, even shockingly unlikely combinations of circumstances will occur: ten million page views per day over three years, at fifty assets per page, gives a system 547,500,000,000 chances for something to go wrong — more than the ~400 billion stars in the Milky Way. Astronomically unlikely coincidences happen daily. Failures are inevitable; antipatterns amplify transient events and accelerate cracks, while judiciously applied stability patterns minimize the damage when bad things happen.

## Reference Tables

Antipattern → mitigating patterns (consolidated from Part I):

| Antipattern (Ch 4) | Mitigating patterns (Ch 5) |
|---|---|
| Integration Points | Use Timeouts, Circuit Breaker, Test Harness, Decoupling Middleware |
| Chain Reactions | Bulkheads |
| Cascading Failures | Use Timeouts, Circuit Breaker, Fail Fast, Handshaking, Decoupling Middleware |
| Blocked Threads | Use Timeouts, Decoupling Middleware |
| Slow Responses | Use Timeouts, Circuit Breaker, Steady State, Fail Fast, Handshaking, Decoupling Middleware |
| Unbalanced Capacities | Circuit Breaker, Handshaking, Bulkheads |
| Unbounded Result Sets | Use Timeouts (stopgap only) |
| SLA Inversion / shared-service SPOF | Bulkheads |

## Key Takeaways

1. The key to applying stability patterns is judgment: examine requirements cynically, view every other enterprise system with suspicion — any of them can stab you in the back. Identify the threats; apply the pattern appropriate to each. Paranoia is just good thinking.
2. Know the odds: roughly half of all projects are canceled in development; half the survivors are late, overbudget, and miss requirements; under 25% reach production, and most of those still bleed money through downtime and maintenance.
3. Nobody notices a system that doesn't go down — deliver an unbreakable system and users will complain it's slow instead, which is exactly the bridge to Part II: Capacity.

## Connects To

- **Ch4/Ch5**: this chapter is the judgment layer over the antipattern→pattern mapping above.
- **Ch8+ (Part II, Capacity)**: staying up is more than half the battle; the next complaint is speed.
