# next-step hints

Canonical mapping from task status → next hspec command. This is the literal table
emitted by `hspec state next-command <status>` and used by the legacy script's
`emit_next_step_hint` helper to nudge the operator after assert failures and successful
transitions. Externalized from `hspec-state-impl.sh:next_command_for` for T-10.

The `hspec state next-command <status>` subcommand strips the `hspec:` prefix and
prints just the short form (e.g. `grill`).

| Status         | Next command                       |
| -------------- | ---------------------------------- |
| `initialized`  | `hspec:grill`          |
| `grilling`     | `hspec:grill`          |
| `grilled`      | `hspec:create-plan`    |
| `planning`     | `hspec:create-plan`    |
| `planned`      | `hspec:implement-plan` |
| `implementing` | `hspec:implement-plan` |
| `implemented`  | `hspec:audit`          |
| `auditing`     | `hspec:audit`          |
| `audited`      | `hspec:ship`           |
| `shipped`      | `hspec:archive`        |
| _(any other)_  | _(empty — no hint emitted)_        |

## Hint format

After a successful `transition --to <status>` or a failed `assert`, the script writes to
stderr:

```
Próximo passo: rode /clear para limpar o contexto, depois /hspec:<short>.
```

…where `<short>` is the value above with the `hspec:` prefix stripped. If the
status has no mapping, no hint is emitted (silent).
