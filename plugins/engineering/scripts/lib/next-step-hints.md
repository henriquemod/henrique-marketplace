# next-step hints

Canonical mapping from task status → next hspec command. This is the literal table
emitted by `hspec state next-command <status>` and used by the legacy script's
`emit_next_step_hint` helper to nudge the operator after assert failures and successful
transitions. Externalized from `hspec-state-impl.sh:next_command_for` for T-10.

The `hspec state next-command <status>` subcommand strips the `engineering:` prefix and
prints just the short form (e.g. `hspec-grill`).

| Status         | Next command                       |
| -------------- | ---------------------------------- |
| `initialized`  | `engineering:hspec-grill`          |
| `grilling`     | `engineering:hspec-grill`          |
| `grilled`      | `engineering:hspec-create-plan`    |
| `planning`     | `engineering:hspec-create-plan`    |
| `planned`      | `engineering:hspec-implement-plan` |
| `implementing` | `engineering:hspec-implement-plan` |
| `implemented`  | `engineering:hspec-audit`          |
| `auditing`     | `engineering:hspec-audit`          |
| `audited`      | `engineering:hspec-ship`           |
| `shipped`      | `engineering:hspec-archive`        |
| _(any other)_  | _(empty — no hint emitted)_        |

## Hint format

After a successful `transition --to <status>` or a failed `assert`, the script writes to
stderr:

```
Próximo passo: rode /clear para limpar o contexto, depois /engineering:hspec-<short>.
```

…where `<short>` is the value above with the `engineering:hspec-` prefix stripped. If the
status has no mapping, no hint is emitted (silent).
