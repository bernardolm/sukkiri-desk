# ADR-0009: Especificação antes de qualquer código

- Status: Aceita
- Data: 2026-10-09

## Contexto

É preciso ter clareza de produto antes de investir em código, principalmente em APIs de sistema do macOS, que trazem restrições (permissões, assinatura, Spaces).

## Decisão

Nenhum código do app é escrito antes de existir uma especificação (`docs/especificacao.md`) suficiente para gerar uma versão compilada, instalável, utilizável e testável.

## Consequências

- O `plans/PLAN-001.md` depende da especificação.
