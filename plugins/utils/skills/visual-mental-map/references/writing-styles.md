# Choose the writing style

A document has a shape before it has sentences. Four shapes ship with this skill. Each answers a different reader need, orders sections differently, and asks a different thing of the opening paragraph. Pick one before the outline, confirm it with the user, and record it as `style` in the manifest.

Read this file to choose. Then read only the chosen style's file; the four are mutually exclusive and reading all of them costs context the document needs.

## Infer, then confirm

Map the request to a style, then ask one question with the inferred style first, marked recommended, and the other three as options with one line each on the reader effect. Skip the question when the user names a style.

| The request sounds like | Style | Reader need | Read |
| --- | --- | --- | --- |
| "Should we", "which option", "review this design", "is this a good idea" | Pyramid | Decide | [styles/pyramid.md](styles/pyramid.md) |
| "What happened", "walk me through this flow", "how does a request travel", "explain the incident" | Narrative | Follow a story | [styles/narrative.md](styles/narrative.md) |
| "How does X work", "help me digest this", "explain this architecture", "onboard me" | Progressive | Learn a system | [styles/progressive.md](styles/progressive.md) |
| "Why does this fail", "analyze", "measure", "compare the numbers", "what did the test show" | IMRaD-lite | Weigh evidence | [styles/imrad.md](styles/imrad.md) |

The default when nothing matches is Progressive. The builder accepts `progressive`, `pyramid`, `narrative`, and `imrad`; it treats a missing `style` as `progressive`.

Each style file gives its origin, its section roles in order, what its opening paragraph must contain, its prose rules, the views and layouts that fit, the furniture the builder renders for it, a self-check to run before building, and the case where the style fails.

Every style keeps the rest of the skill: small views, honest abstraction, Simplified Technical English, unslop afterward, one question per section.

## Analogy-first, a technique inside any style

Start from a model the reader already holds, map it to the real thing, then break the analogy where it misleads. The popular "Feynman technique" label was coined by Scott Young in 2011; it is not a method Feynman published. Use it as a device within a section, never as a document structure: an analogy that runs the whole document forces the real system into the wrong shape. Name it as an analogy in the text and in the caption.

Source: Scott Young, the 2011 post that named the Feynman technique: https://www.scotthyoung.com/blog/2011/09/01/learn-faster/
