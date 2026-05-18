# Transition resolution protocol

Esta etapa transiciona o ticket Jira para o status que representa "PR aberto / aguardando teste" (tipicamente "Ready to Test"). Pulada inteira se `--no-transition` foi passado (ver seção `## Flags` do SKILL.md).

## 4.1 — Resolver transition_id (cache → inferência → ambiguidade)

Lê `state.jira.transitions_resolved` — objeto keyed por `intent`. Exemplo de shape:

```
{
  "post-pr": {
    "transition_id": "31",
    "to_status": "Ready to Test",
    "resolved_at": "<ISO8601>",
    "ticket_key": "AIP-1234"
  }
}
```

**Cache hit:** se existe entrada para intent `"post-pr"` E `ticket_key` bate com o ticket atual (`state.jira.ticket`): usa `transition_id` cacheado direto, **pula inferência** e segue para 4.2.

**Cache miss:** invoca:

```
python3 plugins/engineering/scripts/jira-list-transitions.py --ticket KEY
```

Parseia stdout como JSON no contrato D10: `{ok, transitions: [{id, name, to_status}, ...]}`. Em `ok:false` ou exit não-zero: Relay the diagnostic output to the user (scripts emit en-US; translate when surfacing) e aborta o step.

**Inferência semântica (LLM, NÃO regex):** com a lista de transições em mãos, o agente determina qual transição tem `to_status` que representa semanticamente "PR aberto / aguardando teste". Candidates típicos: `Ready to Test`, `Em Teste`, `QA`, `In Review`. Este é o **único** passo gerativo deste skill — criatividade LLM fora deste ponto específico (template do comentário, escolha de campos, reformulação de mensagens, etc.) é **proibida**.

**Ambiguidade:** se a inferência produz zero candidatos com confiança alta OU múltiplos candidatos empatados, dispatcha `AskUserQuestion` listando **cada transição retornada como uma opção discreta** (rótulo: `<name> → <to_status>`) mais a opção `Cancelar` (default). A escolha do usuário vira a transição resolvida; `Cancelar` aborta o step sem mutação.

## 4.2 — Persistir resolução ANTES de executar

Persiste a resolução em `state.jira.transitions_resolved["post-pr"]` via `jq` atomic (read → mutate → temp → `mv`), com shape:

```
{
  "transition_id": "<id>",
  "to_status": "<to_status>",
  "resolved_at": "<ISO8601 UTC now>",
  "ticket_key": "<state.jira.ticket>"
}
```

A persistência acontece **ANTES** da chamada a `jira-transition.py` — assim, mesmo que a transição falhe na rede, o cache de resolução fica disponível para o próximo rerun (evita re-inferir).

## 4.3 — No-op idempotente

Antes de invocar `jira-transition.py`, compara o `to_status` resolvido com `state.jira.transitioned_to`. Se forem **iguais**: emite linha pt-BR `Transição já aplicada (no-op) — ticket já está em "<to_status>".` e pula a chamada ao script. Segue para Step 5.

## 4.4 — Executar transição

Caso contrário, invoca:

```
python3 plugins/engineering/scripts/jira-transition.py --ticket KEY --transition-id ID
```

Parseia stdout JSON: `{ok, transition_id, from, to}`.

- **Sucesso (`ok:true`):** persiste `state.jira.transitioned_to = <to>` via `jq` atomic. Segue para Step 5.
- **Falha (`ok:false` ou exit não-zero):** relatar o diagnóstico ao usuário (scripts emitem en-US; traduzir ao surfacing) e **aborta o step**. O comentário do Step 3 **já foi postado** no Jira e permanece intacto; **NÃO retentar** a transição automaticamente (evita estados inconsistentes). O usuário pode rerun manualmente ou transicionar via UI do Jira.
