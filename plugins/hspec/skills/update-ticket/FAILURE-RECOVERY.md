# hspec-update-ticket — Failure recovery

Surface esta documentação somente quando o operador encontrar a falha abaixo. Para o caminho-feliz e o procedimento normal, leia `SKILL.md`.

## Falha de state-write após POST bem-sucedido

Se o POST do comentário retornou `ok:true` mas a mutação do `state.json` falhar (jq error, disco cheio, permissão, etc.):

- Surface um warning pt-BR **ALTO e visível** nomeando explicitamente o `comment_id` órfão (orphan) que ficou no Jira sem registro local.
- Instruir o usuário a reconciliar manualmente — adicionar a entrada à mão em `jira.updates[]` usando o `comment_id` reportado.
- **NÃO retentar o POST** sob nenhuma circunstância (evita comentário duplicado no ticket).
