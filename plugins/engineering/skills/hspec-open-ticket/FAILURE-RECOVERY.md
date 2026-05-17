# hspec-open-ticket — Failure recovery

Surface esta documentação somente quando o operador encontrar uma das falhas abaixo. Para o caminho-feliz e o procedimento normal, leia `SKILL.md`.

## Step 4 falha (`ok: false` ou exit não-zero)

State intocado, sem rename, sem commit. Tmpfile descartado. Usuário pode re-rodar após resolver o erro.

## Step 6 falha após Step 5 (state já gravou `jira.*`)

Surface o erro do `git mv` ou do `jq`, instruir rename manual:

```bash
git mv .hspec/tasks/<OLD>/ .hspec/tasks/<NEW>/
# editar .hspec/state.json: ajustar active_task
```

Os campos `jira.*` já persistidos ficam — são corretos e serão commitados na próxima ação manual do usuário.
