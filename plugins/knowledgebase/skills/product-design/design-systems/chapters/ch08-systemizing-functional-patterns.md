# Chapter 8: Systemizing Functional Patterns

## Core Idea
Systemize functional patterns with a purpose-directed inventory: group interface elements by the behavior they support (not by appearance), then decide per group whether to merge, split or make variants — using the specificity scale and content structure as the deciding instruments.

## Frameworks Introduced
- **Purpose-directed inventory** (vs the classic visual inventory): the goal isn't cataloging visual inconsistencies but defining essential patterns with team-wide mutual understanding. Groups may contain different-*looking* elements because they share a purpose. Three steps:
  1. *Identify key behaviors* — per user-journey segment (library site: Discovery / Catalog / Wish list), then break behaviors into concrete actions ("Book discovery" → scan for interesting books, refine the list, view a book, shortlist and reserve…).
  2. *Group existing elements by purpose* — take one behavior at a time, cut matching elements from printouts, label groups ("View a book," "Refine a list") at consistent granularity (no "Book list" module next to a "Reserve" button).
  3. *Define patterns* — merge, split, or create variants per group.
- **Specificity scale**: any pattern can be defined more specific (events + exhibitions as two patterns) or more generic ("things to do in the library"). More specific = less reusable, harder to maintain consistently; too generic = generic design. Decide by intent: should users perceive them differently? Do their designs conflict?
- **Content structure test for merging**: elements that can merge share an underlying structure; if unifying structures compromises purpose, don't merge. Similar structure + different context/intent = **variant** (default pattern holds core styles; variants add styles; know which features are core so you can predict change propagation).
- **The change-propagation question**: "If I change this module, do I want the others to change the same way?" — the practical test for merge vs split (cover vs thumbnail may look alike yet be deliberately different things).
- **CTA classification** (via Heydon Pickering, *Inclusive Design Patterns*): distinguish *calls to action* from *links*, not buttons from links. A standalone important action is a CTA — styled as a button, marked up as link or button depending on the interaction: action on the current page → CTA button; navigation away → CTA link; embedded optional pathways in content → standard links. Meets design prominence needs while keeping code simple and accessible.
- **Preparation checklist**: run after foundational UX work (research, content strategy, IA, design direction) is settled and no redesign is imminent; 4–8 people spanning design, front-end, back-end, content, product; ~10–12 key screens the product couldn't exist without; two printout sets (one on the wall in journey order for context, one for cutting).

## Key Concepts
- **Behaviors are platform-neutral**: patterns can be visual, physical (the bookstore's sofas and handwritten notes), or voice-rendered — defining by behavior future-proofs them.
- **Wording shapes design**: FutureLearn's "retention" metric produced different design than "engagement" would have; choose behavior names that carry user value too — "Discovering" books serves readers, "Promotion" serves only the library.
- **Naming on the specificity scale**: names should signal intended reuse. "Course tabs" said "specific to the course area"; renaming to "Page tabs" announced general availability. When in doubt, start more specific.
- **Primary-button semantics**: Marvel — flat = necessary/mandatory, ghost = optional/infrequent; Atlassian & Shopify Polaris — primary = most important action, once per screen, "basic" by default. Ask: if the interface were read aloud, what's announced first and loudest?
- **Special cases as signature opportunities**: FutureLearn's celebratory progress button and the library "Reserve" button are key brand functions deserving specific names ("Mark complete" beats "Progress toggle") — keep such cases occasional so the general rules hold.

## Mental Models
- The bookstore analogy: a shop whose ethos is discovery and reading has hand-written review notes, sofas and coffee — patterns embody ethos. Slack's collaboration and Tinder's swipe do the same digitally.
- Consistency of *expression of purpose* beats markup dogma: users need to know what to expect; whether links may be styled as buttons is your team's definition to make — then hold it consistently (IBM Carbon and Shopify Polaris chose opposite rules; both work).
- Systemizing is gardening: do it regularly; the longer you leave it, the harder it gets.

## Anti-patterns
- **Visual-first inventories**: making all buttons look the same without asking when to use a button at all misses the system.
- **Conflicting behaviors on one screen**: newsletter signup + downloads + new books + events all shouting at once; even multi-behavior screens need clear, non-conflicting priority actions. (Too many pages supporting the same behavior signals information-architecture problems.)
- **Merging by resemblance**: items D and E looked like items A and B (book items), but their showcase/inspiration purpose and distinct structure meant separate patterns.
- **Generic names for specific modules**: naming a celebratory one-purpose button "Progress toggle" made it unmemorable.
- **Dark-pattern drift**: behaviors can also be designed to hijack attention; keeping behaviors explicit keeps user interest at the center.

## Worked Example
The public library website, end to end: purpose — extend the physical library, letting readers reserve materials and skip queues. Key screens (~10–12): find books, discover books, reserve, download. **Behaviors**: Discovery (staff-picks shelf analogy), Catalog (asking a librarian), Wish list (books set aside). **Actions** under Discovery: scan, refine list, control presentation, view/learn about a book, select, shortlist, reserve. **Grouping**: "View a book" elements collected from promo pages, search results, wish list. **Defining**: items A and B share purpose and structure → merge (B's missing thumbnail/actions had no reason); D and E serve showcase/inspiration with different structure → separate pattern; C shares A/B's structure but is bigger and more detailed in discovery contexts → a variant (large title, large thumbnail, spacious layout are variant-specific; author style is core, so changing it propagates). Then repeat at smaller scale in later sessions: buttons/links, headings, lists, tabs/menus, form controls, feedback messages, navigation, images, icons — always defining similar-purpose elements in relation to each other.

## Key Takeaways
1. Group by purpose, not appearance; expect visually different elements in one group.
2. Place every pattern deliberately on the specificity scale — specific costs reuse, generic costs distinctiveness.
3. Merge only on shared content structure; use variants for shared structure with different context; know core vs variant styles to predict change ripple.
4. Define buttons/links by consistent expression of purpose (CTA vs link), and encode importance rules (e.g. one primary per screen).
5. Rename as reuse intent changes; the name is the API of the pattern.

## Connects To
- **Ch 3**: the lightweight defining techniques this chapter turns into a full team exercise.
- **Ch 5**: naming as shared language; collaborative naming at design stage, not just in CSS.
- **Ch 9**: the sibling exercise for perceptual patterns.
- **External**: Brad Frost's interface inventory; Heydon Pickering's *Inclusive Design Patterns*; IBM Carbon, Shopify Polaris, Marvel, Atlassian design systems.
