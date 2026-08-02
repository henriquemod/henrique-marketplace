# Chapter 9: Ten Pounds in a Five-Pound Sack

## Core Idea
Program size is user cost, so the builder must set size targets, control size, and invent size-reduction techniques — but size budgets alone backfire unless you also budget secondary storage accesses, pin down each module's function, and cultivate a total-system, user-oriented attitude. Beyond control lies craft; beyond craft, invention — and the deepest inventions come from redoing the *data representation*.

## Frameworks Introduced
- **Size as cost, not sin**: memory a resident program occupies is rent the user pays (the APL system: $400/month rent but $1,920/month of memory at full-time residence). "Like any cost, size itself is not bad, but unnecessary size is." Criticizing a system for size *per se* while advocating richer function is incoherent — ask "what does it do?" for the dollars spent.
- **Total size budgeting** (OS/360's two painful lessons):
  1. **Budget resident core AND backing-store accesses.** Core-only targets made programmers push code into overlays — total size grew, execution slowed, and the control system caught none of it, until the performance simulator showed Fortran H compiling at *five statements per minute* from disk-access thrashing.
  2. **Define exactly what a module must do when you specify how big it must be** — otherwise programmers in size trouble throw function over the fence into a neighbor's space (buffers, then control blocks, migrated into user space, compromising security and protection).
- **The craft of smallness**: (a) trade **function for size** — decide how fine-grained user options are (packaged options cost less space than individually selectable ones, like car option bundles); (b) trade **space for time** — over an amazing range, more space = faster; know both the quick and the squeezed version. Managers should train teams in programming technique and treat components as fabricated parts: every project needs a notebook of good subroutines for queuing, searching, hashing, sorting — **each in two versions, the quick and the squeezed**.
- **Representation is the essence of programming**: lean, spare, fast programs come from *strategic breakthrough*, not tactical cleverness — sometimes a new algorithm (FFT, n log n sort), but "much more often… redoing the representation of the data or tables. This is where the heart of a program lies."

## Key Concepts
- **Transient/paging area limit**: a system's smallest configuration fixes its module size, and small modules cost speed and space at every scale — bounding how wide a size range one modular family can efficiently serve.
- **The brownie-point pathology**: when a project is large and communication poor, members become contestants making targets rather than builders making products; each suboptimizes his piece, no one watches the customer's total.
- **Show me your tables**: "Show me your flowcharts and conceal your tables, and I shall continue to be mystified. Show me your tables, and I won't usually need your flowcharts; they'll be obvious."

## Mental Models
- **Budget every axis the user pays on**: resident space, total space, accesses, speed — a target on one axis alone is an invitation to spend the others.
- **Stuck for space? Stop staring at code.** Disentangle from the code, rear back, and contemplate the *data*.
- **Keep a manager's kitty**: hold back part of the size budget to allocate as work proceeds.

## Anti-patterns
- **Core-only budgets**: overlay-thrashing, secretly slower systems that hit every space target.
- **Fence-throwing**: relocating function into someone else's space (or the user's) to meet your number.
- **Suboptimizing contestants**: hitting local targets while sinking the product; countered by architect vigilance *and* fostering a total-system, user-oriented attitude — "may well be the most important function of the programming manager."

## Key Takeaways
1. Set size targets like a hardware builder sets component counts — and budget disk accesses with the bytes.
2. Never assign a size without simultaneously assigning the exact function.
3. Decide option granularity deliberately; monolithic beats configurable on space for a fixed option set.
4. Stock two versions of every standard component: quick and squeezed.
5. When smallness really matters, reinvent the data representation.

## Connects To
- **Ch 5**: value-budgeting (bytes + microseconds per capability) is the per-feature form of this discipline.
- **Ch 12**: the performance simulator that catches budget violations early.
- **Ch 6**: access budgets and module definitions belong in the disseminated spec.
