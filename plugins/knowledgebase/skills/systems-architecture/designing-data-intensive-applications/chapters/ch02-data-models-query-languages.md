# Chapter 2: Data Models and Query Languages

## Core Idea
Data models are the most consequential layering decision in an application — each layer models the one below it, and the model shapes how you *think* about the problem. Relational, document, and graph models each win in their own domain; one can emulate another, but the result is awkward — hence "different systems for different purposes," not one-size-fits-all.

## Frameworks Introduced
- **Relational vs. document model decision**: choose by relationship structure.
  - *Document*: data comes in self-contained one-to-many trees (e.g. a résumé), relationships between documents are rare. Wins on schema flexibility, locality (one read fetches the whole tree), and closeness to application objects (no impedance mismatch).
  - *Relational*: many-to-one and many-to-many relationships dominate. Wins on joins, on referencing data by ID (IDs never change meaning; human-readable duplicated strings do), and on normalization.
  - *Graph*: "anything is potentially related to everything" — social graphs, web graphs, recommendation networks.
  - How: start from your relationships. If your app mostly loads a whole tree at once, document; if many-to-many creep in (they always do as apps grow features), relational; if connections are the product, graph.
- **Schema-on-read vs. schema-on-write**: document/graph databases typically don't enforce schema on stored data — but the application still assumes structure. The question is only whether the schema is *explicit, enforced on write* (like static typing) or *implicit, handled on read* (like dynamic typing).
  - When to use schema-on-read: heterogeneous items, structure determined by external systems, frequent shape changes (change is just "start writing new fields; handle old shapes in code").
  - When to use schema-on-write: uniform records where the database enforcing structure catches errors early; note most relational `ALTER TABLE` runs in milliseconds (MySQL historically being the notorious exception, copying the whole table).
- **Declarative over imperative querying**: SQL, Cypher, SPARQL, Datalog, and CSS all specify *what*, not *how*.
  - Why it works: the query optimizer picks access paths, the language hides engine internals so the engine can improve without breaking queries, and declarative code parallelizes better than imperative loops that mandate an order.
  - Historical proof: IMS (hierarchical) and CODASYL (network) forced applications to hand-navigate access paths; the relational model's optimizer made new indexes usable "without changing a single line of the query" — the decisive reason it won.
- **The history-repeats test ("Are document databases repeating history?")**: the document model is the hierarchical model reborn — great for one-to-many trees, weak at many-to-many and joins, pushing joins into application code. Before adopting, ask which side of history your relationship structure puts you on.
- **Graph models and their query languages**:
  - *Property graph* (Neo4j, Cypher): vertices and edges each carry (id, properties); edges have labels, any vertex can connect to any vertex. Query with declarative pattern matching, e.g. variable-length paths `-[:WITHIN*0..]->`.
  - *Triple-store / RDF* (SPARQL): all data as (subject, predicate, object) triples.
  - *Datalog*: rules defining derived predicates from base facts; the oldest foundation, composable — small rules combine into complex queries.
  - How: graph queries shine where the number of joins is not fixed in advance (e.g. "find all people who emigrated from the US to Europe" traversing arbitrary-depth location hierarchies) — expressible in SQL only via awkward recursive CTEs.

## Key Concepts
- **Impedance mismatch**: the translation layer needed between OO application code and the relational row model (ORMs reduce but don't remove it).
- **Normalization**: no redundancy — every fact lives in one place, referenced by ID everywhere else; requires many-to-one relationships and thus joins.
- **Locality**: storing data that's accessed together in one place; a document read gets the whole tree in one fetch (relational systems approximate this with, e.g., Google Spanner's interleaved tables, Bigtable column families).
- **NoSQL**: not a technology — a hashtag turned umbrella for nonrelational systems; driven by scale, open source preference, specialized queries, and schema flexibility. Likely future: *polyglot persistence* — relational and nonrelational side by side.
- **MapReduce querying**: MongoDB's map/reduce as a middle ground between declarative and imperative — pure functions over documents; MongoDB later added the declarative aggregation pipeline because usability suffered ("a JSON syntax for SQL").
- **Access path**: the CODASYL-era term for the route application code had to follow from a root record to the data — what declarative languages abolished.

## Mental Models
- The data model is a *thinking* tool, not just a storage format: "each layer hides the complexity of the layers below it by providing a clean data model."
- Use IDs, not strings, for anything referenced from many places: the ID never needs to change; duplicated human-meaningful values do (and removing duplication is the whole point of normalization).
- Think of document vs. relational as tree vs. web: trees flatten beautifully into documents; webs need joins or edges.
- Schema-on-read : schema-on-write :: dynamic typing : static typing — same trade-off, same arguments.

## Anti-patterns
- **Emulating joins in application code** because your database won't do them — you're reimplementing the database, badly, and shifting complexity into every caller.
- **Denormalizing to avoid joins without handling the update problem** — duplicated data must be kept in sync everywhere it's copied.
- **Deep nesting in documents** to represent many-to-many ("just embed a copy") — write amplification and stale copies; document references back to other documents put you in relational-shaped problems without relational tools.
- **Choosing by hype rather than relationship structure** — the NoSQL/relational choice is a per-application (even per-dataset) engineering decision about relationships, locality, and schema change.

## Reference Tables
| Model | Best for | Weak at | Schema | Example systems |
|---|---|---|---|---|
| Relational | Many-to-one/many-to-many, joins | Deep tree locality, impedance mismatch | On write | PostgreSQL, MySQL |
| Document | Self-contained trees, locality, flexible shape | Joins, many-to-many, cross-document refs | On read | MongoDB, CouchDB, RethinkDB |
| Graph | Everything-connects-to-everything, variable-depth traversals | Simple tabular aggregates | On read | Neo4j, Titan, triple-stores |

## Worked Example
The résumé (LinkedIn profile) walked through all three models. As a document: one JSON tree — `positions`, `education` as nested arrays; one user_id fetch gets everything; the one-to-many structure is explicit in the nesting. Then features grow: `region_id` and `industry_id` become references to shared entities (many-to-one — dropdown lists, deduplicated strings, needs joins); recommendations link users to users (many-to-many). The document model now needs application-side joins. In SQL it's classic normalized tables. As a graph, the same data plus arbitrary future connections (who attended school with whom) are just more edges — and Cypher's `(person)-[:BORN_IN]->()-[:WITHIN*0..]->(us:Location {name:'United States'})` finds "born in the US" at any nesting depth of state/city, which SQL needs recursive CTEs (~29 lines vs. 4) to express. One dataset, three models: the relationships you'll have *next year* decide which one hurts least.

## Key Takeaways
1. Choose the data model by relationship structure: trees → document, many-to-many → relational, pervasive connection → graph.
2. Schema always exists; you only choose where it's enforced — on write (explicit) or on read (in application code).
3. Prefer declarative query languages; they decouple queries from execution, enabling optimizers, new indexes, and parallelism.
4. Document databases replay the hierarchical model's history — including its weaknesses; know that history before repeating it.
5. Normalization is about many-to-one references and IDs; denormalize consciously, never accidentally.

## Connects To
- **Ch 3**: how these models map onto storage engines and indexes.
- **Ch 4**: schema evolution — schema-on-read vs. -write becomes forward/backward compatibility.
- **Ch 10**: MapReduce reappears at scale for batch processing.
- **DDD/domain modeling**: the data model as the shared language between application layers.
