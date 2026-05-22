"""Registro fixo (hardcoded) de providers do llm_harness.

Conforme decisões #1, #2, #6 e #12: o registro é estático no código.
Apenas a entrada ``deepseek`` é cadastrada nesta task. Chaves de API
são lidas exclusivamente de variáveis de ambiente e nunca logadas.
"""

from __future__ import annotations

import os
from dataclasses import dataclass, field
from typing import Any, Dict


class ProviderError(Exception):
    """Erro relacionado a configuração ou acesso de provider."""


@dataclass(frozen=True)
class Provider:
    name: str
    base_url: str
    api_key_env: str
    default_model: str
    capabilities: Dict[str, bool] = field(default_factory=dict)


REGISTRY: Dict[str, Provider] = {
    "deepseek": Provider(
        name="deepseek",
        base_url="https://api.deepseek.com",
        api_key_env="DEEPSEEK_API_KEY",
        default_model="deepseek-v4-pro",
        capabilities={
            "reasoning": True,
            "streaming": True,
            "tools": True,
            # DeepSeek exige reenvio do bloco de reasoning em loops
            # multi-turno com tools (registro de pesquisa do codex).
            "reasoning_resend_in_tool_loop": True,
        },
    ),
}


def get_provider(name: str) -> Provider:
    """Retorna o ``Provider`` cadastrado pelo nome.

    Levanta ``ProviderError`` (mensagem em pt-BR) caso o nome não esteja
    registrado.
    """
    try:
        return REGISTRY[name]
    except KeyError as exc:
        raise ProviderError(
            f"Provider '{name}' não está registrado no llm_harness."
        ) from exc


def get_api_key(provider: Provider) -> str:
    """Lê a chave de API do provider a partir do ambiente.

    A chave nunca é logada. Levanta ``ProviderError`` em pt-BR caso a
    variável de ambiente correspondente não esteja definida.
    """
    try:
        return os.environ[provider.api_key_env]
    except KeyError as exc:
        raise ProviderError(
            f"Variável de ambiente '{provider.api_key_env}' não definida "
            f"para o provider '{provider.name}'. Configure-a antes de "
            f"executar o harness."
        ) from exc


def build_client(provider: Provider) -> Any:
    """Constrói um cliente ``openai.OpenAI`` apontando para o provider.

    O import do SDK ``openai`` é feito de forma preguiçosa para permitir
    importar este módulo em testes unitários sem a dependência instalada.
    """
    try:
        import openai  # type: ignore[import-not-found]
    except ImportError as exc:  # pragma: no cover - depende do ambiente
        raise ProviderError(
            "Dependência 'openai' não instalada. Instale o SDK para "
            "construir clientes do llm_harness."
        ) from exc

    api_key = get_api_key(provider)
    return openai.OpenAI(base_url=provider.base_url, api_key=api_key)
