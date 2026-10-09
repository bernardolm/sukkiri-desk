# ADR-0010: Stack: Swift, SwiftUI e AppKit, sem sandbox

- Status: Aceita
- Data: 2026-10-09

## Contexto

O app precisa listar e focar janelas de outros apps, mostrar uma barra sempre visível que não rouba o foco, e ficar fora do Dock e do Cmd+Tab. Isso exige APIs nativas do macOS.

## Decisão

- Linguagem: Swift.
- Interface: SwiftUI para as telas e AppKit para o controle de janelas e painéis (`NSPanel`).
- `LSUIElement = true`: o app não aparece no Dock nem no Cmd+Tab.
- Sandbox desligado, porque as APIs de Acessibilidade não funcionam com o sandbox ativo.
- Distribuição só local, com assinatura de desenvolvimento gratuita (sem conta paga da Apple), sempre com a mesma identidade de assinatura.

## Consequências

- O app não pode ir para a App Store (que exige sandbox). Isso é aceitável para um app pessoal.
- O usuário precisa conceder a permissão de Acessibilidade (e a de Gravação de Tela, se houver miniaturas).
- Detalhes das APIs em `docs/visao.md`.
