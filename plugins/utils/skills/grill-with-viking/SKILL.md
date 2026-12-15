---
name: grill-with-viking
description: A relentless interview to sharpen a plan or design while recording ADRs and a domain glossary in OpenViking. Trigger only when the user wants a design interview persisted to OpenViking.
disable-model-invocation: true
---

# Grilling

Interview the user relentlessly until you reach a shared understanding. Map this as a **design tree**: every decision branches into the decisions that hang off it.

Work the tree in **rounds**. The **frontier** is every decision whose prerequisites are already settled: the questions you can ask _now_ without guessing at answers you haven't heard yet. Ask the whole frontier in one round: number each question and give your recommended answer. Then wait for the user's answers before the next round.

Format a round like so:

```
❓ **Q1** - **<question title>**: <question body, might be multiple paragraphs, including multiple choices>

➡️ <your recommended answer>

---

❓ **Q2** - **<question title>**: <question body, might be multiple paragraphs, including multiple choices>

➡️ <your recommended answer>
```

Each round the user answers reshapes the tree: settled decisions push the frontier outward and unblock questions that depended on them. Recompute the frontier and ask the next round. A question whose answer depends on another question still open in this round belongs to a _later_ round, not this one.

Finding _facts_ is your job, never the user's. When a frontier question needs a fact from the environment (filesystem, tools, etc.), dispatch a sub-agent to find it; don't ask the user for anything you could look up yourself. Don't block on it: a running exploration is an unsettled prerequisite, so only the questions downstream of it wait for the sub-agent to report; ask the rest of the frontier now. The _decisions_ are the user's: put each to them and wait.

The session is done when the frontier is empty: every branch of the design tree visited, nothing left silently assumed. Do not act on it until the user confirms you have reached a shared understanding.


# Domain Modeling

Actively build and sharpen the project's domain model as you design. This is the *active* discipline: challenging terms, inventing edge-case scenarios, and writing the glossary and decisions down the moment they crystallise. (Merely *reading* `GLOSSARY.md` for vocabulary is not this skill: that's a one-line habit any skill can do. This skill is for when you're changing the model, not just consuming it.)

## Where the docs live

The glossary and ADRs live in OpenViking, not in the repo, so they follow the user to every machine. The knowledge base (KB) for a repo is:

```
viking://~/resources/domain-models/<repo-slug>/
```

`<repo-slug>` is the repo name from `git remote get-url origin` (e.g. `git@github.com:acme/px-torre-core.git` → `px-torre-core`), never the local clone path. No remote: use the working directory's name and tell the user.

Most repos have a single context:

```
viking://~/resources/domain-models/<repo-slug>/
├── README.md                          ← one line: the git remote URL and what the repo is
├── GLOSSARY.md
└── adr/
    ├── 0001-event-sourced-orders.md
    └── 0002-postgres-for-write-model.md
```

If a `GLOSSARY-MAP.md` exists at the KB root, the repo has multiple contexts. The map points to where each one lives:

```
viking://~/resources/domain-models/<repo-slug>/
├── README.md
├── GLOSSARY-MAP.md
├── adr/                               ← system-wide decisions
└── contexts/
    ├── ordering/
    │   ├── GLOSSARY.md
    │   └── adr/                       ← context-specific decisions
    └── billing/
        ├── GLOSSARY.md
        └── adr/
```

Create files lazily: only when you have something to write. If no `GLOSSARY.md` exists, create one when the first term is resolved (and `README.md` with it, if missing). If no `adr/` exists, the first ADR write creates it.

### OpenViking tools

Use the OpenViking MCP tools (`list`, `read`, `edit`, `write`):

- **Read the KB:** `list` on the KB folder, `read` on its files.
- **Update an existing glossary:** `edit`, one term at a time. Don't rewrite the whole file.
- **Create a glossary, map or README:** `write`.
- **Create an ADR:** `write` with `mode="create"`, so a numbering collision fails instead of overwriting.

If the OpenViking tools are unavailable or a write fails, stop and tell the user. Never fall back to writing `GLOSSARY.md` or ADRs into the repo silently.

### Session start

Before the first round of questions, derive the slug, `list` the KB folder and `read` `GLOSSARY.md` (and `GLOSSARY-MAP.md` plus the relevant context glossary, if a map exists). Skim the `adr/` titles. You can't challenge terms against a glossary you haven't read. If the folder doesn't exist yet, say so in one line and carry on: it gets created when the first term resolves.

## During the session

### Challenge against the glossary

When the user uses a term that conflicts with the existing language in `GLOSSARY.md`, call it out immediately. "Your glossary defines 'cancellation' as X, but you seem to mean Y. Which is it?"

### Sharpen fuzzy language

When the user uses vague or overloaded terms, propose a precise canonical term. "You're saying 'account': do you mean the Customer or the User? Those are different things."

### Discuss concrete scenarios

When domain relationships are being discussed, stress-test them with specific scenarios. Invent scenarios that probe edge cases and force the user to be precise about the boundaries between concepts.

### Cross-reference with code

When the user states how something works, check whether the code agrees. If you find a contradiction, surface it: "Your code cancels entire Orders, but you just said partial cancellation is possible. Which is right?"

### Update GLOSSARY.md inline

When a term is resolved, update `GLOSSARY.md` right there. Don't batch these up: capture them as they happen. Use the format in [GLOSSARY-FORMAT.md](./GLOSSARY-FORMAT.md).

`GLOSSARY.md` should be totally devoid of implementation details. Do not treat `GLOSSARY.md` as a spec, a scratch pad, or a repository for implementation decisions. It is a glossary and nothing else.

### Offer ADRs sparingly

Only offer to create an ADR when all three are true:

1. **Hard to reverse**: the cost of changing your mind later is meaningful
2. **Surprising without context**: a future reader will wonder "why did they do it this way?"
3. **The result of a real trade-off**: there were genuine alternatives and you picked one for specific reasons

If any of the three is missing, skip the ADR. Use the format in [ADR-FORMAT.md](./ADR-FORMAT.md).
