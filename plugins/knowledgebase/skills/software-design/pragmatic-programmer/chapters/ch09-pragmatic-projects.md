# Chapter 9: Pragmatic Projects

## Core Idea
Everything the book taught individuals scales to the project level: keep teams small and stable, adopt practices because they work in your context (not because they're fashionable), stand every project on the triad of version control, ruthless testing, and full automation — and remember that success is judged by delighted users and work you're proud to sign.

## Frameworks Introduced

- **Pragmatic Starter Kit (Topic 51)**: the three legs every project needs regardless of methodology, language, or stack — **Version Control / Regression Testing / Full Automation**. Tips 89–95.
  - When to use: at project start, and as the audit checklist for any project that can't release reliably. Get this infrastructure in place *before* arguing about methodology — continuous delivery is impossible without it.
  - How:
    1. **Drive with version control (Tip 89 — Use Version Control to Drive Builds, Tests, and Releases)**: everything needed to build lives in version control, including deployment config. Build machines become ephemeral cloud spot instances, not one hallowed creaky box in the corner. Commits/pushes trigger build and test; a tag specifies release to staging or production. Releases become low-ceremony daily events.
    2. **Test ruthlessly and continuously (Tip 90 — Test Early, Test Often, Test Automatically)**: find your bugs now so others don't find them later. A good project may have more test code than production code — worth it. The automatic build runs all tests against an environment that matches production closely (gaps are where bugs breed): unit tests (foundation — if parts don't work alone they won't work together), integration tests (do subsystems honor their contracts? often the single largest bug source), validation & verification (users told you what they *wanted* — is it what they *need*? a bug-free system answering the wrong question is useless), and performance/stress testing under real-world load. **Tip 91 — Coding Ain't Done 'Til All the Tests Run.**
    3. **Test the tests (Tip 92 — Use Saboteurs to Test Your Testing)**: your suite is a security system; test it by breaking in. After writing a test for a bug, cause the bug deliberately and confirm the alarm sounds. Seriously: take a branch, inject bugs on purpose, verify the tests catch them; at system level use Chaos-Monkey-style disruption to test resilience.
    4. **Measure the right coverage (Tip 93 — Test State Coverage, Not Code Coverage)**: a three-line function taking two 0–999 ints has ~1,000,000 states and one failing one (`a + b == 0`); hitting every *line* tells you nothing about that. Use property-based testing (Topic 42) to machine-generate unexpected states from contracts and invariants.
    5. **Tighten the net (Tip 94 — Find Bugs Once)**: once a human finds a bug, that's the last time a human finds *that* bug — add an automated test for it, no exceptions, no matter how trivial, no matter how loudly someone says "that will never happen again." It will.
    6. **Full automation (Tip 95 — Don't Use Manual Procedures)**: no manual intervention anywhere — people aren't repeatable, computers are. Scripts are themselves version-controlled, so you can answer "but it used to work…". One manual step ("just for this one part…") is a very large broken window.
  - Why it works / failure mode: the triad is mutually dependent — you can't build on anonymous cloud servers without full automation, can't automate without everything in version control, can't release confidently without regression tests. The failure mode is the client site whose IDE setup was pages of click-here/drag-that instructions: every machine ended up subtly different, bugs appeared on one machine and not others, and every version-difference hunt revealed a surprise.

- **Pragmatic Teams (Topic 49)**: the individual practices of Chapters 1–2, recast for a team. **Tip 84 — Maintain Small, Stable Teams**: under 10–12 members, rare turnover, everyone knows and trusts everyone. Fifty people are a horde, not a team; constantly-reshuffled members are strangers sharing a bus stop in the rain.
  - How (the recastings):
    - **No broken windows**: quality is a team issue, built in by every member — a "quality officer" you delegate it to is ridiculous. The team must support developers who fix niggling problems, not discourage them.
    - **Boiled frogs**: teams get boiled even easier than individuals ("someone else must be handling it"). Actively monitor for scope creep, shrinking timescales, added features, new environments; keep metrics on new requirements (a burnup chart shows the goalposts moving). You needn't reject change — just *notice* it.
    - **Schedule the team's knowledge portfolio (Tip 85 — Schedule It to Make It Happen)**: "whenever there's a free moment" means never. Put non-feature work on the backlog for real: old-system maintenance, process reflection ("too busy bailing to fix the leak"), deliberate prototype-vetted tech experiments (not conference-hype adoption), and teamwide learning.
    - **Communicate team presence**: the team is an entity with a voice — crisp, consistent documentation; well-prepared meetings; one external voice (lively internal debate encouraged). Marketing trick: brand the project — zany name, 30-minute logo — to give the team an identity and the world something memorable.
    - **Don't repeat yourselves**: team-level DRY needs *instant, frictionless* communication (messaging, poking a head over the wall) — waiting a week for the team meeting to ask a question breeds stovepipe/siloed systems full of duplicated functionality.
    - **Team tracer bullets (Tip 86 — Organize Fully Functional Teams)**: build teams so you can build code end-to-end, incrementally and iteratively. Separate specialized teams/roles introduce gates and handoffs — Lean calls this waste. All skills (frontend, UX, server, DBA, QA) in one team; developers two or three levels removed from users can't make informed decisions.
    - **Automate everything the team does**: formatting via the editor, testing via the continuous build, deployment via scripts.
    - **Know when to stop adding paint**: give individuals room to shine; give the team just enough structure; then stop.
  - Why it works / failure mode: communication paths grow O(n²) with team size; small stable teams keep them cheap. Failure mode: the diligent developer on a team that doesn't care — individual pragmatism can't survive a team that tolerates broken windows.

- **Coconuts Don't Cut It (Topic 50)**: **Tip 87 — Do What Works, Not What's Fashionable.** Investing in the visible artifacts of a method hoping to attract the underlying magic is a cargo cult — a coconut-shell airport attracts no planes.
  - When to use: whenever choosing (or auditing) a development method, framework, or testing technique — and especially when tempted to copy Spotify/Netflix/Stripe/GitLab. Context matters: are you in the same market, with similar constraints, expertise, org size, management, culture, users? Even those companies weren't following their current processes while growing — *continuous adaptation* is their actual secret.
  - How to know what works: **try it** — pilot with a small team, keep the good bits, discard the rest as overhead. Take the best pieces from any methodology and adapt (Scrum alone lacks technical guidance for teams and governance guidance for leadership; beginners might pair Scrum with XP technical practices; disciplined teams look to Kanban/Lean). Beware calcification: over-investing in any one method blinds you to alternatives.
  - The real goal: not "doing Scrum/agile/Lean" but being able to deliver working software *on demand*. Walk the ladder: years → months → weeks → two-week sprints → one week → daily → on demand. **Tip 88 — Deliver When Users Need It** (on-demand capability doesn't force constant delivery — ship when it makes business sense). Requires the Starter Kit, trunk-based development, and feature switches for selective rollout.

- **Delight Your Users (Topic 52)**: **Tip 96 — Delight Users, Don't Just Deliver Code.** Users aren't motivated by code; they have a business problem inside objectives and a budget, and their expectations aren't in the spec (which stays incomplete until iterated several times).
  - How: ask one question — *"How will you know that we've all been successful a month (or a year) after this project is done?"* The answer surprises: a recommendations project judged on customer retention; a database consolidation judged on data quality or cost savings. Then: make the whole team clear on these expectations; steer decisions by them; critically re-examine "requirements" against them (many are amateur implementation plans dressed up as requirements — propose changes when you can show they serve the objective); keep revisiting as domain knowledge grows.
  - Why: your real title is Problem Solver, not Software Engineer. Forge a relationship where you actively help solve their problems.

- **Pride and Prejudice (Topic 53)**: **Tip 97 — Sign Your Work.** Artisans signed their work; so should you — your signature should become recognized as a mark of quality (solid, tested, documented, professional).
  - The balance: pride without prejudice. Don't become territorial fiefdoms jealously defending "your" code against interlopers; treat others' code with respect (Golden Rule). Ownership needn't be individual — XP's communal ownership works, but needs practices like pair programming to guard against anonymity's dangers, because anonymity breeds sloppiness, sloth, and cog-in-the-wheel excuses.

## Key Concepts

- **Cargo cult**: imitating the visible form of a successful practice (standups, iterations, agile tooling) without the content, expecting the results to follow.
- **Gates and handoffs**: the stops, approvals, and paperwork introduced by separating roles/teams; Lean waste that a fully functional team eliminates.
- **Stovepipe (siloed) system**: parallel systems with duplicated functionality caused by high-friction team communication — team-level DRY failure.
- **Saboteur**: a deliberately introduced bug used to verify that the test suite actually sounds the alarm.
- **State coverage**: the fraction of a program's possible *states* exercised by tests — the measure that matters, unlike line coverage.
- **Tightening the net**: every bug that slips through gets a new permanent automated test — the single most important testing concept.
- **Ephemeral build machines**: on-demand cloud instances made possible by keeping build and deployment config in version control.
- **Feature switches**: mechanism for trunk-based development — roll features out to selected users instead of branching.
- **Team brand**: a project name and logo that give a team identity and one memorable external voice.
- **Burnup chart**: preferred over burndown for spotting scope creep — added features visibly move the goalposts.

## Mental Models

- **Think of your test suite as a security system, and of testing as fishing**: fine nets (unit tests) catch minnows, coarse nets (integration tests) catch killer sharks; patch every hole a fish escapes through — and test the security system by breaking in.
- **Think of automation as the Model-T problem solved**: civilization advances by extending what we can do without thinking (Whitehead); a two-page starting procedure belongs in 1910, not in your release process.
- **Use the boiled-frog watch at team scale**: no one person owns "noticing"; make environmental vigilance everyone's explicit job, with metrics, because teams assume someone else saw the change.
- **Think of methodology as a wardrobe, not a uniform**: take the best pieces from anywhere and tailor them; one size fits no one well, and memorize-the-rules certification is the opposite of the seeing-beyond-the-rules mindset you need.

## Anti-patterns

- **The quality officer**: delegating quality to one role. Quality comes only from every member's individual contributions — built in, not bolted on.
- **Cargo-cult Scrum**: the team "doing Scrum" with a daily standup held weekly, four-week iterations slipping to six or eight, comforted by a popular agile tool — superficial artifacts as incantations, attracting no magic.
- **Spotify-envy process adoption**: copying a famous company's policies without its context; even they didn't use today's process while growing.
- **Methodology calcification**: over-investing in one method until you can't see alternatives or adapt — might as well be using coconuts.
- **Improvement "whenever there's a free moment"**: unscheduled maintenance, reflection, and learning never happen; too busy bailing to fix the leak.
- **Manual procedures**: unrepeatable by nature; one manual step breaks a very large window and blocks the whole automation chain.
- **Gentle testing**: subconsciously steering around code you know is weak instead of hunting bugs now to avoid the shame of others finding them later.
- **Code fiefdoms and anonymity**: territorial ownership breeds prejudice against coworkers; anonymity breeds sloppiness — both are failures of the pride/respect balance.

## Worked Example

**The cargo-cult team.** Melanesian islanders who prospered from wartime airbases rebuilt runways, towers, and headsets from vines and coconut shells after the war — perfect form, no content, no planes. The authors then describe teams they've personally seen "using Scrum": the daily standup happens weekly; four-week iterations stretch to six or eight; everyone feels fine because a popular agile scheduling tool is in place. Form imitated, content absent — and the same failure to attract the magic. The diagnosis is context-blindness: the method was adopted because a famous company uses it, not because it fits this team's market, size, and culture. The prescription walks end-to-end: ask *why* you're using this method at all (Tip 87 — Do What Works, Not What's Fashionable); pilot candidate practices with a small team and keep only what demonstrably works; mix pieces (Scrum for PM + XP technical practices for beginners; Kanban/Lean for disciplined teams); and aim everything at the only real goal — the ability to deliver working software the moment users need it, shortening the cycle stepwise from years to months to weeks to days to on-demand (Tip 88 — Deliver When Users Need It), on top of Starter Kit infrastructure, trunk-based development, and feature switches.

## Key Takeaways

1. Keep teams small (under 10–12), stable, and mutually trusting — then recast every individual practice (broken windows, boiled frogs, DRY, tracer bullets, portfolio investment) at team scale.
2. Staff teams end-to-end so features flow to deployment without gates and handoffs; developers far removed from users make uninformed decisions.
3. Adopt practices by piloting them in your context, never by fashion; a famous company's process without its context is coconut shells.
4. Stand every project on the triad: version control drives builds/tests/releases, regression testing is ruthless and continuous, and everything is automated with zero manual steps.
5. Prove your tests work by sabotage; measure state coverage, not line coverage; and once any bug is found by a human, make an automated test find it forever after.
6. Success is measured against the sponsor's expectations of business value, not the spec — ask "how will you know we've succeeded a month after delivery?" and steer by the answer.
7. Sign your work: accept responsibility, take pride, and let your name on code mean quality — while respecting others' code enough to make shared ownership safe.

## Postface: The Moral Compass

Programmers work "slightly removed from pure thought-stuff" (Brooks) — and that thought-stuff now weaves the fabric of daily life: embedded computers in cars, medical equipment, and power plants can kill when badly built; social media, big data, and banking systems can do great good or great harm. That power carries responsibility, distilled into two questions to ask about every piece of code you deliver:

1. **Have I protected the user?** Did you try to list the consequences and guard against them — security patches for the baby monitor, manual fallback when the thermostat fails, storing only needed data and encrypting anything personal? No one is perfect, but if you can't truthfully say you tried, you bear some responsibility when things go bad. **Tip 98 — First, Do No Harm.**
2. **Would I use this myself?** The Golden-Rule judgment: would you be happy to have your details shared, your movements sold, to ride in this autonomous vehicle? If a project skirts ethical bounds, you are as responsible as its sponsors, no matter how many degrees of separation you rationalize. **Tip 99 — Don't Enable Scumbags.**

The close: it's your imagination building the next twenty years. Recognize when you're working against the future you'd want to inhabit and have the courage to say no; envision the future we could have and the courage to create it. **Tip 100 — It's Your Life. Share it. Celebrate it. Build it. AND HAVE FUN!**

## Connects To

- **Ch1 (Topic 2 The Cat Ate My Source Code)**: team-level pride and signing your work extend individual responsibility-taking; no lame excuses in status reports.
- **Ch1 (Topic 3 Software Entropy)**: no-broken-windows becomes a team norm here — and one manual step in automation is itself a broken window.
- **Ch1 (Topic 4 Stone Soup and Boiled Frogs)**: the frog boils faster at team scale; vigilance must be explicit and shared.
- **Ch1 (Topic 5 Good-Enough Software)**: "know when to stop adding paint" applies to team structure and process, not just code.
- **Ch1 (Topic 6 Your Knowledge Portfolio)**: the portfolio gets a team edition — scheduled, on the backlog, for real.
- **Ch1 (Topic 7 Communicate!)**: individual communication techniques underpin team presence and the one-voice brand.
- **Ch2 (Topic 9 DRY)**: duplication between people is the hardest DRY problem; frictionless communication is the cure.
- **Ch2 (Topic 11 Reversibility)**: version-controlled, automated infrastructure keeps decisions reversible.
- **Ch2 (Topic 12 Tracer Bullets)**: the team-organization principle — fully functional teams exist to fire end-to-end tracers; also the delivery model behind Topics 50–52.
- **Ch2 (Topic 13 Prototypes and Post-it Notes)**: prototypes vet both new tech candidates and user expectations cheaply.
- **Ch3 (Topic 17 Shell Games)**: shell fluency is the tool-building skill full automation depends on.
- **Ch3 (Topic 19 Version Control)**: the individual practice that becomes, at project level, the driver of builds, tests, and releases.
- **Ch4 (Topic 27 Don't Outrun Your Headlights)**: shortening delivery cycles keeps feedback inside your headlights.
- **Ch7 (Topic 41 Test to Code)**: unit testing as designed there is the foundation layer of the Starter Kit's testing stack.
- **Ch7 (Topic 42 Property-Based Testing)**: the mechanism for testing state coverage rather than line coverage.
- **Ch8 (Topic 45 The Requirements Pit)**: "requirements" as amateur implementation plans — Topic 52's expectation-surfacing is the antidote.
- **Ch8 (Topic 48 The Essence of Agility)**: methods must be adapted, not followed; process reflection and refinement is how teams stay agile rather than calcified.
