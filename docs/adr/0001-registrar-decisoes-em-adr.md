# ADR-0001: Registrar decisões em ADRs

- Status: Aceita
- Data: 2026-10-09

## Contexto

As decisões do projeto estavam numa lista cronológica em `docs/decisoes.md`. Uma lista solta não mostra bem o contexto de cada decisão, suas consequências nem quais decisões substituíram outras.

## Decisão

Registrar cada decisão como um ADR (*Architecture Decision Record*) em `docs/adr/NNNN-titulo.md`, numerado em sequência.

Cada ADR tem: título, status, data, contexto, decisão e consequências. Os status possíveis são **Proposta**, **Aceita** e **Substituída por ADR-NNNN**. Um ADR aceito não é reescrito: se a decisão mudar, cria-se um novo ADR, e o antigo é marcado como substituído.

## Consequências

- O `docs/decisoes.md` foi convertido nos ADRs 0002 a 0011 e removido.
- Decisões intermediárias sobre o nome (direções que depois mudaram) não viraram ADRs. Elas ficam como histórico em `docs/contexto.md`.
