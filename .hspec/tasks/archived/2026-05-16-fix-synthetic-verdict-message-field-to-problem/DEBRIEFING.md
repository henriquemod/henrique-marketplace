# Fix do shape de verdict: `message` virou `problem`

A gente tinha um defeito estrutural rondando o hspec: o `validate-verdict.sh` exige `issues[].problem` (rejeita com exit 14 qualquer outra coisa), mas dois lugares vivos no plugin ainda documentavam o campo como `issues[].message`. O mais grave era o synthetic-REVISE gate do `hspec-create-plan` — quando o `plan-builder` falha no loop de XML, o orquestrador escreve um verdict sintético pra forçar replanejamento; com o shape errado, esse próprio verdict era rejeitado pelo validador logo em seguida, derrubando a salvaguarda no momento em que ela mais devia atuar.

O fix em si é mínimo: dois renames de uma linha. Em `plugins/engineering/skills/hspec-create-plan/SKILL.md` o exemplo do gate passou a usar `"problem"`, e em `plugins/engineering/agents/plan-feasibility-judge.md` o contrato de output do judge também. Nada de novo código, nada de teste novo, nada que mexa no schema canônico.

## O que pode pegar

### Por que mexer no `plan-feasibility-judge.md` se a intent original só citava SKILL.md e plan-builder.md?

A intent vinha de um achado pontual em outra task, e listou SKILL.md + `plan-builder.md` como suspeitos. No grill a gente foi caçar todos os lugares vivos que produziam ou documentavam o shape — e descobriu duas coisas: `plan-builder.md` está limpo (a referência lá é ao gate, não ao corpo do verdict), e `plan-feasibility-judge.md` carrega o mesmo bug latente no contrato de output. Decidimos fechar os dois juntos em vez de deixar um follow-up, porque um feasibility verdict real escrito conforme a spec do agent seria rejeitado pelo `validate-verdict.sh` exatamente igual.

**Se perguntarem:** se vier "como vocês têm certeza de que não tem um terceiro lugar?", a resposta é que a varredura final do plano é um `grep -rn '"message"' plugins/engineering/`, e voltou zero hit em contexto de verdict. As fixtures de teste (`verdict-revise-with-issues.json`, `verdict-block.json`, `verdict-issue-bad-severity.json`), o `VERDICT-FORMAT.md` shared e os outros judges já apontavam pra `"problem"` ou pro shared format, então o universo de divergência era mesmo só esses dois arquivos.

### Por que não adicionar um smoke test que pegue regressão?

A gente cogitou criar uma fixture imitando o synthetic verdict e amarrar num teste shell rodando `validate-verdict.sh`. Não fomos por dois motivos: as fixtures existentes em `plugins/engineering/scripts/tests/fixtures/` já cobrem shape válido e inválido contra o mesmo validador, e o synthetic-REVISE gate em runtime já falha ruidosamente (exit 14) se alguém regredir o shape. Pra um rename de duas linhas em docs, o custo de manter mais um teste superava o benefício marginal.

**Se perguntarem:** se vier "mas e se alguém mudar a spec do judge e ninguém rodar o gate em produção por meses?", a resposta honesta é que o `validate-verdict.sh` é canônico e qualquer consumidor real bate nele — o primeiro feasibility verdict escrito após uma regressão quebra na hora, não silenciosamente. O risco residual é só pra docs que ninguém exercita, e aí teste não ajudaria mesmo.

### `plan-builder.md` ficou de fora — e se ele tiver alguma coisa errada?

A intent suspeitou dele, o grill foi checar e ele tá limpo no que toca a esse bug. A referência ao verdict lá é só ao mecanismo do gate, não ao corpo do JSON. Não fizemos edição cosmética nem "preventiva" — se não tá errado, não tocamos.

**Se perguntarem:** se vier "vocês olharam mesmo ou só assumiram?", a varredura final cobriu todo `plugins/engineering/` (inclusive `plan-builder.md`), e o resultado é zero ocorrência de `"message"` em contexto de verdict. Está auditável via grep.

## O agente decidiu sozinho

- **Commit vazio na sweep final como pegada de auditoria.** A varredura T-03 era, no caminho feliz, uma checagem que não modifica arquivo nenhum. O agente optou por registrar um commit vazio em vez de pular o commit, pra manter continuidade do trail `[hspec/<slug>]` no `git log`. O racional inferível é não deixar buraco no histórico da task — quem for revisitar o trail no futuro encontra a sweep registrada explicitamente, não tem que inferir que ela aconteceu pelo silêncio.
