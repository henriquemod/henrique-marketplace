# TASK: 2026-05-18-move-obsidian-archive-to-sdk

**Created:** 2026-05-18

## Raw Intent

O sistema que deveria operar para mover o par archive do obisian vault não esta funcionando, a abordagem atual com hooks é muito falha, vamos mover isso para o nosso sdk, entao quando o usuario rodar o comando de archive como roda hoje, vamos rodar o nosso sdk e ele vai fazer todas a magica de jogar para o vault, vamos ser mais explicitos também, por padrao VAMOS salvar no vault, se a env não for identificada soltamos um erro, o archive no projeto ja deve caontecer se o usuario chamar o comando de archive com a flag --local

## Goal (agent interpretation)

Substituir a abordagem atual baseada em hooks (que falha) por uma implementação no nosso SDK: o comando `archive` existente passa a delegar para o SDK, que move o par para o Obsidian vault por padrão. Se a env do vault não estiver configurada, o comando falha explicitamente com erro. O archive local-no-projeto deixa de ser o default e passa a ser opt-in via flag `--local`.

## Scope

**In:**
- _Resolved in FINDINGS.md §Scope._

**Out:**
- _Resolved in FINDINGS.md §Scope._

## Open Questions (for grill)

- *Nenhuma identificada de cara — o grill vai descobrir.*
