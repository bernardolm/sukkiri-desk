# PLAN-001: primeira versão compilável do Sukkiri Desk

Plano para construir a primeira versão do Sukkiri Desk: engenharia e arquitetura do app para macOS em Swift.

Contexto do produto e decisões ficam em [`docs/visao.md`](../docs/visao.md), [`docs/contexto.md`](../docs/contexto.md) e [`docs/adr/`](../docs/adr/). Este arquivo trata só de como construir o app.

## Objetivo

Gerar uma versão **compilada, instalável, utilizável e testável** do app.

## Pré-requisitos

- [ ] Especificação suficiente em `docs/especificacao.md` (respostas à seção "Em aberto" do `docs/visao.md`). Nenhum código do app é escrito antes disso ([ADR-0009](../docs/adr/0009-especificacao-antes-do-codigo.md)).
- [ ] Escopo funcional desta primeira versão fechado na especificação (provavelmente o núcleo descrito em "V1: núcleo" no `docs/visao.md`).
- [ ] **Instalar o Xcode completo** (pela App Store ou pelo site de desenvolvedores da Apple) e apontar as ferramentas para ele com `sudo xcode-select -s /Applications/Xcode.app`. Hoje a máquina só tem as Command Line Tools, e o `xcodebuild` não funciona sem o Xcode.
- [ ] Criar a identidade de assinatura de desenvolvimento gratuita: no Xcode, entrar com um Apple ID em Settings > Accounts.

## Ambiente de desenvolvimento

- **O Xcode precisa estar instalado, mas não precisa ser o editor do dia a dia.** Ele fornece o SDK do macOS, o compilador, o `xcodebuild`, a assinatura e o depurador.
- **Dia a dia:** VS Code com a extensão oficial do Swift (que usa o SourceKit-LSP para autocompletar e navegar no código), mais o Claude Code. O Claude escreve o código e roda `xcodebuild` e `swift test` pelo terminal.
- **Xcode aberto só quando ajudar:** configurar a conta e a assinatura, ver os *previews* do SwiftUI, depurar a interface e medir desempenho com o Instruments.
- **Instalação pelo terminal** (exige o `mas` do Homebrew e a App Store logada com o Apple ID; o `sudo` pede a senha):

  ```bash
  mas install 497799835 && \
  sudo xcode-select -s /Applications/Xcode.app/Contents/Developer && \
  sudo xcodebuild -license accept && \
  xcodebuild -runFirstLaunch && \
  code --install-extension swiftlang.swift-vscode && \
  xcodebuild -version
  ```

  Em ordem: instala o Xcode (ID 497799835 na App Store), aponta as ferramentas de linha de comando para ele, aceita a licença, instala os componentes da primeira execução, instala a extensão do Swift no VS Code e mostra a versão instalada. Depois, abrir o Xcode uma vez e entrar com o Apple ID em Settings > Accounts para criar a identidade de assinatura.
- O Xcode tem integração própria com o Claude e, em versões recentes, expõe ferramentas por MCP para agentes externos. Isso é opcional: o fluxo pelo terminal basta. Confirmar o que está disponível na versão instalada.

## Base técnica já decidida

Decisões em [ADR-0010](../docs/adr/0010-stack-swift-swiftui-appkit.md) e [ADR-0011](../docs/adr/0011-projeto-xcode.md).

| Item | Decisão | O que é |
|---|---|---|
| Linguagem | Swift 6 (modo de linguagem Swift 6) | Linguagem da Apple, compilada, com tipagem forte. O modo Swift 6 checa em tempo de compilação os erros de concorrência (acesso simultâneo a dados entre *threads*) |
| Interface | SwiftUI para as telas, AppKit para janelas e painéis | **SwiftUI** é o framework declarativo e moderno de UI (parecido com React: a tela é função do estado). **AppKit** é o framework antigo e imperativo do macOS. Ele dá controle fino sobre janelas, o que o SwiftUI não oferece |
| Barra | `NSPanel` não ativável, em nível flutuante | `NSPanel` é um tipo de janela do AppKit pensado para painéis auxiliares (como paletas de ferramentas). Configurado como "não ativável", ele recebe cliques sem tirar o foco do app em uso. O nível flutuante o mantém por cima das janelas comuns |
| Ciclo de vida | `LSUIElement = true` | Chave do `Info.plist` (o arquivo de metadados do app) que transforma o app em "agente": ele roda sem ícone no Dock e sem aparecer no Cmd+Tab, como os apps de barra de menu |
| Sandbox | Desligado | O App Sandbox é o isolamento de segurança do macOS: limita o que o app acessa (arquivos, rede, outros apps). É obrigatório na App Store. Com ele ativo, as APIs de Acessibilidade não podem controlar janelas de outros apps, então ele fica desligado |
| Assinatura | Certificado de desenvolvimento gratuito, sempre a mesma identidade | Todo app no macOS é assinado digitalmente. A assinatura identifica quem gerou o binário. O macOS associa as permissões concedidas a essa assinatura: se ela mudar a cada build, as permissões precisam ser concedidas de novo |
| Bundle identifier | `pro.loureiro.sukkiri-desk` | Identificador único do app no sistema, em notação de domínio invertido. O macOS usa esse identificador para guardar preferências e permissões. Não deve mudar depois da primeira instalação |
| Permissões | Acessibilidade. Gravação de Tela só se houver miniaturas | São autorizações que o usuário concede em Ajustes do Sistema > Privacidade e Segurança. **Acessibilidade** permite ler e controlar a interface de outros apps (listar e focar janelas). **Gravação de Tela** permite capturar a imagem de janelas (miniaturas) |
| Versão mínima do macOS | macOS 27 | A versão mais recente, por ser um app pessoal e para ter acesso às APIs mais novas |
| Versão do app | Tag do git + `MARKETING_VERSION` / `CURRENT_PROJECT_VERSION` | Ver [ADR-0004](../docs/adr/0004-versao-por-git-tag.md) |

## Engenharia e arquitetura

### 1. Estrutura do projeto (decidida)
- Projeto Xcode (`.xcodeproj`) para o app, com pastas sincronizadas (*buildable folders*).
- Pacote Swift local (SwiftPM) para o núcleo sem interface, testado com `swift test`.
- Build, testes e assinatura pelo terminal com `xcodebuild`.
- [ ] Layout de pastas (app, núcleo, testes).

### 2. Módulos
Rascunho a validar, a partir das APIs listadas no `docs/visao.md`:
- [ ] **Configuração**: lê o arquivo de configuração (JSON ou YAML, a decidir), com grupos e apps fixados.
- [ ] **Apps em execução**: observa o `NSWorkspace` (abertura, fechamento, ativação).
- [ ] **Janelas**: lista e foca janelas via Acessibilidade (`AXUIElement`, `AXRaise`) e `CGWindowListCopyWindowInfo`. Entra nesta primeira versão só se a especificação incluir a lista de janelas.
- [ ] **Permissões**: verifica e solicita Acessibilidade, com mensagem clara ao usuário.
- [ ] **Interface**: o painel da barra (AppKit) e as views (SwiftUI).

### 3. Build, assinatura e instalação
- [ ] Comando de build reproduzível pelo terminal.
- [ ] Assinatura com identidade fixa.
- [ ] Instalação local (copiar para `/Applications` ou `~/Applications`).
- [ ] Início junto com o login (se a especificação pedir).
- [ ] Script para esconder e restaurar o Dock nativo (comandos em `docs/visao.md`, "Limitações conhecidas").

### 4. Testes
- [ ] Testes unitários do núcleo (configuração, agrupamento, regras de exibição) com `swift test`.
- [ ] Abstrair o `NSWorkspace` e a Acessibilidade atrás de protocolos, para testar sem o sistema real.
- [ ] Roteiro de teste manual para o que depende do sistema (permissões, foco de janelas, vários monitores).

### 5. Marcos
A definir depois da especificação.

## Commits
Pequenos, separados por contexto, no padrão Conventional Commits.
