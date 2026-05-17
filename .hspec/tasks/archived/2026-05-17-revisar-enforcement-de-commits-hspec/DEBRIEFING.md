# Política enxuta de commits para o fluxo hspec

A reclamação que disparou isso foi simples: os commits que o hspec produzia tavam virando muralha de texto — `## Outcome`, `## Files touched`, `## Wave summary`, lista de PASS/PASS/PASS, trailers `Spec-Task:` apontando pra `.hspec/...`, slug datado no escopo. Tudo isso é ruído pra quem lê o `git log` num PR.

Agora o `commit-task.sh` roda um único caminho estruturado: recebe `--stage`, `--subject` (Conventional Commits puro, vindo da skill), e o body de `--body`, `--body-file` ou do arquivo em `.commit-bodies/<stage>.md`. A validação ficou em `lib/hspec_commit.sh` como `hspec_validate_subject` e `hspec_validate_body`, e roda em toda invocação. Os quatro templates cerimoniais (grill, create-plan, audit, implement-plan) foram migrados pro formato de 0-3 bullets em prosa. Os modos legados `-m` e `-F --no-task` saíram inteiros, junto com qualquer caminho que emitia trailer `Spec-*`.

O resultado é que um commit hspec lido por qualquer reviewer parece commit de engenharia comum — `feat(commits): ...` + 0 a 3 bullets — sem nada gritando "isso aqui foi gerado por framework".

## O que pode pegar

### Por que sumiram os trailers `Spec-Task` / `Spec-Stage` / `Spec-Plan-Task`?

A gente cogitou três caminhos: manter como tava, manter só `Spec-Task` como ID estável, ou cortar tudo. Fomos com cortar tudo porque trailer é instrumentação interna do hspec — não tem por que poluir o `git log` de quem nem usa hspec. Reforça a regra "commit outcomes, not process" que travamos no grill.

Detalhe importante: a gente também considerou linkar pra artefato em `.hspec/tasks/<slug>/` via trailer, e descartou. `.hspec/` pode estar gitignored em repos consumidores (o plugin é instalado em repos arbitrários), então qualquer link vira dead link no histórico público.

**Se perguntarem:** se vier "mas como eu rastreio de volta pra task se precisar?", a resposta é que rastreabilidade fica restrita ao `.hspec/tasks/<slug>/` local — quem precisa abre o diretório. O histórico público é só código.

### Por que o body é tão curto (0 a 3 bullets, sem H2)?

A inspiração veio do GSD, que é a referência raiz do hspec — lá a filosofia é "commit outcomes, not process", body de 2-3 bullets, sem seção nominal. A pesquisa externa que rodamos confirmou: prática 2024-2026 é Conventional Commits + body curto explicando o "por quê". Listas de PASS, listas de arquivos, narração de processo tudo isso é ruído — CI cobre o que passou, `git show --stat` cobre arquivos, e processo envelhece imediatamente.

A diferença pro GSD é que a gente mantém commit por stage transition (grill, plan, audit, implement-plan), porque diferente do GSD esses stages produzem outcome semântico distinto — decisões locked, plano formal, audit verdict não são intermediários.

**Se perguntarem:** se vier "3 bullets é pouco pra plano grande", a resposta é que o body não substitui plan.md — quem quer detalhe abre o artefato. O body do commit é gancho de leitura rápida, não índice. Se vier "e se eu precisar de 5 bullets?", o validator avisa em >3 e rejeita em >5 — força a escolha.

### Por que o slug datado saiu do escopo, e o nome do stage saiu do subject?

Mesma linha de raciocínio dos trailers: se trailer expõe framework, slug no escopo (`refactor(2026-05-17-revisar-enforcement-de-commits-hspec): ...`) expõe igual ou mais. Conventional Commits canônico usa área do código no escopo, não ID de task. Reviewer humano não precisa decifrar slug pra entender o commit.

O nome do stage (`grill`, `plan`, `audit`, `implement-plan`) também caiu, pelo mesmo motivo: stage é gatilho interno — escolhe o `type` default, dispara transição de state — mas nunca aparece como texto. Subject descreve o ASSUNTO da mudança, extraído do conteúdo do artefato ou do diff. Por isso o subject de um commit que registra decisões do grill virou algo como `docs(commits): registrar decisões sobre filosofia de commit bodies` em vez de `docs(.hspec/grill): grill 2026-05-17-...`.

**Se perguntarem:** se vier "como eu sei que esse commit veio do hspec olhando o log?", a resposta é que você não sabe — e é justamente o objetivo. O hspec é andaime, some antes do PR sair. Se precisar do rastro, ele tá no `.hspec/tasks/<slug>/` local, não no histórico público.

### Por que o enforcement é mecânico via regex, não só guideline?

A gente cogitou só documentar as regras nos templates e deixar a disciplina por conta do agente. Rejeitamos rápido: agentes deslizam entre sessões. Sem freio mecânico, anti-patterns como `## Outcome`, `Files touched`, listas de arquivos voltam porque "parecem melhores" isoladamente. Regex catch é barato e mantém consistência cross-session.

A implementação ficou em `lib/hspec_commit.sh` (não dentro do `commit-task.sh`) por testabilidade — `hspec_validate_subject` e `hspec_validate_body` são sourceáveis sem side effect, e tem suite dedicada só pra eles. A regra do anti-arquivo é dupla: rejeita bullet que casa `^- [^ ]*/[^ ]+$` (path com barra) OU `^- [^ ]+\.(ts|js|sh|md|...)$` (filename com extensão de código).

Tem uma evidência meta-irônica de que o contrato morde: durante a própria execução dessa task, um dos commits de migração de template foi rejeitado pelo validator porque o subject escolhido continha o token `grill` standalone — exatamente o leak guard que essa refator introduziu. A gente aceitou o bundle e seguiu (ver "O agente decidiu sozinho").

**Se perguntarem:** se vier "e se eu precisar mesmo escrever `## Algo` num body?", a resposta é que você não precisa — se o conteúdo cabe em 3 bullets, cabe sem H2; se não cabe, o lugar dele é em `.hspec/tasks/<slug>/` ou na PR description. Se vier "regex não vai ter falso positivo?", a gente prefere falso positivo (você reescreve o subject) a falso negativo (o anti-pattern vaza).

### Por que o T-01 e o T-02 foram commitados juntos?

O plano tinha T-01 (refator do lib `hspec_commit.sh`) e T-02 (refator do `commit-task.sh`) como independentes no `depends_on`. Quando o executor foi rodar, a gente percebeu que isso bricka o tool no meio do caminho: o `commit-task.sh` antigo chama `hspec_build_subject` com 3 args e `hspec_build_trailers` — ambos removidos pelo T-01. Commitar T-01 sozinho deixaria o `commit-task.sh` quebrado até o T-02 cair.

Bundlamos os dois num commit atômico. O verificador já tinha aprovado cada um independentemente; o que se perdeu foi a granularidade de commit por task. A alternativa seria criar shim no `hspec_build_subject` mantendo a assinatura antiga — rejeitamos porque diverge do spec do T-01 e introduz código que ia ser deletado no mesmo PR.

**Se perguntarem:** se vier "isso não fere a invariante de commit-por-task do implement-plan?", a resposta é que sim, e tá registrado como desvio em `decisions.json` (#8). Bundling é a saída segura quando uma task muda contrato consumido pela própria toolchain de implementação. Se vier "outras tasks também foram bundlados?", sim — duas (T-05+T-06 e T-07+T-08) por staging concorrente, ver próxima seção.

## O agente decidiu sozinho

- **T-07 + T-08 num commit só (`e2e7a95`).** Wave 3 stageou as duas migrações de SKILL.md concorrentemente. Quando o commit do T-07 rodou, ambos os arquivos já tavam no index, então o commit pegou os dois. O commit subsequente do T-08 virou no-op. O racional pra aceitar (em vez de `git reset` + re-stage) é que o blast radius do reset seria maior que o ganho do commit boundary separado — verificador já tinha aprovado os dois.

- **T-05 + T-06 num commit só (`874d2d3`), com twist.** O T-05 era pra commitar com subject `migrate grill SKILL body template`. O `hspec_validate_subject` — que essa refator introduziu — rejeitou porque `grill` é token standalone proibido (decisão #6, leak guard). Os arquivos staged do T-05 acabaram entrando no commit do T-06. A gente aceitou e documentou como evidência de que o contrato funciona: o validator caçou o próprio orquestrador mid-migration.
