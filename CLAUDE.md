# CLAUDE.md

## Projeto

Dock personalizado para macOS, de uso pessoal, para complementar ou substituir o Dock do sistema. A visão completa, as decisões técnicas, as limitações e as fases estão em [`docs/visao.md`](docs/visao.md). Leia esse arquivo antes de propor qualquer coisa.

## Situação atual

Fase de especificação. Ainda não há código. O próximo passo é responder às questões da seção "Em aberto" do `docs/visao.md` e registrar as respostas em `docs/especificacao.md`. A implementação começa só depois disso.

## Stack

- Swift, com SwiftUI para as telas e AppKit para janelas e painéis.
- App sem sandbox (necessário para as APIs de Acessibilidade).
- `LSUIElement = true`: o app não aparece no Dock nem no Cmd+Tab.
- Build e testes pelo terminal sempre que possível (`xcodebuild` ou Swift Package Manager).

## Como trabalhar neste projeto

- Respostas simples, objetivas e em português.
- Antes de gerar uma entrega longa (especificação inteira, módulo completo), pergunte todas as dúvidas que faltam. Só escreva quando não houver mais lacunas.
- Evite animações na interface, a não ser que eu peça.
- Não use APIs privadas da Apple sem antes avisar o risco e pedir confirmação.
- Mudanças de comportamento ou decisões novas devem ser registradas em `docs/`.

## Git

- Commits pequenos, separados por contexto, no padrão Conventional Commits.
