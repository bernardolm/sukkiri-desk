# AGENTS.md

Instruções para qualquer pessoa, sessão, agente ou modelo que trabalhe neste repositório. Este arquivo é a fonte canônica; o `CLAUDE.md` só o importa.

## Projeto

**Sukkiri Desk**: app de uso pessoal para macOS que deixa a área de trabalho arrumada e funcional. Começa por um dock que complementa ou substitui o Dock do sistema.

- Nome do app: Sukkiri Desk.
- Nome do repositório: `sukkiri-desk`.
- Domínio usado nos identificadores: `loureiro.pro` (do Bernardo). Uma página do app pode vir a existir num subdomínio dele.
- Bundle identifier: `pro.loureiro.sukkiri-desk`.

Leia antes de propor qualquer coisa:

| Arquivo | Conteúdo |
|---|---|
| [`docs/visao.md`](docs/visao.md) | Visão do produto, decisões técnicas, limitações, fases e questões em aberto |
| [`docs/contexto.md`](docs/contexto.md) | Motivação, propósito, referências, o nome e o histórico de tudo isso |
| [`docs/adr/`](docs/adr/) | Decisões de arquitetura e de projeto (ADRs) |
| [`plans/`](plans/) | Planos de execução (`PLAN-NNN.md`) |

## Situação atual

Fase de especificação. Ainda não há código. O próximo passo é responder às questões da seção "Em aberto" do `docs/visao.md` e registrar as respostas em `docs/especificacao.md`. A implementação começa só depois disso, seguindo o [`plans/PLAN-001.md`](plans/PLAN-001.md).

## Documentação

- **Os arquivos do repositório são a única fonte canônica.** Conversas de chat são insumo (orientações, escolhas, contexto, referências, desejos). O que não for levado para um arquivo do repo se perde e não vale como documentação.
- Nada que importe para outras sessões, agentes ou modelos deve ficar só na memória privada de um agente. Vai para um arquivo versionado (este, `docs/` ou `plans/`).
- Os porquês, a motivação, as referências, o nome e o histórico ficam juntos em um único arquivo: `docs/contexto.md`. Não espalhar esse tipo de conteúdo em vários arquivos.
- Decisões ficam em ADRs, em `docs/adr/NNNN-titulo.md` (ver [ADR-0001](docs/adr/0001-registrar-decisoes-em-adr.md)). Decisões antigas não são apagadas: são marcadas como substituídas.
- Ao registrar histórico, preserve o caminho percorrido em vez de apagá-lo.

## Planos

- Ficam em `plans/PLAN-NNN.md`, numerados em sequência própria de 001 a 999. A numeração não representa versão: um plano é só "um plano de fazer algo", e pode haver quantos forem necessários.
- Um plano trata só de engenharia e arquitetura do app em Swift. Contexto, histórico e definições de produto ficam em `docs/`.
- Escreva e atualize o plano direto no arquivo. Escrever ou atualizar um plano não é executá-lo.
- **A execução de um plano (código do app) só começa quando o Bernardo pedir.** Não pergunte repetidamente se pode começar.
- Versões do app são controladas por tag do git e pela configuração de empacotamento do Swift, nunca pelos planos.

## Stack

- Swift, com SwiftUI para as telas e AppKit para janelas e painéis.
- App sem sandbox (necessário para as APIs de Acessibilidade).
- `LSUIElement = true`: o app não aparece no Dock nem no Cmd+Tab.
- Build e testes pelo terminal sempre que possível (`xcodebuild` e `swift test`).

## Como trabalhar neste projeto

- Respostas simples, objetivas e em português do Brasil.
- Antes de gerar uma entrega longa (especificação inteira, módulo completo), pergunte todas as dúvidas que faltam. Só escreva quando não houver mais lacunas.
- Animações devem ser rápidas e com propósito; evite movimentos lentos ou só decorativos.
- Não use APIs privadas da Apple sem antes avisar o risco e pedir confirmação.
- Mudanças de comportamento ou decisões novas devem ser registradas no repositório (ADR em `docs/adr/` e, se for o caso, `docs/visao.md` ou `docs/contexto.md`).

## Git

- Commits pequenos, separados por contexto, no padrão Conventional Commits.
- Nunca adicionar linha de coautoria de IA (`Co-Authored-By: Claude` ou similar) nas mensagens de commit.
