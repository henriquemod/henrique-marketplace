# FINDINGS: 2026-05-17-revisar-enforcement-de-commits-hspec

**Generated:** 2026-05-17 | **Grilled decisions:** 7

## 1. Narrative thread

O incômodo inicial foi vago: "commit bodies grandes demais, com referência desnecessária". Inspeção do `git log` recente revelou três vetores concretos de bloat — listas de PASS/PASS/PASS reproduzindo o que CI cobre, listas de arquivos reproduzindo `git show --stat`, e narração de processo (`## Wave summary`, `## Outcome`) que envelhece imediatamente. A pesquisa externa via Gemini (research log: `20260517T021237Z-quais-so-as-prticas-atuais-2025-2026-recomendadas-pela-comun.md`) consolidou que a prática 2024-2026 é Conventional Commits + body curto explicando o "por quê" (decisão #1).

A primeira iteração tentou apoiar bodies enxutos em trailers `Spec-Findings`/`Spec-Plan`/`Spec-Audit` apontando para artefatos canônicos em `.hspec/tasks/<slug>/`. Foi descartada quando o usuário lembrou que `.hspec/` pode estar gitignored em repos consumidores — qualquer link para lá vira dead link no histórico público (decisão #2). Daí em diante o body precisa ser auto-suficiente.

A inspiração veio do GSD (`~/.claude/get-shit-done/references/git-integration.md`) cuja filosofia raiz é *"commit outcomes, not process"* — bodies de 3 bullets, sem seções H2. Adotamos a estrutura GSD mas mantivemos a cadência hspec (commit por stage transition), porque diferente do GSD os stages hspec produzem outcomes semânticos distintos — não são todos intermediários (decisão #3).

O usuário então puxou o princípio até a consequência: trailers `Spec-*` expõem framework e devem sair integralmente (decisão #4); o slug datado no escopo do subject expõe da mesma forma e também sai — escopo vira área temática/código (decisão #5); e o nome do stage hspec nunca deve aparecer como texto no commit — stage é gatilho interno, subject descreve o assunto da mudança extraído do artefato (decisão #6). Para garantir que essas regras sobrevivam ao deslize de agentes entre sessões, `commit-task.sh` aplica enforcement mecânico via regex (decisão #7).

O resultado é que um commit hspec lido por qualquer reviewer humano se parece com um commit de engenharia comum: `feat(web-research): linkar shared skill nos consumers` + 0-3 bullets — indistinguível de um repo sem hspec, mesmo nos stages cerimoniais (grill/plan/audit) cujo escopo passa a ser o assunto da task.

## 2. Out of scope (for this task)

- Mudar a cadência de commits do hspec (mover para filosofia GSD-pura de "só commita implement-plan + 1 metadata"). Considerado e rejeitado: hspec mantém boundary por stage porque `grill` (decisões locked) e `audit` (veredito) são outcomes semânticos distintos.
- Comportamento condicional via `git check-ignore .hspec/` para emitir trailers só quando `.hspec/` está tracked. Rejeitado: cria dois formatos divergentes para o mesmo stage, viola preferência por templates rígidos.
- Reformatar commits históricos já existentes no log. Out of scope: as novas regras valem para commits novos a partir da implementação; rewriting history não está em jogo.
- Mudar o formato das mensagens da skill `hspec-update-ticket` (comentário Jira pt-BR de 4 seções). Fora de escopo: é update de Jira, não de git.

## 3. Open for planner

- Como `commit-task.sh` recebe o subject pronto. Hoje algumas skills passam `--subject="grill <slug>"` derivando do stage; precisa virar `--subject="<texto temático livre>"` provido pelo agente da skill orquestradora, com o stage usado apenas para escolher o `type` default e disparar a transição de state. Restringido por decisões #5 e #6.
- Onde mora a regex de validação de body. Candidatos: dentro de `commit-task.sh` (mais simples), ou em `lib/hspec_commit.sh` (mais testável). Restringido por decisão #7 (precisa rejeitar `^## `, `>5 bullets`, e bullets-que-parecem-path-de-arquivo).
- Se os arquivos `.hspec/tasks/<slug>/.commit-bodies/<stage>.md` continuam fazendo sentido. Com bodies de 0-3 bullets, talvez `--body "texto inline"` baste. Decisão pertence ao planner (afeta DX da skill, não a estrutura final do commit).
- Como atualizar os templates de body que vivem dentro dos prompts das skills (`hspec-grill/SKILL.md`, `hspec-create-plan/SKILL.md`, `hspec-audit/SKILL.md`, `hspec-implement-plan`). Cada um tem hoje um template H2-pesado que precisa ser substituído pelo novo formato de 0-3 bullets — escopo cross-skill que o planner precisa mapear.
- Se o modo legado `-m` / `-F --no-task` do `commit-task.sh` é removido ou preservado. Restrição: novo modo estruturado nunca emite trailers; legacy não tem essa garantia.
- Limites mecânicos exatos do regex anti-bullets-de-arquivo. Sugestão registrada: `^- [^ ]+\.(ts|js|sh|md|json|py)$`. Planner pode estender a lista de extensões ou refinar para casar `path/with/slashes`.

## 4. Suggested entry points

- `plugins/engineering/scripts/commit-task.sh` — script principal a ser modificado (validação de body, remoção da emissão de trailers, recepção de subject sem prefixo de slug).
- `plugins/engineering/scripts/lib/hspec_commit.sh` — helpers de `hspec_build_subject`, `hspec_build_trailers`, `hspec_validate_subject`. `hspec_build_trailers` provavelmente desaparece; `hspec_build_subject` deixa de injetar slug.
- `plugins/engineering/scripts/lib/hspec_common.sh` — eventuais helpers compartilhados.
- `plugins/engineering/scripts/tests/` — testes do commit-task que precisam ser atualizados para a nova forma; especialmente `test_commit_task_in_worktree.sh`.
- `plugins/engineering/skills/hspec-grill/SKILL.md` (linhas que definem o template `.commit-bodies/grill.md`), `hspec-create-plan/SKILL.md`, `hspec-audit/SKILL.md`, `hspec-implement-plan/SKILL.md` — cada uma carrega um template de body H2-pesado que precisa migrar para o formato de 0-3 bullets.
- `.hspec/tasks/2026-05-17-revisar-enforcement-de-commits-hspec/research/20260517T021237Z-quais-so-as-prticas-atuais-2025-2026-recomendadas-pela-comun.md` — pesquisa externa âncora das decisões #1, #3.
