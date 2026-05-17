# Auditoria de context engineering do hspec

A gente tava num ponto confortável com o comportamento externo do hspec, mas com cheiro de que a estrutura interna das skills já tinha começado a inchar — instrução repetida, SKILL.md crescendo sem disciplina de progressive disclosure, vocabulário se descolando entre skills vizinhas. Em vez de sair refatorando no escuro, esta PR entrega um diagnóstico: um `AUDIT-REPORT.md` único, com 56 findings rankeados por quick-win nos cinco eixos que a gente fechou no grill (duplicação, progressive disclosure, dead-weight, inconsistência cross-skill e referência externa comparando com GSD + web research).

O deliverable vive em dois lugares: a fonte de verdade dentro da pasta da task (`.hspec/tasks/.../AUDIT-REPORT.md`) e um mirror byte-idêntico em `docs/hspec/audits/2026-05-17-context-engineering.md` pra sobreviver ao archive. Cada finding carrega severidade, esforço (S/M/L), referência `arquivo:linha` e recomendação acionável — o suficiente pra alimentar refactor downstream sem ter que reler o código do zero. No fim do relatório tem um backlog de cinco TASKs sugeridas, escritas como raw intent pronto pra colar no `hspec-new-task`.

Importante o que esta PR **não** é: nenhuma skill foi tocada, nenhum script foi reescrito, nenhuma ferramenta nova foi entregue. O diff é puro markdown — relatório, mirror, notas de coverage e os fragmentos por eixo. Refactor é problema das próximas TASKs.

## O que pode pegar

### Audit-only no mesmo ciclo, sem quick-wins inline

A gente cogitou abrir espaço pra "audit + quick-wins" no mesmo PR — pegar as duplicações triviais e já matar inline enquanto o relatório estava fresco. Foi com audit-only puro porque misturar diagnóstico e execução polui o histórico ("o que a gente descobriu" vs "o que a gente mudou" vira a mesma coisa) e tira autoridade do relatório como artefato de referência. Refactor, mesmo o óbvio, vira TASK separada vinda do backlog.

**Se perguntarem:** se vier "mas você tinha o contexto todo carregado, por que não aproveitou?", a resposta é que o ganho de eficiência local não compensa perder a separação entre o doc que diagnostica e o commit que muda. O backlog no fim do relatório já está priorizado por quick-win score — quem pegar o primeiro item vai ter o contexto necessário, e mais: vai ter um PR cirúrgico em vez de um Frankenstein.

### Relatório único em vez de RESEARCH.md separado ou multi-doc por eixo

Tinha duas alternativas no grill: (a) splitar em `AUDIT-REPORT.md` + `RESEARCH.md` separado pra parte externa, ou (b) um arquivo por eixo. A gente foi com single-doc porque pulveriza menos sinal, prioriza cross-eixo na boa, e o research externo coube como seção própria dentro do mesmo doc sem precisar virar artefato durável. Se a parte de research crescer numa próxima rodada, aí promove pra RESEARCH.md — não antes.

**Se perguntarem:** se vier "mas e quando o relatório ficar denso demais?", o relatório já tem 56 findings com IDs determinísticos (`F-DUP-NN`, `F-PD-NN`, etc.) — quem consome lê por ID ou por seção do eixo. Single-doc não significa monolito de leitura linear, significa single source of truth referenciável.

### Inspeção qualitativa, zero tooling durável

A gente discutiu se valia construir um analyzer leve — algo tipo um dedup-finder ou um disclosure-analyzer — pra rodar agora e nas próximas auditorias. Foi com inspeção qualitativa pura, com grep/wc/diff só como evidência inline. Construir tooling no meio de uma auditoria audit-only mistura escopos e dobra o ciclo. Se o relatório concluir que análise recorrente vale o investimento, isso vira TASK própria.

**Se perguntarem:** se vier "então a próxima auditoria vai ser manual de novo?", provavelmente sim — a menos que um dos backlog items seja justamente "construir analyzer reusável". Cada auditoria decide se o ROI de tooling chegou.

### Mirror duplicado em `docs/hspec/audits/`

O relatório vive em dois lugares: dentro da pasta da task (convenção hspec) e um mirror byte-idêntico em `docs/hspec/audits/2026-05-17-context-engineering.md`. A duplicação incomoda à primeira vista — é o mesmo conteúdo em dois caminhos. A justificativa é sobrevivência: quando esta task for archived, o caminho `.hspec/tasks/.../` vai pra debaixo de `archived/` e TASKs futuras do backlog precisam citar o relatório por um path estável. Sem mirror, ou todo mundo cita `archived/...` (frágil) ou o relatório evapora.

**Se perguntarem:** se vier "drift entre as duas cópias é risco?", a verificação está no T-15 (gate de done criterion) e o mirror foi marcado como byte-idêntico. Pra próximas auditorias, vale considerar se o mirror passa a ser canônico e a cópia interna some — mas isso já é decisão da próxima rodada, não desta.

### Three-prong done criterion sem quota mínima por eixo

Como saber que a auditoria terminou? A gente fechou três condições simultâneas: coverage checklist com todas as 14 skills + 8 scripts marcadas, cada eixo com >=1 finding **ou** justificativa explícita "no findings: \<razão\>", e backlog com >=1 TASK sugerida. A gente recusou quota fixa (tipo ">=3 findings por eixo") porque induz finding artificial pra bater meta. A justificativa-quando-vazio obriga reflexão sobre cada eixo sem forçar achado inventado.

**Se perguntarem:** se vier "mas todos os eixos vieram com findings, isso ativou o caminho de justificativa?", não — todos os cinco eixos produziram findings reais (10/12/18/8/8). A cláusula de justificativa é guardrail pra próximas auditorias que talvez encontrem um eixo legitimamente limpo. Se vier "8 findings em cross-skill inconsistency é pouco?", a inconsistência cross-skill é justamente o eixo onde o hspec já está mais maduro — a baixa contagem é sinal, não preguiça.

## Ficou em aberto

O backlog de cinco TASKs no fim do relatório é deferred work natural — cada item é raw intent pronto pra `hspec-new-task`, priorizado por quick-win. Nada ali está bloqueando esta PR; é o roadmap pós-auditoria. A decisão de quais entrar no próximo ciclo e em que ordem fica com quem for puxar.

Outra coisa que ficou em aberto de propósito: o mirror em `docs/hspec/audits/` virar (ou não) o caminho canônico no futuro, com a cópia interna sumindo após archive. Faz sentido revisitar quando rodar a segunda auditoria — aí a convenção de naming e diretório precisa estar firme.
