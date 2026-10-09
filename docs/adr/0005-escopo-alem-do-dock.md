# ADR-0005: O escopo vai além de um dock

- Status: Aceita
- Data: 2026-10-09

## Contexto

A ideia nasceu como "um dock pragmático para macOS". Durante a escolha do nome, ficou claro que o objetivo real é estender e personalizar toda a experiência de uso do macOS: dock, menus, barras, janelas e widgets.

## Decisão

O Sukkiri Desk começa por um dock, mas o escopo do projeto é a área de trabalho inteira do macOS. O nome e a arquitetura não devem ficar presos a "dock". O subtítulo provisório "um dock pragmático para macOS" continua valendo por enquanto.

## Consequências

- A arquitetura deve permitir componentes além da barra (ver `plans/`).
- O nome escolhido reflete esse escopo (ADR-0006).
