# AGENTS.md

Instruções para qualquer pessoa, sessão, agente ou modelo que trabalhe neste repositório. Este arquivo é a fonte canônica; o `CLAUDE.md` só o importa.

## Projeto

**SukkiriDesk**: app de uso pessoal para macOS que deixa a área de trabalho arrumada e funcional. Começa por um dock que complementa ou substitui o Dock do sistema.

- Nome do app: SukkiriDesk, escrito sempre junto (em documentos, interface e mensagens).
- Nome do repositório: `sukkiri-desk`.
- Domínio usado nos identificadores: `loureiro.pro` (do Bernardo). Uma página do app pode vir a existir num subdomínio dele.
- Bundle identifier: `pro.loureiro.sukkiri-desk`.

Leia antes de propor qualquer coisa:

| Arquivo | Conteúdo |
|---|---|
| [`docs/visao.md`](docs/visao.md) | Visão do produto, hipóteses técnicas, limitações, fases e questões em aberto |
| [`docs/contexto.md`](docs/contexto.md) | Motivação, propósito, referências, o nome e o histórico de tudo isso |
| [`docs/especificacao.md`](docs/especificacao.md) | Comportamento do app: o que ele faz e como se configura |
| [`docs/engenharia.md`](docs/engenharia.md) | Base técnica, organização do código, decisões de implementação, build, assinatura e instalação |
| [`plans/`](plans/) | Planos de execução em andamento (`PLAN-NNN.md`), quando houver |

## Situação atual

A v0.0.1 está implementada e em uso pelo Bernardo. O app evolui por pedidos dele, cada um documentado no comportamento (`docs/especificacao.md`) e na engenharia (`docs/engenharia.md`). As questões ainda abertas estão na seção "Em aberto" do `docs/visao.md`.

## Documentação

- **Os arquivos do repositório são a única fonte canônica.** Conversas de chat são insumo (orientações, escolhas, contexto, referências, desejos). O que não for levado para um arquivo do repo se perde e não vale como documentação.
- Nada que importe para outras sessões, agentes ou modelos deve ficar só na memória privada de um agente. Vai para um arquivo versionado (este ou `docs/`).
- Os porquês, a motivação, as referências, o nome e o histórico ficam juntos em um único arquivo: `docs/contexto.md`. Não espalhar esse tipo de conteúdo em vários arquivos.
- O projeto está em discovery e especificação: registre definições, hipóteses, alternativas e sugestões diretamente nos documentos apropriados, sem tratá-las como decisões formais.
- Um ADR só pode ser criado quando o Bernardo pedir **expressamente** a criação de um ADR. Sem esse pedido, atualize os arquivos locais existentes.
- Ao registrar histórico, preserve o caminho percorrido em vez de apagá-lo.

## Planos

- Ficam em `plans/PLAN-NNN.md`, numerados em sequência própria de 001 a 999. A numeração não representa versão: um plano é só "um plano de fazer algo", e pode haver quantos forem necessários.
- Um plano trata só de engenharia e arquitetura do app em Swift. Contexto, histórico e definições de produto ficam em `docs/`.
- Escreva e atualize o plano direto no arquivo. Escrever ou atualizar um plano não é executá-lo.
- Um plano vale para o momento em que foi feito: serve para planejar uma execução, não para documentar o app. Depois de executado, ele não é mais atualizado; o que tiver valor de documentação vai para `docs/` (engenharia em `docs/engenharia.md`, comportamento em `docs/especificacao.md`, porquês e histórico em `docs/contexto.md`) e o plano é apagado. Assim foi feito com o `PLAN-001` em 07/11/2026, a pedido do Bernardo.
- **A execução de um plano (código do app) só começa quando o Bernardo pedir.** Não pergunte repetidamente se pode começar.
- Como sugestão para quando houver releases, a versão do app pode ser controlada por tag do git e pela configuração de empacotamento do Swift, nunca pelos planos.

## Direções técnicas a validar

- Considerar Swift, com SwiftUI para as telas e AppKit para janelas e painéis.
- Investigar a necessidade de deixar o app sem sandbox para usar as APIs de Acessibilidade.
- Avaliar `LSUIElement = true` para que o app não apareça no Dock nem no Cmd+Tab.
- Preferir build e testes pelo terminal quando fizer sentido (`xcodebuild` e `swift test`).
- Toda a UI deve usar componentes, design system, estilo e padrões visuais nativos do macOS. Qualquer exceção exige pedido expresso do Bernardo antes de ser implementada.

## Como trabalhar neste projeto

- Respostas simples, objetivas e em português do Brasil.
- Antes de gerar uma entrega longa (especificação inteira, módulo completo), pergunte todas as dúvidas que faltam. Só escreva quando não houver mais lacunas.
- Animações devem ser rápidas e com propósito; evite movimentos lentos ou só decorativos.
- Não use APIs privadas da Apple sem antes avisar o risco e pedir confirmação.
- Mudanças de comportamento, hipóteses e sugestões devem ser registradas no repositório, no documento apropriado. Criar ADR somente sob pedido expresso do Bernardo.
- Tudo que o Bernardo pedir para ser feito deve ser documentado no repositório junto com a implementação (comportamento do app em `docs/especificacao.md`; engenharia em `docs/engenharia.md`), na mesma leva de mudanças.

## Git

- Commits pequenos, separados por contexto, no padrão Conventional Commits.
- Nunca adicionar linha de coautoria de IA (`Co-Authored-By: Claude` ou similar) nas mensagens de commit.
