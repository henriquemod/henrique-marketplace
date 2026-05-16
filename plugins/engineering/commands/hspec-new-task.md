---
description: Start a new hspec task. Captures raw intent, goal, scope, and open questions into .hspec/tasks/<slug>/TASK.md. Entry point of the hspec framework.
---

You are orchestrating the entry point of the hspec workflow. Your job is to bootstrap the `.hspec/` workspace, validate that no task is currently active, generate a deterministic slug, then dispatch the `hspec-new-task` skill to capture intake, and finalize state files.

User invoked with: `$ARGUMENTS` — may be empty or may contain a brief description of the desired task.

> Nota: este command **não** invoca a máquina de estado (não há task ativa ainda). A validação de "task ativa em curso" é feita lendo `.hspec/state.json` diretamente após o bootstrap.

> Propagação de erros: a stderr de qualquer script invocado abaixo (`init-hspec.sh`, `gen-slug.sh`) é propagada ao usuário **as-is**. Não reescreva nem traduza essas mensagens.

## Step 1 — Bootstrap workspace and generate slug

1. Run `plugins/engineering/scripts/init-hspec.sh --idempotent`.
   - Garante que `.hspec/` existe com a estrutura mínima (`.hspec/state.json` com `{"active_task": null}` se ausente, `.hspec/tasks/` etc.).
   - É idempotente: rodar múltiplas vezes não destrói estado existente.
   - Se falhar, propague a stderr e aborte.

2. Leia `.hspec/state.json`. Se `active_task` for não-nulo:

   - Leia `.hspec/tasks/<active_task>/state.json` para obter o `status` atual.
   - Aborte com:

     > Já existe uma task ativa: `<slug>` (estado: `<status>`).
     >
     > Para finalizar, use `/engineering:hspec-audit`. Para abortar, use `/engineering:hspec-archive`. A regra do framework é uma task ativa por vez.

   - Não prossiga.

3. Obtenha um título inicial (use `$ARGUMENTS` se não-vazio; caso contrário, peça ao usuário uma frase curta descrevendo a task).

4. Run `plugins/engineering/scripts/gen-slug.sh "<title>"` para obter o slug determinístico (formato `YYYY-MM-DD-<kebab>`, com desambiguação default em caso de colisão). Use a stdout do script como o slug final — **não** reaplique qualquer transformação (lowercasing, dedup, kebab-casing, etc.) no slug retornado. Toda essa lógica vive dentro do script.

## Step 2 — Invoke the skill

Antes de dispatchar a skill, resolva o modelo canônico via wrapper:

```bash
plugins/engineering/scripts/dispatch-agent.sh --agent hspec-new-task --tier haiku
```

- stdout: `model=<canonical-name>` — leia e passe ao Task tool quando dispatchar a skill.
- stderr: `[hspec] dispatching ...` vem do wrapper. Commands NÃO emitem o log de dispatch por conta própria — apenas o wrapper emite.
- `--tier` é obrigatório aqui (alvo é skill, não agent file em `agents/`).

Dispatch the `hspec-new-task` skill via the Skill tool. Passe `$ARGUMENTS` como hint inicial de intent e o slug já resolvido (do Step 1) como o slug autoritativo da task.

A skill é responsável por:
- Capturar raw intent verbatim.
- Propor a interpretação de goal.
- Capturar scope opcional e open questions.
- Escrever `TASK.md`, o `state.json` da task, e atualizar `.hspec/state.json` com `active_task: <slug>`.

Consulte o SKILL.md da skill para o protocolo exato de intake.

## Step 3 — Confirm

Após a skill retornar, verifique:

1. `.hspec/tasks/<slug>/TASK.md` existe e tem todas as quatro seções (Raw Intent, Goal, Scope, Open Questions).
2. `.hspec/tasks/<slug>/state.json` tem `status: "initialized"`.
3. `.hspec/state.json` tem `active_task: "<slug>"`.

Se algo estiver faltando ou inconsistente, surface o erro ao usuário e role back o diretório da task.

Caso contrário, output:

> Task `<slug>` criada. Próximo passo: `/engineering:hspec-grill`.

End the orchestration.
