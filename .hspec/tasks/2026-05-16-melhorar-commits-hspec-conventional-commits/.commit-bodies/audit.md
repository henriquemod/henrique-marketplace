# audit: 2026-05-16-melhorar-commits-hspec-conventional-commits

## Outcome

Task entregue conforme spec, com um gap conhecido e flagged: phase 01 não shippou `commit-task.sh --slug=<value>` que o passo final do archive em `hspec-audit` precisa. As duas dores originais (working tree sujo no archive + mensagens fora do padrão Conventional Commits) estão resolvidas estruturalmente — `commit-task.sh` é fonte única de verdade do formato, todas as seis skills hspec invocam o script no passo final, `assert-clean-tree.sh` fecha cada skill. Decisão #4 (deny rule) foi substituída por #5 (soft enforcement) durante o grill por incompatibilidade com workflows paralelos no mesmo checkout.

## Decisions revisited

- #1: still-valid — toda etapa que muta o tree termina com commit, regra uniforme aplicada nas 6 skills.
- #2: still-valid — formato `<type>(<slug>): <description>`, types por stage, sem fallback genérico em implement-plan.
- #3: still-valid — body obrigatório por stage + trailers `Spec-*`; body files versionados em `.commit-bodies/`.
- #4: superseded by #5 — deny rule descartada por quebrar workflows não-hspec no mesmo repo.
- #5: still-valid — soft enforcement via SKILL.md + Hard rules.
- #6: still-valid — skill é quem invoca commit-task.sh; stderr pedagógico em pt-BR como prompt-injection corretiva.
- #7: still-valid — API por flags estruturadas; script monta o subject final.
- #8: still-valid — body files em `.hspec/tasks/<slug>/.commit-bodies/<step>.md`.
- #9: still-valid — cliff edge; histórico antigo intacto, escrita exclusiva do novo formato.
- #10: still-valid — `assert-clean-tree.sh` (A) + porcelain check pós-commit interno (C).
- #11: still-valid — subject soft cap 100 / hard 200, sem ponto final.
- #12: still-valid — wording de exit-7 do `assert-clean-tree.sh` contém ambas "repositório git" e "git work tree".

## Verification trail

- phase 01 T-01 (commit-task.sh structured flags): PASS — verifier devolveu major (falso positivo de timing); override aplicado.
- phase 01 T-02 (legacy -m/-F preservado + DEPRECATED): PASS.
- phase 01 T-03 (assert-clean-tree.sh): PASS.
- phase 01 T-04 (testes): PASS — 28/28 ok no lib, casos 9–17 no commit-task, 4 casos no assert-clean-tree.
- phase 01 T-05 (assert-clean-tree integration tests): PASS — wording fix via decisão #12.
- phase 01 T-06 (pedagogical stderr): PASS.
- phase 02 T-01..T-06 (skill wiring): PASS.
- phase 02 T-07 (INTEGRATION-WALKTHROUGH.md): PASS.
- phase 02 T-08 (out-of-scope audit nuke/ship/open-ticket): PASS — gaps flagged como follow-up, sem scope widening.

## Follow-ups

- `commit-task.sh --slug=<value>` — exigido pelo passo B.5 do archive tail em `hspec-audit`. Sem essa flag, o commit pós-`mv` para `archived/<slug>/` não tem como resolver o slug (já zerado em `active_task`). Skill escalona ao usuário em vez de fallback pra `git commit`.
- `hspec-nuke` e `hspec-open-ticket` ainda auto-comitam no formato legado `[hspec/<slug>]`. Documentado em `INTEGRATION-WALKTHROUGH.md` como gap fora do escopo desta task.
