# Agent prompt skeletons

### Agent A — Analisador de código (papel equivalente ao `codebase-analyzer` original)

```
Analise a implementação no local abaixo em detalhe.

## Alvo
- Arquivo: <thread.path>
- Linhas: <thread.startLine ou thread.line> até <thread.line>
- Linhas originais (no review): <thread.originalStartLine> até <thread.originalLine>

## O que analisar
1. Ler o arquivo e entender o código nas linhas referenciadas.
2. Traçar fluxo de dados entrando e saindo dessa seção.
3. Identificar callers, dependências, side effects.
4. Ler arquivos relacionados (imports, tipos, testes) para o contexto amplo.
5. Anotar padrões/convenções que o código segue.

## Diff
```
<thread.diff_patch>
```

Devolva análise com referências exatas arquivo:linha.
```

### Agent B — Pesquisador de contexto (papel equivalente ao `thoughts-locator`)

```
Procure documentos de design, tickets, notas de pesquisa ou planos relacionados a:

- Título do PR: <pr.title>
- Arquivo em discussão: <thread.path>
- Palavras-chave da feature: <2-3 do título do PR e do corpo do comentário>

Liste documentos relevantes com path e resumo de uma linha.
```

**Fallback:** se o Agent retornar vazio ou falhar, o LLM principal lê diretamente o arquivo e o diff via Read/Bash. Documentado aqui como fallback aceitável — não é o caminho preferido.

### Web research opcional

Se o comentário cita docs externas, APIs de bibliotecas, best practices ou specs, spawnar um Agent adicional com instrução de web-search:

```
Verifique a alegação técnica feita no review:
- Alegação: "<trecho do comentário>"
- Contexto: <arquivo e função do código>

Encontre fontes autoritativas (docs oficiais, specs, referências reputadas) e reporte.
```
