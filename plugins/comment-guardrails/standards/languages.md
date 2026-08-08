# Language Annex

Per-language rules. Read a section only when writing a docblock or docstring in that language. The universal rules in [`comment-standard.md`](./comment-standard.md) still apply — nothing here makes a comment mandatory.

The single idea behind every section: **a type annotation is a contract the reader already has. Repeating it in prose is duplication, and duplication is what goes stale.**

---

## PHP — PHPDoc

**Delete a tag that only restates a typed signature.** This is the most common docblock defect in a modern PHP codebase:

```php
// ❌ Every line here is already in the signature
/**
 * Get the user by id.
 *
 * @param int $id
 * @return User
 */
public function getUser(int $id): User

// ✅ No docblock at all — the signature says everything
public function getUser(int $id): User
```

**Keep a tag only when it carries what the type cannot:**

| Keep | Because |
| --- | --- |
| `@param array<int, User> $users` | Generics — `array` alone is not a contract |
| `@return list<string>` | Shape the native type can't express |
| `@throws PaymentDeclined` | Not in the signature at all |
| `@deprecated Use settle() — DEVX-4821` | Actionable, and the reference resolves |
| `@var Collection<int, Order>` | Static analysis genuinely needs it |
| `@phpstan-*`, `@psalm-*` | Read by a tool — these are code |

**Never:** `@author`, `@date`, `@version`, `@package` on every class, `@inheritDoc` on a method that adds nothing, or a summary line that restates the method name.

**Laravel specifics:**
- Migrations, form requests, and resource classes do not get docblocks for existing by convention.
- Eloquent `@property` blocks are worth keeping — they are the only place the schema surfaces to the IDE and to static analysis.
- Don't comment what Artisan generated. Generated scaffolding comments (`// Define the model's default values...`) go when the scaffolding is filled in.

---

## TypeScript / JavaScript — JSDoc & TSDoc

**In TypeScript, types are in the signature. JSDoc type tags are duplication:**

```ts
// ❌ @param and @returns restate the types
/**
 * Formats a price.
 * @param {number} cents - The price in cents
 * @param {string} currency - The currency
 * @returns {string} The formatted price
 */
function formatPrice(cents: number, currency: string): string

// ✅ The one fact the types don't carry
/** Rounds half-up, unlike Intl's default banker's rounding. */
function formatPrice(cents: number, currency: string): string
```

Rules:

- **No `{type}` annotations in TSDoc.** Ever. The compiler owns types.
- **No `@param` line that is the parameter name in prose.** `@param userId - The user id` is noise.
- Keep `@throws`, `@deprecated` (with a replacement and a ticket), `@example` when the usage is genuinely non-obvious, and `@see` when the link resolves.
- **Never** `/** Constructor */`, `/** Getter for name */`, or a summary that is the function name with spaces.
- Plain JavaScript is the exception: with no compiler, `@param {string}` is a real contract. Keep it there.
- Directives are code, not comments — never strip `// @ts-expect-error`, `// eslint-disable-next-line`, `/* @__PURE__ */`, `"use client"`.

**React / component files:** a component does not get a docblock for existing. A prop that needs explaining usually needs a better name or a narrower type. Comment the effect that is subtle, not the JSX that is obvious.

---

## Python — Docstrings

PEP 257 governs shape; the earning test governs existence.

```python
# ❌ Says nothing the signature doesn't
def get_name(self) -> str:
    """Returns the name."""

# ✅ No docstring
def get_name(self) -> str:

# ✅ Earns it — states the contract the types can't
def window(self, start: int, end: int) -> list[Row]:
    """Half-open: start is included, end is not. Raises if start > end."""
```

Rules:

- **Type hints replace type documentation.** No `:type x: int`, no `Args:` block that lists parameter names and their types with no added meaning.
- One-line docstring for a one-line fact: closing quotes on the same line, imperative mood ("Return the window", not "Returns the window" — though be consistent with the file).
- A multi-section Google/NumPy docstring is for published API surface where every section carries a real fact. It is not the default shape.
- `"""Initialize the class."""` on `__init__` — delete.
- Wrap docstrings and comments at 72 columns (the standard-library convention) even when code wraps wider.
- Module docstrings: only when the module's purpose isn't its name.
- `# noqa`, `# type: ignore`, `# pragma: no cover` are code. Never strip them.

---

## Everything else

No annex. Apply the universal standard, plus the one transferable rule:

> Whatever the language's type system, signature, or annotation already states, the comment must not restate.
