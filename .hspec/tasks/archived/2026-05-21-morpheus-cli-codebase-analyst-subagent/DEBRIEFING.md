# Morpheus como entry point canônico do hspec

O hspec tava lendo código de forma ad-hoc — cada skill (grill, create-plan, implement-plan, audit) inventava o próprio jeito de varrer repositório, gastando contexto e divergindo entre si. A gente concentrou isso num agente único: `plugins/engineering/agents/codebase-analyst.md`. Skills amplas mandam pergunta aberta pro analyst e recebem prosa Explore-style com refs `file:line`; agents narrow (plan-builder, plan-decomposer, plan-vs-code-verifier, debriefing-code-judge) recebem CLI direto via `plugins/engineering/agents/shared/MORPHEUS-DIRECT-CLI.md`.

Pra isso funcionar sem condicional em todo prompt, Morpheus virou hard requirement do hspec (ADR-0001). O enforcement mora num lugar só: `plugins/engineering/lib/cmd-doctor.sh` (novo `hspec doctor` subcommand) que checa install e roda `morpheus init` por-repo. Toda skill de stage lê `shared/PRECONDITIONS.md`, que agora tem a seção "Dependency preconditions" mandando rodar o doctor no preâmbulo.

E pra manter o índice fresco sem confiar em PostToolUse hook (que escapa em codex apply_patch, merge, etc.), `plugins/engineering/scripts/commit-task-impl.sh` chama `morpheus sync` no success path de `hspec commit run`. Um choke point só.

## O que pode pegar

### Morpheus como hard requirement em vez de graceful degradation

A alternativa óbvia era detectar Morpheus em runtime e cair pra grep/Read quando ausente. A gente rejeitou: graceful-degradation força condicional ("if morpheus available then... else...") em todo prompt modificado, e isso é receita de drift entre skills. Cada skill ia interpretar o fallback do próprio jeito, e em 3 meses ninguém ia confiar mais no caminho "feliz".

Indo de hard requirement, o contrato dos prompts fica único: o analyst assume `status:ready` e ponto. O custo é install obrigatório, mitigado pelo doctor que dá mensagem de erro acionável. ADR-0001 documenta a decisão pra quem chegar depois.

**Se perguntarem:** "e quem não tem Morpheus instalado?" — o doctor falha no preâmbulo da primeira skill que rodarem, com instrução de install. Não é silent failure. "E pra linguagem fora de Rust/TS/JS/PHP?" — aí o analyst usa Bash/Read/Grep/Glob como fallback dentro do próprio prompt; Morpheus é first-choice, não único.

### `hspec doctor` como gate único

A gente podia ter espalhado a checagem de install/init em cada skill, ou enfiado no `bin/hspec` direto. Escolhemos um subcommand dedicado em `lib/cmd-doctor.sh` por dois motivos: (1) skills só precisam de uma linha no preâmbulo ("run hspec doctor"), e (2) a lógica de init per-repo fica num lugar só — fácil de evoluir quando Morpheus mudar de interface.

O doctor faz check de install e roda `morpheus init` se o repo não tiver índice. Explicitamente recusa full-rebuild — se algo tá corrompido, é o dev que decide nukar. Isso veio do supersede do plano original (o agente ia auto-init): migramos a responsabilidade inteira pro doctor pra manter o contrato do analyst limpo (assume ready, não bootstrappa nada).

**Se perguntarem:** "por que `hspec-new-task` não tem o preâmbulo explícito?" — ela já required-read `PRECONDITIONS.md`, então o gate chega transitivamente. Decisão deliberada pra não duplicar. "E se o doctor falhar no meio de uma stage?" — falha no preâmbulo, antes do trabalho real começar; a skill aborta com mensagem do doctor.

### `hspec commit run` chamando `morpheus sync` automaticamente

`scripts/commit-task-impl.sh` agora dispara `morpheus sync` no success path do commit. A alternativa era confiar em PostToolUse hook do Claude Code, mas isso escapa em vários paths: codex `apply_patch`, merges externos, scripts que mexem em arquivo fora do Edit tool. O commit é o único choke point que toda mudança real passa.

O acoplamento é intencional. Se o sync falhar, a gente quer saber na hora do commit, não três skills depois quando o analyst devolver índice stale.

**Se perguntarem:** "e se `morpheus sync` for lento e atrasar o commit?" — sync incremental é barato; e mesmo que custe, o trade-off é favorável vs. analyst trabalhando em índice velho. "Bloqueia commit se o sync falhar?" — não, sync roda no success path; o commit já tá feito. O sync é best-effort com log.

### Skills amplas delegam, agents narrow recebem CLI direto

Duas formas de integração no mesmo PR pode parecer inconsistente, mas é proposital. Skills amplas (grill, create-plan, implement-plan, audit) fazem exploração open-ended — fit perfeito pro analyst que devolve prosa rica e consome o contexto dele, não o da skill. Agents narrow já têm escopo cirúrgico (plan-builder monta um plano, plan-vs-code-verifier confere uma task); pra eles, abrir subagent é overhead — recebem o snippet `MORPHEUS-DIRECT-CLI.md` no prompt e chamam Morpheus direto.

A divisão sai do tipo de pergunta: "me explica esse subsystem" vai pro analyst; "esse symbol existe no arquivo X?" é direct CLI.

**Se perguntarem:** "por que não padronizar tudo num caminho só?" — padronizar pra analyst gasta contexto à toa em lookup pontual; padronizar pra direct CLI tira a vantagem de delegação em exploração aberta. Os dois caminhos atendem necessidades diferentes. "O shared snippet vai virar problema de manutenção?" — é um arquivo só (`MORPHEUS-DIRECT-CLI.md`), referenciado por 4 agents; quando Morpheus mudar, muda num lugar.

## Ficou em aberto

- O snippet `agents/shared/MORPHEUS-DIRECT-CLI.md` é uma convenção nova de compartilhar instrução entre agents; se a gente repetir esse padrão pra outras ferramentas, vale formalizar onde mora e como é versionado.
- Dois mismatches de regex nos verifiers de Phase 02/T-04 foram false positives nos critérios de verificação (não na implementação). Não impactam runtime, mas se alguém rodar os testes desses critérios pode estranhar.

## O agente decidiu sozinho

- Criação do `MORPHEUS-DIRECT-CLI.md` como arquivo compartilhado: a decisão #8 falava em "1 novo + 8 modificados", e tecnicamente isso adiciona um segundo arquivo novo. O planner optou pelo shared snippet pra evitar drift entre os 4 prompts narrow que precisavam da mesma instrução — anti-duplicação venceu fidelidade literal à contagem.
- Adicionar `Bash` no frontmatter do `plan-decomposer.md`: decisão de implementação pra ele conseguir invocar Morpheus CLI direto, consistente com o resto dos agents narrow que receberam o snippet.
