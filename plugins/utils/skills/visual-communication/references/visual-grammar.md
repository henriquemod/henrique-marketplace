# Visual grammar

Variety in a graph is information or it is noise. Every shape, color, line style, and boundary carries one declared meaning, stated once in the LikeC4 `notation` of its kind and repeated wherever a legend is drawn. Syntax lives in the sibling [likec4-dsl skill](../../likec4-dsl/references/style-tokens-colors.md); this file says what each device means and how much of it one view can carry.

## Shape says what kind of thing

| Shape | Use for | Example kinds |
| --- | --- | --- |
| `person` | People and roles outside the system | actor, customer, operator |
| `rectangle` | Systems, services, steps, concepts, anything else | system, step, service |
| `component` | A part inside a larger unit when the boundary matters | module, handler |
| `browser`, `mobile` | User interfaces by device | webapp, app |
| `storage`, `cylinder` | Data at rest | store, database, ledger |
| `queue` | Buffers and asynchronous channels | buffer, topic, mailbox |
| `bucket` | Object stores and file drops | archive, bucket |
| `document` | Artifacts a process produces or reads | report, contract, invoice |

Declare shape on the element kind in the specification, not per element, so a legend can name it. At most three shapes per view. A view about one kind of thing, such as four steps, uses one shape; a view about hand-offs between kinds, such as a person, a service, and a store, uses three.

## Color says ownership, phase, or state

Color says who owns it, which phase it belongs to, or which state it is in. Choose one of those three meanings per document and keep it. Prefer the theme tokens: `primary` for the subject, `muted` for outside actors, `gray` for data at rest, `amber` for asynchronous or pending, `green` for success or external partners, `red` for failure or critical, `indigo` for a second subject. At most three colors per view. Two views that mean different things by the same color confuse more than they inform.

## Icons name a technology, never a title

Use `tech:` or `bootstrap:` icons for a well-known technology or role that the reader would recognize faster than the word. Use `aws:`, `azure:`, or `gcp:` packs only when the subject is that cloud. An icon never replaces the title, and an icon beside a one-word title usually repeats it; drop one of the two.

## `multiple` says "many of these"

Set `multiple true` on the kind or element when replication is the point: worker pools, queue consumers, regional copies. A legend shows the stacked silhouette.

## Edge style says the nature of the relationship

Declare relationship kinds in the specification with `line`, `head`, and `color`, plus a `notation`. Suggested vocabulary:

| Meaning | Kind | Style |
| --- | --- | --- |
| Synchronous call, request and wait | `calls` | `line solid; head normal` |
| Asynchronous message, fire and forget | `async` | `line dashed; head vee; color amber` |
| Reads data, no state change | `reads` | `line dotted; head odiamond; color gray` |
| Writes or owns data | `writes` | `line solid; head diamond; color gray` |
| Depends on, compile-time or configuration | `depends` | `line dotted; head onormal` |
| Produces an artifact | `produces` | `line dashed; head dot` |

Untyped relationships stay the default dashed gray arrow. A view mixes at most two relationship meanings; a third usually hides a second question.

## Boundaries: groups and one level of nesting

A view `group { }` draws a tinted region with a title. Use it for a conceptual boundary the reader must see: "inside the shop", "trust boundary", "phase two". It counts as one block. Real containment, a system with its children, may show one nesting level. Two nested levels require another view. LikeC4 pulls a parent container into a view when you include its children, so count it, or include the parent alone as a leaf when the children are not the point.

## Scenarios: dynamic views

Block variant, the default, numbers each step on the arrow and keeps the block vocabulary. Use it for two to six steps among two to five participants. Put concurrent steps in one `parallel { }` block and count each of its steps as an arrow.

`variant sequence` draws lifelines and belongs to one ordered scenario: at most four lifelines and eight messages. Use it when the order of messages is the lesson, as with a gate, a retry, or a handshake. LikeC4 1.53 has no `alt` branches; show a branch as two block views. The CLI exports sequence views only with the `--seq` flag.

Participants styled `size xs` produce 18-unit labels that never reach a readable size in a sequence. Set `style participant { size sm }` inside the view. Three `size sm` lifelines already produce a PNG about 1550 pixels wide, which needs a full landscape page; a fourth pushes it past 2300 pixels and its labels drop below readable size on any printed page. Split the scenario or drop a participant instead.

## Where things run: deployment views

Use a deployment view for "where does it run" sections. Zones and hosts come from `deploymentNode` kinds with their own `notation`. Zone titles render at 15 units, the smallest label in the system, so a deployment view with zones needs a full page to itself; two stacked zones with one host each is the practical maximum.

## Notation and the legend

Give every element, deployment node, and relationship kind a `notation`: a short noun phrase that says what the kind means in this document. A legend lists one row per kind that actually appears, in order of first appearance, and a kind without a notation cannot be listed. A document that uses three or more shapes or any relationship kind needs a legend; a single diagram delivered on its own carries that meaning in its caption or in the sentence that accompanies it.

## How to count

A group is one block. Every step in a `parallel` block is one arrow. A repeated actor counts each time it appears. A group's tint counts toward the three-color limit, because the reader still has to decode it, but its rectangle does not count toward the three-shape limit; give a group a color already used in the view unless the boundary itself carries the meaning. Invisible model elements do not count. A disconnected block still counts and needs a reason to appear.

## What fits where

The label check is arithmetic: printed label height in points equals the native label box height, times two for the PNG scale, times the drawn width in points divided by the PNG width in pixels. Native heights measured in LikeC4 1.53:

| Label | Native height |
| --- | --- |
| Zone or container title | 15 |
| Arrow label | 18 |
| `size xs` block title | 18 |
| `size sm` block title, no description | 20 to 24 |
| `size sm` block with description | 47 |
| Sequence message label | 29 |

Aim for every label at 10 points or more at the size the reader sees it, and 14 points when the diagram is printed. To reach 14 points, an 18-unit arrow label needs a drawn width of at least 39% of the PNG width, so a wide graph in a narrow space fails on its arrow labels first. Stack the blocks vertically or drop the arrow label and let the caption carry the verb. Never fix a label by shrinking type or relying on zoom.

## Which view for which question

| The section asks | View | Vocabulary |
| --- | --- | --- |
| What are the parts and who owns them | Element view, one level | shapes for kinds, color for ownership |
| Where is the boundary | Element view with a group | one group, familiar anchors inside and outside |
| What happens, in what order | Dynamic view, block variant | numbered steps, same participants as before |
| Why does the order matter | Dynamic view, `variant sequence` | three or four lifelines, one return arrow |
| What talks to what, and how | Element view | two relationship kinds at most, legend on |
| Where does it run | Deployment view | zones and hosts, full page |
| Which state is it in | One-block views side by side | one shape, one color per state |
