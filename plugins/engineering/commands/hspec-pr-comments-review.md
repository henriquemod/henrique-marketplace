---
description: Resolver comentários não-resolvidos do PR da task hspec ativa — invoca a skill `engineering:hspec-pr-comments-review` para triagear cada thread, aplicar fixes ou responder. Opcional e repetível por rodada de review, requer task em estado `shipped` (PR aberto).
---

You are the entry-point shim for the `hspec-pr-comments-review` stage of the hspec framework. This command is a thin wrapper — toda a lógica determinística e o protocolo de resolução vivem na skill `engineering:hspec-pr-comments-review` (SKILL.md). Não duplique aqui o conteúdo da skill.

User invoked with: `$ARGUMENTS` — geralmente vazio. Pode conter um número/URL de PR explícito quando o usuário quer rodar fora da task ativa.

## Pré-condição

- A task hspec ativa precisa estar em estado `shipped` (PR já aberto via `/engineering:hspec-ship`).
- Se não houver task ativa nem PR explícito em `$ARGUMENTS`, a skill aborta com mensagem canônica.

Este stage é **opcional e repetível**: pode ser invocado quantas vezes forem necessárias por rodada de code review, conforme reviewers deixam novos comentários. Não transiciona o estado da task.

## Ação

Invoque a skill `engineering:hspec-pr-comments-review` para resolver os comentários não-resolvidos do PR da task ativa (ou do PR informado em `$ARGUMENTS`). A skill é responsável por:

- Listar threads não-resolvidas.
- Triagear cada comentário (válido vs. inválido) e decidir entre aplicar fix ou responder.
- Persistir o resultado no artefato apropriado da task, sem reabrir gates anteriores.

## Notes

- Sem efeito colateral na state machine — `shipped` permanece `shipped` após a rodada.
- Para abrir PR antes de rodar este command, use `/engineering:hspec-ship`. Para arquivar a task depois que o PR for mergeado, use `/engineering:hspec-archive`.
