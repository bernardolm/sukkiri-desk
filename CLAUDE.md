# CLAUDE.md

## Projeto

**Sukkiri Desk**: app de uso pessoal para macOS que deixa a área de trabalho arrumada e funcional. Começa por um dock que complementa ou substitui o Dock do sistema. A visão completa, as decisões técnicas, as limitações e as fases estão em [`docs/visao.md`](docs/visao.md). O propósito, as referências e a origem do nome estão em [`docs/inspiracao.md`](docs/inspiracao.md). Leia esses arquivos antes de propor qualquer coisa.

- Nome do app: Sukkiri Desk.
- Nome do repositório: `sukkiri-desk`.
- Bundle identifier previsto: `dev.bernardolm.sukkiri-desk`.

## Situação atual

Fase de especificação. Ainda não há código. O próximo passo é responder às questões da seção "Em aberto" do `docs/visao.md` e registrar as respostas em `docs/especificacao.md`. A implementação começa só depois disso, seguindo o [`plans/PLAN-v0.md`](plans/PLAN-v0.md).

## Documentação e planos

- `docs/`: visão, propósito, inspiração, nome, decisões e especificação. Todo contexto, histórico e definição do produto fica aqui.
- `docs/decisoes.md`: registro cronológico das decisões.
- `plans/PLAN-vNNN.md` (N = versão do app): plano de execução daquela versão, só com engenharia e arquitetura do app em Swift. Mantido sempre atualizado. Escrever ou atualizar um plano não é executá-lo; a execução só começa quando o Bernardo pedir.

## Stack

- Swift, com SwiftUI para as telas e AppKit para janelas e painéis.
- App sem sandbox (necessário para as APIs de Acessibilidade).
- `LSUIElement = true`: o app não aparece no Dock nem no Cmd+Tab.
- Build e testes pelo terminal sempre que possível (`xcodebuild` ou Swift Package Manager).

## Como trabalhar neste projeto

- Respostas simples, objetivas e em português.
- Antes de gerar uma entrega longa (especificação inteira, módulo completo), pergunte todas as dúvidas que faltam. Só escreva quando não houver mais lacunas.
- Animações devem ser rápidas e com propósito; evite movimentos lentos ou só decorativos.
- Não use APIs privadas da Apple sem antes avisar o risco e pedir confirmação.
- Mudanças de comportamento ou decisões novas devem ser registradas em `docs/`.

## Git

- Commits pequenos, separados por contexto, no padrão Conventional Commits.
