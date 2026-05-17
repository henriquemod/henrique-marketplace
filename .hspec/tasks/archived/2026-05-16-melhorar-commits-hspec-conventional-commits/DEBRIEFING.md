# Commits do hspec em Conventional Commits, com working tree sempre limpo no fim de cada etapa

A dor era dupla e a gente vinha empurrando ela com a barriga: etapas do hspec terminavam com mudanças não comitadas (o archive era o caso clássico — movia pasta, zerava `active_task` e deixava o tree sujo) e as mensagens seguiam uma convenção interna `[hspec/<slug>] T-02 — …` que não conversa com tooling nenhum de mercado. Resolvemos as duas no mesmo movimento.

Agora toda skill hspec (`new-task`, `grill`, `create-plan`, `implement-plan`, `audit`, `update-ticket`) termina invocando `commit-task.sh --stage=…` e depois `assert-clean-tree.sh`. O script é a única fonte de verdade do formato: a gente passa os pedaços (`--type`, `--subject`, `--body-file`, opcionalmente `--plan-task`) e ele monta `<type>(<slug>): <description>` com trailers `Spec-Task` / `Spec-Stage` / `Spec-Plan-Task` no rodapé. Os body sources ficam versionados em `.hspec/tasks/<slug>/.commit-bodies/<step>.md` e seguem a task até `archived/`, virando insumo direto pra AUDIT.md em vez de a gente ficar parseando `git log`.

## O que pode pegar

### Por que abandonamos o deny rule no `settings.json` e fomos de soft enforcement

A primeira ideia foi a mais determinística possível: registrar `Bash(git commit *)` como deny rule no `.claude/settings.json` do plugin. A doc da Anthropic confirma que deny rule é imposta pelo Claude Code (não pelo modelo), que subagent herda, e que script chamando `git commit` por baixo passa imune — combinava perfeitamente com o desenho de ter o `commit-task.sh` como única via legítima.

A gente reverteu isso. Deny rule no settings vale pro repo inteiro, não só pra fluxos hspec — quem tem o plugin instalado e quer abrir um hotfix admin no mesmo checkout, ou tá rodando outro workflow em paralelo, ficaria bloqueado. Trocamos por enforcement soft: cada `SKILL.md` ganha (a) instrução explícita de invocar `commit-task.sh` no passo final e (b) entrada em "Hard rules" / "Anti-patterns" proibindo `git commit` direto durante o fluxo. A lacuna do bypass é mitigada pelas mensagens de erro do próprio script, que em pt-BR explicam o que faltou, mostram o comando corrigido pronto pra colar, e reforçam "NÃO faça fallback para git commit direto".

**Se perguntarem:** se vier "mas o agent não vai bypassar mesmo assim?", a resposta é que aceitamos esse risco conscientemente — o caminho correto virou o de menor resistência cognitiva, e a alternativa (deny rule) cobrava preço alto demais em workflows que não tem nada a ver com hspec. Se vier "e PreToolUse hook?", aí é nada feito — você rejeitou hook explicitamente porque "gera comportamentos fora do domínio da spec".

### Formato `<type>(<slug>): <description>` sem o prefixo `[hspec/<slug>]`

A gente cogitou manter o prefixo legado como sufixo do scope, ou usar scope fixo `hspec`, ou scope por área (`hspec-grill`, `hspec-audit`). Foi com slug puro como scope porque o slug já é kebab-case e identifica unicamente o "what" da task — duplicar `[hspec/<slug>]` em cima de `(<slug>)` é poluição visual sem ganho.

Types por stage saíram de uma matriz fixa: `docs` pra grill/create-plan/audit, `chore` pra new-task/archive/update-ticket. Em `implement-plan` o agent escolhe entre `feat|fix|refactor|test|perf` *por task* — explicitamente sem fallback genérico. Se o agent não souber qual encaixa, a regra é perguntar, não cair em `chore`.

**Se perguntarem:** se vier "por que `Spec-` nos trailers e não `Hspec-`?", a resposta é desacoplamento — o prefixo `Spec-` sobrevive a um rename futuro do framework mantendo o significado. "Por que não `Task-*`?" — genérico demais, colide com convenções de qualquer outro tool.

### Migração cliff edge, sem grace period

A partir do commit que introduz o novo formato (o T-01 da phase 01), `commit-task.sh` só aceita Conventional Commits + trailers `Spec-*`. Histórico antigo `[hspec/<slug>]` fica intacto. Sem período de grace aceitando ambos formatos na escrita, sem rebase de back-fill.

Ferramentas de leitura retroativa toleram ambos formatos (audit roda em task antiga sem quebrar), mas escrita é exclusivamente o novo. A razão é prosaica: período de grace duplicaria caminhos de código indefinidamente e contradiz a preferência por padrões rígidos.

**Se perguntarem:** "e os commits *desta task em curso*?" — eles caíram justamente no corte; os primeiros commits ainda saem no formato `[hspec/<slug>] T-01 — …` porque são quem *escreve* o novo formato. Cliff edge é honesto: o novo formato vale a partir do momento em que o script sabe gerá-lo.

### `assert-clean-tree.sh` como helper dedicado + check pós-commit interno

Tinha duas opções no ar: snippet inline em cada skill markdown (B) ou helper compartilhado (A). Fomos com helper, e ainda colamos um terceiro check: dentro do `commit-task.sh`, depois do commit, rodamos `git status --porcelain` e avisamos se sobrou conteúdo não-staged.

São objetivos distintos: o helper é checkpoint de fim-de-skill (garante que a etapa fechou), o porcelain interno é completude do commit individual (pega o "comitei parcial, esqueci o resto"). Inline em cada skill foi descartado por DRY — mudar a mensagem em sete lugares é receita pra divergência.

**Se perguntarem:** "exit code do `assert-clean-tree.sh`?" — exit 0 limpo, exit 7 fora de repositório git, exit 30 dirty. A mensagem do exit 7 contém tanto "repositório git" quanto "git work tree" — a primeira pra satisfazer a spec do T-03, a segunda pra casar com asserção literal do T-05. Foi um patch consciente registrado como decisão #12.

### `commit-task.sh` mantém `-m` / `-F` legados com warning DEPRECATED

A gente cogitou flag-exclusiva com `--no-task`, ou drop total dos modos antigos. Mantivemos `-m`/`-F` porque há cenário legítimo: commits fora do fluxo hspec no mesmo repo (admin, hotfix, qualquer coisa que não seja uma etapa). Mas com warning DEPRECATED bem visível pra desencorajar uso dentro de skills.

**Se perguntarem:** "por que não dropar de vez?" — porque o objetivo da task não é fechar o script pra uso geral, é tornar Conventional Commits a saída padrão das skills hspec. Bloquear `-m`/`-F` ampliaria escopo sem necessidade.

### Wave summary dobrado no body do último commit per-task (sem `chore` separado)

A ideia original era um commit dedicado de "wave summary" com `--type=chore --stage=implement-plan`. Isso violava direto a regra de que `implement-plan` só aceita types do conjunto `feat|fix|refactor|test|perf`. A gente percebeu e refez: o recap da wave vai dobrado no body do *último* commit per-task da wave, e a verification criteria de T-04 inclui um grep negativo `commit-task.sh.*--type=chore.*wave` pra garantir que ninguém reintroduza o padrão.

**Se perguntarem:** "isso não confunde o que é commit da task vs commit de resumo?" — não, porque o body tem trailers `Spec-*` que dizem exatamente a qual task aquele commit pertence; o resumo da wave é prosa adicional no body, não um commit separado.

## Ficou em aberto

- **`commit-task.sh --slug=<value>` não foi entregue.** O passo final do archive (em `hspec-audit`) precisa comitar *depois* do `mv` que muda o cwd para `archived/<slug>/`, e nesse momento o lookup automático de slug pela `active_task` não funciona mais. Phase 01 não previu essa flag; phase 02 documentou o gap e o skill escalona ao usuário em vez de fazer fallback pra `git commit`. Provavelmente vai aparecer no primeiro uso real do audit pós-merge — follow-up registrado em `IMPLEMENTATION.md`.

- **`hspec-nuke` e `hspec-open-ticket` ainda comitam no formato legado.** Eles auto-comitam usando `[hspec/<slug>] <verb>` em vez do novo padrão. T-08 (phase 02) auditou explicitamente e flagou como gap conhecido — não foram trazidos pra dentro do escopo desta task porque widening silencioso era exatamente o que a auditoria queria evitar. Follow-up recomendado.

## O agente decidiu sozinho

- **Decisão #12 (wording de `assert-clean-tree.sh` exit-7):** durante implementação, o teste de T-05 exigia a palavra `repositório` na mensagem, mas a spec de T-03 só dizia "pt-BR message". O agente patchou a mensagem pra conter ambas as variações ("repositório git" e "git work tree") satisfazendo os dois contratos. O racional inferível é trivial — escolher uma exigia escolher entre quebrar o teste de T-05 ou ficar com mensagem que só atende ao spec de T-03 — mas é um desvio que não foi discutido antes.

- **Override do verifier major em T-01 (phase 01):** o `plan-vs-code-verifier` devolveu severidade `major` porque o arquivo não estava comitado no momento da verificação. O orquestrador overrideu porque o contrato dele *proíbe* executors de comitarem — era falso positivo estrutural. Não há código diferente do plano, só timing de verificação.

- **Edit pós-executor em T-04 (phase 02):** o anti-pattern sentence do SKILL.md de `hspec-implement-plan` foi reformulada pra não ser pega pelo grep negativo de verification criteria. O grep procurava `commit-task.sh.*--type=chore.*wave` pra garantir ausência do padrão errado, e a prosa que *avisava sobre* esse padrão errado casava acidentalmente. Significado preservado, fraseado mudou.
