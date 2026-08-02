# Chapter 15: Design Summary

## Core Idea
You can choose not to deal with Part III's issues (networking, security, availability, administration) during development — in which case you will deal with them in production, time and time again. Handling them in development costs little; ignoring them costs far more over the system's life.

## Key Takeaways
1. Your application will run on a multihomed server: bind sockets to the correct addresses, document special routing, and expose admin functions on the administration/monitoring network, not the production network.
2. Reach clustered services (databases, other systems' web services) through virtual IPs, so the provider can fail over — planned or not — without your system being reconfigured.
3. Run as an application user, never root/Administrator; keep sensitive parameters (database passwords, encryption keys) in their own configuration files.
4. Not every system needs five nines — each additional nine raises cost radically; frame availability as a cost/benefit (really cost/cost) trade-off with the sponsors, define availability per feature rather than for "the system," and write exclusions for external dependencies.
5. Choose load-balancing and clustering solutions against those requirements at efficient cost, and define the high-availability architecture early — each solution carries its own considerations for development and deployment.
6. Reduce operator error by making configuration obvious: separate essential plumbing (e.g., Spring bean wiring) from environment-specific settings — mixing them puts the ejection-seat button next to the radio tuner.
7. Make operation simple: nondisruptive start-up and shutdown, and every administration duty scriptable — nobody wants to click through a pretty GUI for the thousandth time.

## Connects To
- **Ch 11–14**: this chapter is the two-page distillation of Networking, Security, Availability, and Administration.
- **Part IV (Operations)**: the design obligations here are what make the operations practices that follow possible.
