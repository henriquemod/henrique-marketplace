# Correção dos defeitos da skill `inertia-parity-fix` Validation

**Date**: 2026-08-10
**Spec**: `.specs/features/inertia-parity-fix-defects/spec.md`
**Diff range**: `b78d169..18ef274` (branch `fix/inertia-parity-fix-defects`)
**Verifier**: ⚠️ **não** foi subagente independente — esta sessão proíbe spawnar agente sem pedido do usuário, então rodou o fallback standalone previsto na skill (`validate.md` como passo de fresh-eyes). A separação autor ≠ verificador **não** foi obtida; o sensor de discriminação (que é empírico e não depende de quem o roda) compensa parcialmente.

---

## Task Completion

| Task | Status | Notes |
| --- | --- | --- |
| T1 | ✅ Done | `9d11711` |
| T2 | ✅ Done | `e480b30` |
| T3 | ✅ Done | `37c92ab` |
| T4 | ✅ Done | `7de0c8e` |
| T5 | ✅ Done | `68645f1` |
| T6 (fix task do sensor) | ✅ Done | `18ef274` |

---

## Spec-Anchored Acceptance Criteria

Camada de script — assertions reais:

| Criterion | Spec-defined outcome | `file:line` + assertion | Result |
| --- | --- | --- | --- |
| IPFIX-02: `JIRA_URL`+`JIRA_USERNAME` completam a postagem | host sem esquema nem barra; e-mail vindo de `JIRA_USERNAME` | `scripts/jira_evidence_comment.py:249` — `assert host == "motoristapx.atlassian.net"`; `:250` — `assert base64.b64decode(auth.split()[1]).decode() == "a@b.c:t"` | ✅ PASS |
| Edge: `JIRA_URL` com esquema e barra final | `motoristapx.atlassian.net` | `:246-249` (entrada `https://motoristapx.atlassian.net/`) | ✅ PASS |
| Edge: `JIRA_HOST` e `JIRA_URL` juntos → vence `JIRA_HOST` | precedência do nome original | `:253` — `assert _creds()[0] == "outro.atlassian.net"` | ✅ PASS |
| IPFIX-03: mensagem única listando os nomes aceitos | os 3 pares de nomes citados | `:234` — `assert accepted in str(e)` para `JIRA_HOST ou JIRA_URL`, `JIRA_EMAIL ou JIRA_USERNAME`, `JIRA_API_TOKEN` | ✅ PASS |
| IPFIX-03: só a credencial faltante é citada | mensagem não cita credencial presente | `:259` — `assert "JIRA_API_TOKEN" in str(e) and "JIRA_HOST" not in str(e)` | ✅ PASS |
| IPFIX-03: validação antes de abrir arquivo, sem traceback | erro de credencial, não `FileNotFoundError` | `:242` — `main(["prog", "DEVX-1", "/nao/existe/comentario.md"])` + `:244` — `assert "falta no ambiente" in str(e)` | ✅ PASS |
| IPFIX-04: `--dry-run` sem credencial | ADF impresso, exit 0 | run com env limpo → ADF completo, exit 0 (sem assertion automatizada) | ⚠️ Spec-precision gap — coberto por execução manual, não por teste |

Camada de documentação — sem teste por decisão da Test Coverage Matrix; a verificação é grep determinístico:

| Criterion | Spec-defined outcome | Evidência | Result |
| --- | --- | --- | --- |
| IPFIX-01: 4 pontos resolvidos pelo diretório da skill | nenhum caminho relativo ao repo | `! grep -rnE '(^\|[^>/])scripts/jira_evidence_comment\.py'` → vazio; 4 ocorrências, todas `<skill-dir>/scripts/…` (`SKILL.md:34`, `SKILL.md:204`, `evidence-collection.md:209-210`) | ✅ PASS |
| IPFIX-01 AC5: credenciais na tabela de Recursos fixos | os 3 nomes com alternativas | `SKILL.md:35` | ✅ PASS |
| IPFIX-05: instalar em vez de parar | `npm i -g @playwright/cli`; pergunta só se falhar | `SKILL.md:39`, `SKILL.md:176`, `SKILL.md:281`, `evidence-collection.md:42`; `! grep -rniE 'pare e pergunte.*playwright'` → vazio | ✅ PASS |
| IPFIX-06: `.env` ausente coberto antes do grep | `ls` precede a leitura; linha própria na tabela | `evidence-collection.md:31` (`ls <ROOT>/.env`) antes de `:32`; linhas `:43` e `:44` distintas | ✅ PASS |
| IPFIX-07: sem porta de banco, sem arquivo particular | nenhuma ocorrência | `! grep -rnE '51571\|54926\|henriquemod'` → vazio; `! grep -rniE 'local\.md'` no repo inteiro → vazio; regra de subagente preservada em `SKILL.md:43` e `evidence-collection.md:23` | ✅ PASS |
| IPFIX-08: sem estado de shell entre chamadas | nenhum `$ROOT`/`$BASE` fora do comando que define | `grep -rn '\$ROOT\|\$BASE\|\$COMMON'` → só a frase que ensina a **não** fazer (`evidence-collection.md:37`); 17 pontos migrados para `<ROOT>`/`<BASE>`; regra declarada em `SKILL.md:58` e `evidence-collection.md:37` | ✅ PASS |

**Status**: ✅ ACs cobertos, com 1 spec-precision gap registrado (IPFIX-04 provado por execução manual).

---

## Discrimination Sensor

Scratch: `git worktree add` num diretório temporário, mutações aplicadas só na cópia, worktree removida ao fim. `git stash` não foi usado.

| Mutation | File | Descrição | Killed? |
| --- | --- | --- | --- |
| M1 | `jira_evidence_comment.py:41` | Regex de normalização trocada por `r"^$"` (`JIRA_URL` volta cru, com esquema e barra) | ✅ Killed |
| M2 | `jira_evidence_comment.py:40-41` | Precedência invertida: `JIRA_URL` passa na frente de `JIRA_HOST` | ✅ Killed |
| M3 | `jira_evidence_comment.py:180` | `_creds()` movido para depois de abrir o `.md` | ❌ **Sobreviveu** → fix task T6 → re-run: ✅ Killed |
| M4 | `jira_evidence_comment.py:48` | Mensagem passa a listar só a primeira credencial faltante (`missing[:1]`) | ✅ Killed |

**Sensor depth**: lightweight (4 mutações; a lógica em jogo não é P0)
**Result**: 4/4 killed após o T6 — ✅ PASS
**Isolamento**: `git status --porcelain` pós-limpeza igual ao baseline (só a edição intencional do T6); `git worktree list` sem resíduo.

---

## Code Quality

| Principle | Status |
| --- | --- |
| Minimum code | ✅ `_creds()` substitui `_auth_header()` sem memoização nem flags novas |
| Surgical changes | ✅ 3 arquivos, os do escopo |
| No scope creep | ✅ um vazamento pego e revertido durante o T2 (a citação do arquivo particular voltou para o T5 deletar no commit dele) |
| Matches patterns | ✅ `<ROOT>`/`<BASE>` seguem a notação `<TICKET>`/`<slug>` que os arquivos já usavam; o check continua no `--selfcheck` existente, sem framework |
| Spec-anchored outcome check | ✅ cada assertion mira o valor definido no spec |
| Coverage Expectation da camada | ✅ script: 1:1 com os ACs + edge cases; docs: grep determinístico conforme a matriz |
| Todo teste mapeia a um requisito | ✅ nenhuma assertion sem AC |
| Guidelines seguidas | ✅ `engineer:test-principles` (check que falha se a lógica quebrar, sem framework); `comment-guardrails` (comentários só de *porquê*) |

---

## Edge Cases

- [x] `JIRA_URL` com barra final → normalizado (`:246-249`)
- [x] `JIRA_HOST` + `JIRA_URL` juntos → `JIRA_HOST` vence (`:253`)
- [x] `.md` inexistente → erro de arquivo, não traceback de credencial (`:242-244` prova o inverso: credencial primeiro)

---

## Gate Check

- **Gate**: `python3 <skill-dir>/scripts/jira_evidence_comment.py --selfcheck`
- **Result**: passou, exit 0
- **Assertions antes**: 4 · **depois**: 12 · **Delta**: +8
- **Skipped**: nenhum
- Gates de documentação (grep): todos vazios/positivos conforme a tabela de ACs

---

## Requirement Traceability Update

| Requirement | Previous | New |
| --- | --- | --- |
| IPFIX-01 | Implementing | ✅ Verified |
| IPFIX-02 | Implementing | ✅ Verified |
| IPFIX-03 | Implementing | ✅ Verified |
| IPFIX-04 | Implementing | ✅ Verified (⚠️ prova manual) |
| IPFIX-05 | Implementing | ✅ Verified |
| IPFIX-06 | Implementing | ✅ Verified |
| IPFIX-07 | Implementing | ✅ Verified |
| IPFIX-08 | Implementing | ✅ Verified |

---

## Summary

**Overall**: ✅ Ready

**Spec-anchored check**: 15/15 critérios com evidência; 1 spec-precision gap (IPFIX-04, prova manual)
**Sensor**: 4/4 killed (1 sobrevivente corrigido no T6)
**Gate**: selfcheck exit 0, 12 assertions

**O que funciona**: o comando do Passo 6 roda numa chamada só, com as variáveis que a máquina realmente exporta; credencial faltando dá uma linha legível antes de tocar em arquivo; o preflight instala o `playwright-cli` em vez de interromper o usuário e cobre a worktree sem `.env`; nenhum snippet depende de estado de shell que não existe; nenhuma porta de banco nem arquivo particular do repo sobrou na skill.

**Ressalva**: o Verifier não foi um subagente independente (proibição da sessão). Autor e verificador são o mesmo — o sensor de discriminação é a parte empírica que não depende disso, mas a leitura de cobertura, sim.

**Next steps**: nenhum bloqueio. `git merge --ff-only fix/inertia-parity-fix-defects` na `main` quando quiser, e bump de versão do plugin se for publicar.
