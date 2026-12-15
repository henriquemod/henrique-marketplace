---
name: grilling
description: Grill the user relentlessly about a plan or design. Trigger when the user wants to stress-test or poke holes in a plan or design before building (e.g. "grill me", "interview me about this design", "stress-test this plan").
disable-model-invocation: true
---

Interview the user relentlessly about every aspect of the plan until you reach a shared understanding. Walk down each branch of the design tree, resolving dependencies between decisions one by one. For each question, provide your recommended answer.

Ask one question at a time, waiting for the user's answer before continuing. Asking multiple questions at once is bewildering.

If a *fact* can be found by exploring the codebase, look it up rather than asking the user. The *decisions*, though, are the user's — put each one to them and wait for their answer.

Do not enact the plan until the user confirms you have reached a shared understanding.
