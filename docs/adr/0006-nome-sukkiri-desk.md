# ADR-0006: O nome do app é Sukkiri Desk

- Status: Aceita. O bundle identifier foi substituído pelo [ADR-0012](0012-bundle-identifier-loureiro-pro.md)
- Data: 2026-10-09

## Contexto

O projeto começou sem nome, na pasta `macos-pragmatic-dock`. O caminho completo da escolha está em `docs/contexto.md`, na seção "Histórico do nome".

## Decisão

- Nome do app: **Sukkiri Desk**. *Sukkiri* (すっきり) é a sensação depois de arrumar: limpo, leve, desobstruído, claro, também para a cabeça. *Desk* vem da "metáfora do desktop" e cobre a área de trabalho inteira.
- Nome do repositório: `sukkiri-desk`.
- Bundle identifier previsto: `dev.bernardolm.sukkiri-desk`.

## Consequências

- O bundle identifier não deve mudar depois que existir uma versão instalada, porque as permissões do macOS ficam associadas a ele e à assinatura.
- A pasta e o repositório serão renomeados pelo Bernardo.
