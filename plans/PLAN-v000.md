# PLAN-v0: Sukkiri Desk

Plano de execução da versão 0 do Sukkiri Desk: engenharia e arquitetura do app para macOS em Swift.

Contexto do produto, propósito, nome e decisões ficam em `docs/` (ver [`docs/visao.md`](../docs/visao.md) e [`docs/decisoes.md`](../docs/decisoes.md)). Este arquivo trata só de como construir o app.

## Objetivo da v0

Gerar uma versão **compilada, instalável, utilizável e testável** do app.

## Pré-requisito

- [ ] Especificação suficiente em `docs/especificacao.md` (respostas à seção "Em aberto" do `docs/visao.md`). Nenhum código do app é escrito antes disso.
- [ ] Escopo funcional da v0 fechado na especificação (provavelmente o núcleo descrito em "V1: núcleo" no `docs/visao.md`).

## Base técnica já decidida

Fonte: `docs/visao.md`, seção "Decisões técnicas".

| Item | Decisão |
|---|---|
| Linguagem | Swift |
| Interface | SwiftUI para as telas, AppKit para janelas e painéis (`NSPanel` não ativável, em nível flutuante) |
| Ciclo de vida | `LSUIElement = true`: fora do Dock e do Cmd+Tab |
| Sandbox | Desligado (necessário para as APIs de Acessibilidade) |
| Build | Pelo terminal sempre que possível (`xcodebuild` ou Swift Package Manager) |
| Assinatura | Certificado de desenvolvimento gratuito, sempre a mesma identidade, para não perder as permissões a cada build |
| Bundle identifier | `dev.bernardolm.sukkiri-desk` (previsto; não deve mudar depois de definido) |
| Permissões | Acessibilidade (listar e focar janelas). Gravação de Tela só para miniaturas, fora da v0 se a v0 for o núcleo |

## Engenharia e arquitetura (a definir)

### 1. Estrutura do projeto
- [ ] Escolher entre um projeto Xcode (`.xcodeproj`) e um pacote SwiftPM com um *target* de app. Critério: build e testes 100% pelo terminal, com `Info.plist` e *entitlements* sob controle.
- [ ] Versão mínima do macOS.
- [ ] Layout de pastas (app, núcleo, testes).

### 2. Módulos
Rascunho a validar, a partir das APIs listadas no `docs/visao.md`:
- [ ] **Configuração**: lê o arquivo de configuração (JSON ou YAML, a decidir), com grupos e apps fixados.
- [ ] **Apps em execução**: observa o `NSWorkspace` (abertura, fechamento, ativação).
- [ ] **Janelas**: lista e foca janelas via Acessibilidade (`AXUIElement`, `AXRaise`) e `CGWindowListCopyWindowInfo`. Entra na v0 só se a especificação incluir a lista de janelas.
- [ ] **Permissões**: verifica e solicita Acessibilidade, com mensagem clara ao usuário.
- [ ] **Interface**: o painel da barra (AppKit) e as views (SwiftUI).

### 3. Build, assinatura e instalação
- [ ] Comando de build reproduzível pelo terminal.
- [ ] Assinatura com identidade fixa.
- [ ] Instalação local (copiar para `/Applications` ou `~/Applications`).
- [ ] Início junto com o login (se a especificação pedir).
- [ ] Script para esconder e restaurar o Dock nativo (comandos em `docs/visao.md`, "Limitações conhecidas").

### 4. Testes
- [ ] Testes unitários do que não depende do sistema (configuração, agrupamento, regras de exibição).
- [ ] Abstrair `NSWorkspace` e Acessibilidade atrás de protocolos, para testar sem o sistema real.
- [ ] Roteiro de teste manual para o que depende do sistema (permissões, foco de janelas, vários monitores).

### 5. Marcos da v0
A definir depois da especificação.

## Commits
Pequenos, separados por contexto, no padrão Conventional Commits.
