# Verdict tiers

| Tier | Significado | Ação |
|---|---|---|
| **VÁLIDO — ALTA CONFIANÇA** | Bug claro, lógica faltando ou melhoria válida, confirmado por análise de código | Aplicar fix após aprovação |
| **VÁLIDO — BAIXA CONFIANÇA** | Provavelmente válido, mas investigação inconclusiva ou contexto ambíguo | Apresentar ao usuário, recomendar revisão manual |
| **INVÁLIDO — ALTA CONFIANÇA** | Revisor entendeu errado; análise prova que implementação atual está correta | Postar rebuttal após aprovação |
| **INVÁLIDO — BAIXA CONFIANÇA** | Provavelmente OK, mas não dá pra confirmar 100% | Apresentar ao usuário, recomendar revisão manual |
| **NEEDS-CONTEXT** | Não é possível determinar — exige conhecimento de domínio, regra de negócio ou info fora do código/docs | Sinalizar ao usuário com explicação do que falta |

**Regras de confiança:** ALTA exige evidência corroborante do Agent A (fluxo de dados traçado, teste cobrindo o cenário, etc.). BAIXA quando análise é ambígua ou toca regra de negócio. NEEDS-CONTEXT quando depende de info não documentada no repo. Não inflar confiança para evitar perguntar ao usuário.
