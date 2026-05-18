# TASK: 2026-05-18-deepseek-sdk-harness-with-planning-usecase

**Created:** 2026-05-18

## Raw Intent

Quero começar a emprorar o uso de sdks como o da OpenAI em combinação com a API do deepseek para tirar proveito do modelos deepseek-v4-flash e deepseek-v4-pro (ambos com suporte a reasoning). Hoje ja temos scripts py entao acho que podemos usar python para criar o SDK + API DeepSeek + Harness proprio focado no objetivo desse framework, a ideia serai ter a funcação dessa estrutura e ja ter o primeiro usacase que seria na etapa de planejamento, podemos usar o deepseek-v4-pro com reasoning para criar um plano e depois para validar esse plano dai usamos o codex com o gpt.5-5 para revisar ele

## Goal (agent interpretation)

Construir, em Python, um harness próprio que combine o SDK OpenAI-compatível com a API DeepSeek (modelos `deepseek-v4-flash` e `deepseek-v4-pro`, ambos com reasoning) como espinha dorsal para orquestrar agentes do framework hspec. Como primeiro use-case dessa estrutura, plugar o harness na etapa de planejamento: usar `deepseek-v4-pro` (reasoning) para gerar o plano e depois invocar o Codex (gpt-5.5) para revisar/validar esse plano.

## Scope

**In:**
- _Resolved in FINDINGS.md §Scope._

**Out:**
- _Resolved in FINDINGS.md §Scope._

## Open Questions (for grill)

- Qual o shape mínimo do harness (módulo Python? CLI? subagent dispatcher?) e como ele se integra aos scripts py existentes em `plugins/engineering/scripts/`?
- Como o harness é configurado (env vars, .env, `.hspec/config.json`) e como chaves DeepSeek são gerenciadas?
- O harness substitui ou coexiste com os backends atuais de `engineering:web-research` (Gemini/Codex/Claude fallback)?
- No use-case de planejamento: o harness chama DeepSeek-pro direto ou via um plan-builder agent? E o Codex review é síncrono no mesmo run ou um judge separado?
- Como reasoning traces de DeepSeek são capturadas, persistidas e auditadas (vai pro PLAN.md? logs? artifacts laterais)?
