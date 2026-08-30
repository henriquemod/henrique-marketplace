---
name: flaky-test-analysis
description: Audita testes do px-torre-core em busca de flakes latentes num escopo — branch (padrão), repo, ou um caminho. Só por invocação explícita do usuário.
argument-hint: [repo | branch | <caminho de pasta ou arquivo>]
disable-model-invocation: true
allowed-tools: Read, Grep, Glob, Bash(git:*), Bash(rg:*), Bash(vendor/bin/sail:*), Bash(php:*)
---

Auditar os testes do px-torre-core em busca de flakes latentes — mecanismos que ainda não quebraram, mas vão. Carregar a skill `flaky-test` e usar `references/taxonomy.md` como catálogo de sensores: cada classe traz a assinatura no código, e é ela que a auditoria procura.

Isto é auditoria, não diagnóstico de uma falha específica. Nenhum log de erro é o ponto de partida — o ponto de partida é um escopo de arquivos.

## Escopo — argumento único: `$ARGUMENTS`

Um só parâmetro — o texto que segue o nome do comando na mensagem do usuário (se o placeholder acima chegar literal, é dali que ele vem) — interpretado nesta ordem:

- **vazio** → tratar como `branch` (padrão).
- **`branch`** → o que esta branch introduziu. Resolver com `git diff --name-only $(git merge-base HEAD origin/main)...HEAD`. Auditar (a) todo arquivo de teste alterado ou criado, e (b) os testes que cobrem o código de produção alterado — localizar por nome de classe/model tocado (`rg -l "<NomeDaClasse>" tests/`).
- **`repo`** → todo o `tests/`. Varredura estática apenas, sem execução (ver abaixo).
- **caminho de pasta** (existe e é diretório) → todo arquivo `*Test.php` sob ela, recursivo.
- **caminho de arquivo** (existe e é arquivo) → só esse arquivo, e a fundo.

Argumento que não casa com nada: dizer o que foi recebido, listar as quatro formas válidas, e parar.

Abrir a auditoria declarando o escopo resolvido e quantos arquivos de teste ele contém.

## Nunca rodar a suíte inteira

A suíte completa leva 30+ minutos e destrói o valor da auditoria. Regras:

- Jamais invocar `artisan test` sem filtro nem caminho.
- Escopo `repo`: **estático apenas**. Ao final, propor os arquivos que valeria rodar e esperar a decisão do usuário.
- Demais escopos: rodar apenas os arquivos apontados como ofensores, no máximo os **10 primeiros do ranking**, um por vez com caminho explícito — `vendor/bin/sail artisan test --compact tests/Feature/Foo/BarTest.php`.
- Repro determinístico (simular o instante ruim, `setval` da sequência, `travelTo` num dia 31) vale mais que rerodar N vezes: um run que prova o mecanismo bate dez que não provam nada. Técnicas em `references/reproduction.md` da skill.
- Repro caro é pulado e declarado como pulado; a auditoria não trava por isso.

## Fluxo

1. **Resolver o escopo** e listar os arquivos.
2. **Varrer com os sensores** — para cada classe da taxonomia, rodar o padrão de grep da coluna "no código" restrito ao escopo. Rodar os greps em paralelo; são baratos.
3. **Confirmar cada hit lendo o trecho.** Grep é suspeita, não achado. Descartar o que o contexto inocenta (relógio já congelado na classe, query já com desempate, coluna já fixada) e dizer quantos hits foram descartados.
4. **Rankear os ofensores** por probabilidade de disparar × custo quando disparar: classe conhecida com mecanismo nomeado no topo; suspeita sem mecanismo claro embaixo. Considerar que CI roda em paralelo com 4 processos e banco novo — o que só quebra lá sobe no ranking.
5. **Cruzar com o histórico** dos arquivos no topo: `git log --oneline -i --grep="flak" -- <arquivo>`. Reincidente sobe — correção anterior provavelmente tratou sintoma.
6. **Rodar/reproduzir** o topo do ranking, dentro dos limites acima.
7. **Reportar.** Não corrigir nada sem ser pedido: a auditoria termina no relatório e na oferta de corrigir os N primeiros.

## Relatório

```
## Auditoria de flakiness — escopo: <repo | branch | caminho>

<N> arquivos de teste varridos · <H> hits brutos · <C> confirmados · <D> descartados na leitura

### Ofensores (ordenados por risco)

| # | Arquivo:linha | Classe | Mecanismo | Correção canônica |
|---|---------------|--------|-----------|-------------------|

### Verificado em execução
<o que rodou, com que filtro, e o resultado — ou por que nada rodou>

### Suspeitas sem mecanismo nomeado
<hits que não fecham com nenhuma classe; o que faltaria para decidir>

### Padrão novo   ← só se algo não couber na taxonomia
<entrada proposta para references/taxonomy.md: assinatura no log, no código, correção>
```

Terminar oferecendo corrigir os ofensores confirmados, do topo para baixo, aplicando a correção canônica de cada classe e respeitando as regras de autoria do repo. Um ofensor por commit.
