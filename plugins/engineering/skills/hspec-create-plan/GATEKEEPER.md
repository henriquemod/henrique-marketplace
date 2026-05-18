# Gatekeeper protocol

## Step 1.5 — Gatekeeper (pre-planning)

Esta skill atua como **gatekeeper puro**: ela NAO dispara Codex nem o visual companion. Ela apenas consulta o estado declarativo dos gates (UI e research) e decide se prossegue para o loop de revisao do Step 2 ou aborta apontando para a skill irma responsavel.

### CLI surface (D12)

Duas flags individuais e explicitas, sem forma generica `--skip-gate <name>` (D12: descoberta sobre extensibilidade abstrata):

- `--skip-ui-phase` → mapeia para ``hspec research gates` --skip ui`.
- `--skip-research` → mapeia para ``hspec research gates` --skip research`.

Ambas sao puras decisoes de runtime — NUNCA persistidas em `state.json`. As flags `state.json.{ui,research}.required` sao escritas pela synthesis-check do grill (T-04 desta fase), nao por esta skill.

### Lazy schema migration

Tasks predando o schema podem nao ter os blocos `ui` / `research` em `state.json`. Antes do gatekeeper (proximo bloco), materialize os blocos com default `required: false` para que skills downstream e a synthesis-check do grill possam mutar idempotentemente sem branch especial de "create-on-write". O snippet abaixo eh idempotente — o operador `//` retorna o bloco existente quando ele ja existe:

```bash
# Lazy schema migration: backfill ui/research blocks with required:false
# for tasks predating the schema. Idempotent (jq // {required:false}).
TS=$(jq -r '.active_task' .hspec/state.json)
SF=".hspec/tasks/$TS/state.json"
TMP="$SF.tmp"
jq '
  .ui = (.ui // {required: false})
  | .research = (.research // (.research // {required: false}))
' "$SF" > "$TMP" && mv "$TMP" "$SF"
```

Este bloco roda incondicionalmente a cada invocacao (e barato e idempotente).

### Gatekeeper invocation

Apos a migration, chame ``hspec research gates``:

```bash
hspec research gates \
  [--skip ui]    # quando --skip-ui-phase foi passado para hspec-create-plan
  [--skip research]  # quando --skip-research foi passado
```

Capture o stdout JSON em uma variavel e parse com `jq`:

- Se `.any_blocking == false` → siga para o Step 2 (revision loop).
- Se `.any_blocking == true` → ABORTAR. Para cada gate com `.blocking == true`, monte uma mensagem pt-BR usando `name`, `artifact_path` e `skill_to_invoke` do JSON:

  ```
  Gate bloqueante: <name> requer <artifact_path>.
  Rode <skill_to_invoke> primeiro, ou passe --skip-<gate-flag> para bypass explicito.
  ```

  Abortar significa: NAO transicione para `planning`, retorne ao usuario com contexto de exit nao-zero. O gatekeeper NUNCA muta state.

### Escape hatch (D4)

Mesmo apos um gate ter sido bypassado via `--skip-*`, ou em tasks cuja `required` ainda eh `false`, o usuario PODE invocar `/engineering:hspec-ui-research` ou `/engineering:hspec-research` manualmente — as skills irmas nao exigem a flag para rodar. O gatekeeper aqui governa unicamente a decisao "bloquear/seguir" do `hspec-create-plan`; ele nao impede execucoes ad-hoc das siblings.
