# Visual grammar

Variety in a graph is information or it is noise. Every shape, color, line style, and boundary in this skill carries one declared meaning, stated once in the LikeC4 `notation` of its kind and repeated in the legend. Syntax lives in the sibling [likec4-dsl skill](../../likec4-dsl/references/style-tokens-colors.md); this file says what each device means here and how much of it one view can carry.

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

Declare shape on the element kind in the specification, not per element, so the legend can name it. At most three shapes per view. A view about one kind of thing, such as four steps, uses one shape; a view about hand-offs between kinds, such as a person, a service, and a store, uses three.

## Color says ownership, phase, or state

Color keeps the role it had before shapes arrived: who owns it, which phase it belongs to, or which state it is in. Choose one of those three meanings per document and keep it. Prefer the theme tokens: `primary` for the subject, `muted` for outside actors, `gray` for data at rest, `amber` for asynchronous or pending, `green` for success or external partners, `red` for failure or critical, `indigo` for a second subject. At most three colors per view; the builder fails on a fourth. Two views that mean different things by the same color confuse more than they inform.

The legend swatches use LikeC4 1.53's own fills, so the paper and the figures agree.

## Icons name a technology, never a title

Use `tech:` or `bootstrap:` icons for a well-known technology or role that the reader would recognize faster than the word. Use `aws:`, `azure:`, or `gcp:` packs only when the subject is that cloud. An icon never replaces the title; the builder warns when an icon sits next to a one-word title because the icon likely repeats it.

## `multiple` says "many of these"

Set `multiple true` on the kind or element when replication is the point: worker pools, queue consumers, regional copies. The legend shows the stacked silhouette.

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

Block variant, the default, numbers each step on the arrow and keeps the block vocabulary. Use it for two to six steps among two to five participants. Put concurrent steps in one `parallel { }` block; the builder counts each step as an arrow.

`variant sequence` draws lifelines and belongs to one ordered scenario: at most four lifelines and eight messages. Use it when the order of messages is the lesson, as with a gate, a retry, or a handshake. LikeC4 1.53 has no `alt` branches; show a branch as two block views. The builder exports sequence views with the CLI's `--seq` flag; you do not.

Participants styled `size xs` produce 18-unit labels that never reach 14 points on any A4 page in a sequence. Set `style participant { size sm }` inside the view. Three `size sm` lifelines fit a landscape page to themselves (about 1550 PNG pixels wide); a fourth lifeline pushes the PNG past 2300 pixels and fails the 14-point check at every A4 size, so the builder's limit of four is reachable only with unlabeled participants. Split the scenario or drop a participant instead.

## Where things run: deployment views

Use a deployment view for "where does it run" sections. Zones and hosts come from `deploymentNode` kinds with their own `notation`. Zone titles render at 15 units, the smallest label in the system, so a deployment view with zones needs a full portrait page to pass the label check; two stacked zones with one host each is the practical maximum.

## Notation and the legend

Give every element, deployment node, and relationship kind a `notation`: a short noun phrase that says what the kind means in this document. Set `legend: true` in the manifest and place the `legend` part in a cell, usually with the sources. The builder draws one row per kind that actually appears in the document's views, in reading order of first appearance, and fails when a used kind has no notation. Without a legend, the builder warns when the document uses three or more shapes or any relationship kind.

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

To pass 14 points, an 18-unit label needs a drawn width of at least 39% of the PNG width. That gives these ceilings for PNG width:

| Cell | Drawn width | PNG width ceiling for arrow labels |
| --- | --- | --- |
| Portrait, full width | 487 pt | 1250 px |
| Portrait, half column | 229 pt | 590 px |
| Landscape, full width | 733 pt | 1880 px |

Two `size sm` blocks side by side with a labeled arrow already exceed the half-column ceiling; stack them vertically or drop the arrow label and let the caption carry it. Read the actual numbers in `assets/quality.json` after a build instead of guessing.

## Builder rules

Fail:

- more than 6 blocks or 6 arrows in a block view; more than 4 lifelines or 8 messages in a sequence
- more than 3 colors or 3 shapes in one view
- nested containers deeper than one level
- a declared legend with a kind that has no notation
- `grid` on a sequence view

Warn:

- three or more shapes, or any relationship kind, without a legend
- a block description over 8 words
- an icon beside a one-word title
- five or six blocks, which also require `density_reason`

Count: a group is one block; every step in a `parallel` block is one arrow. A group's tint counts toward the three-color limit, because the reader still has to decode it, but its rectangle does not count toward the three-shape limit. Give a group a color already used in the view unless the boundary itself is the thing carrying the meaning.

## Which view for which question

| The section asks | View | Vocabulary |
| --- | --- | --- |
| What are the parts and who owns them | Element view, one level | shapes for kinds, color for ownership |
| Where is the boundary | Element view with a group | one group, familiar anchors inside and outside |
| What happens, in what order | Dynamic view, block variant | numbered steps, same participants as before |
| Why does the order matter | Dynamic view, `variant sequence` | three or four lifelines, one return arrow |
| What talks to what, and how | Element view | two relationship kinds at most, legend on |
| Where does it run | Deployment view | zones and hosts, full page |
| Which state is it in | One-block views in a mosaic | one shape, one color per state |
