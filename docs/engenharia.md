# SukkiriDesk: engenharia

Como o app é construído: base técnica, organização do código, decisões de implementação, ambiente de desenvolvimento, build, assinatura e instalação. O comportamento do app fica em [`especificacao.md`](especificacao.md); a visão e as hipóteses, em [`visao.md`](visao.md); os porquês e o histórico do projeto, em [`contexto.md`](contexto.md).

## Base técnica

| Item | Adotado | O que é |
|---|---|---|
| Linguagem | Swift 6 (`SWIFT_VERSION = 6.0`, modo de linguagem Swift 6) | Linguagem da Apple, compilada, com tipagem forte. O modo Swift 6 checa em tempo de compilação os erros de concorrência (acesso simultâneo a dados entre *threads*) |
| Interface | SwiftUI para as telas e AppKit para janelas e painéis, com componentes e padrões visuais nativos do macOS | **SwiftUI** é o framework declarativo de UI (a tela é função do estado). **AppKit** é o framework imperativo do macOS, que dá controle fino sobre janelas, o que o SwiftUI não oferece. Qualquer desvio da UI nativa exige pedido expresso do Bernardo |
| Barra | `NSPanel` não ativável, em nível flutuante | Tipo de janela do AppKit para painéis auxiliares. "Não ativável", recebe cliques sem tirar o foco do app em uso; o nível flutuante o mantém por cima das janelas comuns |
| Ciclo de vida | Agente (`LSUIElement = true` no `Info.plist`), sem ícone no Dock nem no Cmd+Tab, com um `NSStatusItem` na barra de status. O `LSUIElement` foi usado no início, retirado a pedido do Bernardo para o app aparecer no Dock e depois recolocado, também a pedido dele, com o ícone na barra de status no lugar | Um app "agente" roda sem ícone no Dock, como os apps de barra de menu |
| Sandbox | Desligado (sem entitlements) | O App Sandbox limita o que o app acessa. Com ele ativo, as APIs de Acessibilidade não controlam janelas de outros apps |
| Assinatura | Certificado autoassinado local "SukkiriDesk Local Signing", sempre a mesma identidade (ver "Assinatura") | O macOS associa as permissões concedidas à assinatura: se ela mudar a cada build, as permissões precisam ser concedidas de novo |
| Bundle identifier | `pro.loureiro.sukkiri-desk` | Identificador único do app no sistema. O macOS o usa para guardar preferências e permissões. Não deve mudar |
| Permissões | Acessibilidade (janelas, envio de atalhos) e Monitoramento de Entrada (comunicação HID com o O3C++). Gravação de Tela só se um dia houver miniaturas | Autorizações que o usuário concede em Ajustes do Sistema > Privacidade e Segurança |
| Versão mínima do macOS | macOS 27 (`MACOSX_DEPLOYMENT_TARGET = 27.0`) | A mais recente, por ser um app pessoal e para ter as APIs mais novas |
| Versão do app | `MARKETING_VERSION = 0.0.1`, `CURRENT_PROJECT_VERSION = 1`. Sugestão para quando houver releases: tag do git mais essas duas chaves | |

## Organização do código

Um único projeto Xcode (`SukkiriDesk.xcodeproj`), com um alvo `SukkiriDesk` e o código em `SukkiriDesk/`. A proposta inicial previa também um pacote Swift local (SwiftPM) para o núcleo sem interface, testado com `swift test`; até agora ele não foi criado (ver "Pendências").

| Arquivo | Responsabilidade |
|---|---|
| `SukkiriDeskApp.swift`, `AppDelegate.swift` | Entrada do app, ícone na barra de status, registro de início com a sessão, recarga da configuração e ligação entre as partes |
| `Models.swift` | Tipos da configuração: posição e comportamento da barra, grupos, apps, comandos (`DeskCommand`), `controls` (`ControlsConfiguration`), cores das luzes (`LightColor`) e widgets do visor (`DisplayWidget`) |
| `Configuration.swift` | Leitura e gravação do `~/.sukkiri/config.yaml` (`ConfigurationLoader`) e observação do arquivo (`ConfigurationWatcher`) |
| `DockPanelController.swift` | Painel da barra: posição, tamanho, ocultação automática, arrastar e salvar, fechar a faixa |
| `BarView.swift` | Views SwiftUI da barra (trilho, faixa do grupo, ícones, rótulo flutuante, arrastar apps entre grupos) e `BarState` |
| `RunningApplications.swift` | Apps em execução (`NSWorkspace`), abrir e trazer para a frente, e `WindowControl` (Acessibilidade) |
| `AppSwitcher.swift` | Lista de apps e janelas do direcional e o HUD dela |
| `HotKeys.swift` | Atalhos globais (`HotKeyCenter`) e o tipo `KeyShortcut` (texto do YAML, envio a outro app, código HID) |
| `Commands.swift` | `CommandController`: liga cada tecla a um comando e executa o comando |
| `Microphone.swift` | Mudo do microfone (`Microphone`) e observação do estado dele (`MicrophoneObserver`) |
| `DeskStatus.swift` | Estado mostrado nos dispositivos (`DeskStatus`, `DeskStatusCenter`, `SystemUsage`) e o protocolo `DeskDevice` |
| `SayoO3CDevice.swift` | Comunicação HID com o SayoDevice O3C++: teclas, luzes e visor |

## Decisões de implementação

### Configuração

- Lê e grava `~/.sukkiri/config.yaml`. Se o arquivo não existir, copia o `config.yaml` incluído no app. O `config.yaml` da raiz do repositório é só uma cópia de referência: o app não o lê. Ele foi um link simbólico para o `~/.sukkiri/config.yaml` do Bernardo até 09/11/2026, quando virou arquivo comum; desde então, editar o da raiz não muda nada na barra (em 18/11/2026 isso fez parecer que `width` não era obedecido).
- Recarregamento automático: `ConfigurationWatcher` observa o arquivo com `DispatchSource.makeFileSystemObjectSource` (eventos de escrita, extensão, remoção e renomeação) e reabre o arquivo quando o editor salva trocando-o (gravação atômica). As notificações são agrupadas por 0,15 s. O `AppDelegate` compara o texto com `ConfigurationLoader.lastKnownText` (o último texto lido ou gravado pelo app), para ignorar as gravações do próprio app, e, se mudou, desmonta a barra (`DockPanelController.close()`, que remove monitores e observadores) e cria outra com a configuração nova. Testado com troca do arquivo (`sed -i`) e com escrita no mesmo arquivo (`cp`).

### Painel da barra

- **Tamanho:** só `DockPanelController.updateFrame` muda a janela da barra. O `NSHostingView` usa `sizingOptions = [.intrinsicContentSize]`: com o padrão (`.standardBounds`, que inclui os limites mínimo e máximo), o AppKit redimensionava a janela sozinho a cada mudança do conteúdo, mantendo o canto inferior esquerdo, então a barra colada à direita crescia para fora da tela até o `updateFrame` (chamado num `Task`, depois da atualização do SwiftUI) puxá-la de volta; o trilho saía de baixo do mouse, a faixa fechava e reabria, e a barra sacudia (corrigido em 07/11/2026, conferido com um executável de teste: com `.standardBounds` a janela foi de 100 para 300 de largura com a origem parada; com `.intrinsicContentSize` ficou em 100 e o `fittingSize` continuou certo; com `[]` o `fittingSize` vira zero). O conteúdo também fica preso ao canto da borda da tela (`BarView.screenAnchor`, por `.frame(maxWidth: .infinity, maxHeight: .infinity, alignment:)`), para o trilho não sair do lugar no instante entre a mudança do conteúdo e o ajuste da janela. O canto acompanha a posição da barra, então vale para qualquer borda.
- **Fechar a faixa:** além da saída da área de rastreamento do painel, um monitor global e um local de movimento do mouse (sempre ligados, não só na ocultação automática) comparam a posição com as áreas visíveis do trilho e da faixa, medidas no SwiftUI (`onGeometryChange` em `.global`, guardadas em `BarState.railRect` e `stripRect`) e convertidas para coordenadas de tela. O painel é maior que o trilho e a faixa (sobra área transparente em volta da faixa), e a saída às vezes não chegava. Troca de Space, repouso, tela desligada e sessão inativa (notificações do `NSWorkspace`) também fecham a faixa.

### Apps e janelas

- `RunningApplications` observa o `NSWorkspace` (abertura, fechamento, ativação). `bringToFront` só ativa o app pelo Launch Services, como o Cmd+Tab; antes ele foi um `toggle` que ocultava e, depois, minimizava e levantava.
- Lista de apps e janelas (`AppSwitcher.swift`): `WindowControl.recentApplications` lista os apps `.regular` com alguma janela comum (`kAXStandardWindowSubrole`), menos o próprio Sukkiri. A ordem vem do app da frente e do `CGWindowListCopyWindowInfo(.optionOnScreenOnly)`, que lista as janelas da tela da frente para trás e dá o dono sem a permissão de Gravação de Tela; os demais seguem a ordem de ativação observada no `NSWorkspace`. Sem API privada.
- `WindowControl.focus` reexibe o app (`unhide`), desminimiza, marca a janela como principal (`kAXMainAttribute`), ativa o app (`kAXFrontmostAttribute`) e faz `kAXRaiseAction`; `WindowControl.activate` faz o mesmo para o app, restaurando uma janela se todas estiverem minimizadas. Cada app tem tempo-limite de 0,25 s nas chamadas de Acessibilidade (`AXUIElementSetMessagingTimeout`), para um app travado não segurar a lista.
- A lista de apps fica viva enquanto o HUD está na tela (some depois de 3 s sem uso ou quando outro comando usa o app escolhido); a lista de janelas do app, por 1 s depois do último toque. O HUD é um `NSPanel` não ativável em nível `.statusBar`, com SwiftUI e `glassEffect(.regular)`; as linhas (`SwitcherRow`) ficam separadas da view para um visor de dispositivo poder reaproveitá-las.
- Primeira versão (substituída em 22/10/2026): `WindowSwitcher.swift` passava por todas as janelas de todos os apps, pareando a janela da Acessibilidade com a do `CGWindowListCopyWindowInfo` por PID, posição e tamanho.

### Atalhos globais e comandos

- `HotKeys.swift` registra os atalhos com `RegisterEventHotKey` do Carbon (API pública, sem permissão, consome a tecla), traduz o texto do YAML (`KeyShortcut`) e envia atalhos a outro app (`CGEvent.postToPid`, com fonte de eventos `.privateState` para não misturar os modificadores que o dispositivo estiver segurando).
- `Commands.swift` (`CommandController`) liga cada tecla a um `DeskCommand` (`previous-app`, `next-app`, `previous-window`, `next-window`, `previous-tab`, `next-tab`, `button-1` a `button-4`, `mute-microphone`), resolve o atalho do app escolhido (`controls.apps`, com `ctrl+tab` e `ctrl+shift+tab` como padrão das abas) ou cai no app de `toggle-app`, espera o app ficar na frente (até 0,5 s) antes de enviar e, antes de cada comando, fecha a faixa do grupo aberto. O `AppDelegate` recria o controlador quando a configuração é recarregada. Nada depende do modelo do dispositivo.
- Troca de janelas por atalho por app (07/11/2026): `DeskCommand.sendsShortcut` inclui `previous-window` e `next-window`, então `apps` aceita esses comandos. Em `CommandController.perform`, se o app escolhido tem atalho para eles, o atalho é enviado (`send`, que traz o app para a frente antes); senão, segue `AppSwitcher.stepWindow` pela Acessibilidade. Usado no VS Code com `window.nativeTabs`, cujas abas de janela não aparecem em `kAXWindowsAttribute`: `ctrl+opt+f18` e `ctrl+opt+f19`, ligados no `keybindings.json` do VS Code a `workbench.action.showPreviousWindowTab` e `workbench.action.showNextWindowTab` (que chamam `selectPreviousTab:` e `selectNextTab:` do AppKit). Alternativa não adotada: apertar pela Acessibilidade os botões da barra de abas nativa (`AXTabGroup`), que dispensaria o atalho no VS Code mas depende da árvore de Acessibilidade de cada app.
- A leitura do YAML de `controls` foi conferida com um executável de teste compilado com `swiftc` a partir de `Models.swift`, `HotKeys.swift` e `Configuration.swift`. Daqui não dá para simular as teclas, porque o terminal não tem permissão para enviar eventos; o teste com o dispositivo é manual.

### Microfone

- `mute-microphone` é tratado antes da checagem de Acessibilidade, porque não precisa dela. Pelo CoreAudio, `Microphone` lê o dispositivo de entrada padrão (`kAudioHardwarePropertyDefaultInputDevice`) e inverte `kAudioDevicePropertyMute` no escopo de entrada. Se o dispositivo não tiver mudo ajustável, põe `kAudioDevicePropertyVolumeScalar` (elemento principal ou cada canal) em zero e guarda o volume anterior em `UserDefaults`, pela UID do dispositivo, para restaurar ao sair do mudo.
- Conferido em 05/11/2026 com um executável de teste (`swiftc` com `Microphone.swift`): no microfone do MacBook Air, que aceita mudo, dois toques ligaram e desligaram o mudo, lido de volta pelo CoreAudio. O caminho do volume não foi testado (nenhum microfone desta máquina precisa dele).
- `MicrophoneObserver` usa `AudioObjectAddPropertyListenerBlock` no dispositivo de entrada padrão do sistema e no mudo e volume do dispositivo atual, refazendo os observadores quando o padrão muda.

### SayoDevice O3C++

O protocolo HID do dispositivo, levantado por engenharia reversa, está registrado em [`visao.md`](visao.md) (seção do O3C++).

- **Estado:** `DeskStatus.swift` define `DeskStatus`, o protocolo `DeskDevice` (um por modelo de dispositivo, com `configure(_ controls:)`; antes se chamava `StatusDisplay`) e `DeskStatusCenter`, que junta o estado (ativação de apps no `NSWorkspace`, `SystemUsage` a cada 2 s com `host_statistics` e `host_statistics64`, GPU, `MicrophoneObserver`, hora) e só repassa aos dispositivos quando ele muda. O `AppDelegate` liga o centro ao abrir e o desliga em `applicationWillTerminate`.
- **Conexão:** `SayoO3CDevice` usa `IOHIDManager` com VID `0x8089`, PID `0x0009` e página `0xFF00`, com avisos de conexão e remoção na run loop principal. Pacote de 1024 bytes: relatório `0x22`, eco `0x12`, soma de 16 bits sobre o pacote inteiro, comando. O eco era `0x03` (o do o3cview) e passou a `0x12` (o do driver web), sem o qual os LEDs não mudavam. Nunca envia o comando de salvar (`0x0d`): tudo fica só na RAM do dispositivo. Ao encerrar, só fecha o `IOHIDManager`, sem devolver nada. A primeira versão lia as 16 camadas do visor ao conectar (uma por vez, porque com as 16 leituras seguidas a fila de relatórios de entrada perdia respostas) e as devolvia ao encerrar, com cópia em `UserDefaults`; foi retirada a pedido do Bernardo. Sem a permissão de Monitoramento de Entrada, chama `IOHIDRequestAccess` só se houver um O3C++ conectado.
- **Teclas:** ao conectar e a cada recarga do YAML, lê cada uma das 11 teclas (comando `0x10`, tamanho 4), troca a função principal (bytes 16 a 23 dos dados: modo, três zeros, modificadores HID e tecla HID) pelo atalho de `controls` e a escreve de volta (tamanho 60), uma por vez, sem salvar. `KeyShortcut` tem `hidUsage` e `hidModifiers` para isso. As teclas são configuradas antes de desenhar o visor: com as escritas do visor logo antes, a leitura da tecla 1 se perdia. Conferido em 05/11/2026 lendo as 11 teclas de volta pela sonda. Antes, um gerador de backup (`devices/sayo-o3c-pp/gerar-backup.py`) gravava as teclas num `.sayobak` para restaurar no driver web; foi retirado.
- **Luzes:** `DeskStatus.buttonLights` (cor já convertida para o LED, com o brilho) é calculado pelo `DeskStatusCenter` com o app da frente (`NSWorkspace`, sem estar oculto e com alguma janela de camada 0 na tela pelo `CGWindowListCopyWindowInfo`), nos avisos de ativação, ocultação e fim de apps e a cada 1 s (minimizar não gera aviso). `SayoO3CDevice` escreve o comando `0x11` (efeito estático, cor única, RGB nos bytes 20 a 22) com os ajustes físicos lidos com as teclas, só para as luzes que mudaram. `LightColor.ledColor(brightness:)` converte a cor do YAML para o LED: sRGB para linear, ganhos por canal (vermelho 2,44, verde 0,41, azul 1, calibrados para o #7e56c2 parecer certo, em 130, 10, 140) e escala com o canal mais forte em `brightness` x 255 (com 20%, dá 48, 4, 51; o Bernardo comparou 10%, 15%, 20% e 30%).
- **Visor:** grade de widgets definida em `DeskConfiguration.display` (seção `display` do YAML, células `a1` a `b4`, `DisplayWidget`), com `defaultDisplay` quando falta a seção. `DeskStatusCenter` monta `DeskStatus.cells` (`DisplayCell`: texto e fundo; o texto é branco se tiver contraste WCAG de pelo menos 3:1 com o fundo, senão preto). `SayoO3CDevice.layers(for:)` usa as 16 camadas assim: 0 a 7, um retângulo por célula (juntos cobrem a tela, sem precisar limpar); 8 a 15, o texto de cada célula, centralizado. Só reenvia as camadas que mudaram, e cada camada mudada é escrita também na tela de repouso (`0x23`), com o mesmo conteúdo, para o Nyan Cat de fábrica não aparecer. GPU por `IOServiceGetMatchingServices("IOAccelerator")` e a chave "Device Utilization %" de "PerformanceStatistics". O widget `vpn` procura um processo chamado `openvpn` na lista do `sysctl` (`KERN_PROC_ALL`, `p_comm`), que inclui processos de root sem pedir permissão.
- Histórico do visor: a primeira versão (05/11/2026) mostrava o app da frente, CPU e memória e o microfone, e a lista do direcional quando ela estava na tela. Foi conferida lendo o framebuffer pela sonda: com o app aberto, o visor mostrou o app da frente, CPU e memória e "MIC ON"; com o mudo ligado por fora do app, passou a "MIC MUDO" na faixa vermelha. Depois veio a grade de widgets, e a lista do direcional saiu do visor (`showSwitcher` removido).
- **Sonda do estudo:** app à parte (`Sayo Probe.app`, `pro.loureiro.sukkiri-desk.sayo-probe`, assinado com o certificado local), com a permissão de Monitoramento de Entrada, que lê o framebuffer (`0x25`) e envia comandos crus. Fica fora do repositório.

## Ambiente de desenvolvimento

- **O Xcode precisa estar instalado, mas não precisa ser o editor do dia a dia.** Ele fornece o SDK do macOS, o compilador, o `xcodebuild`, a assinatura e o depurador.
- **Dia a dia:** VS Code com a extensão oficial do Swift (que usa o SourceKit-LSP para autocompletar e navegar no código), mais o Claude Code. O Claude escreve o código e roda `xcodebuild` pelo terminal.
- **Xcode aberto só quando ajudar:** ver os *previews* do SwiftUI, depurar a interface e medir desempenho com o Instruments.
- **Instalação pelo terminal** (exige o `mas` do Homebrew e a App Store logada com o Apple ID; o `sudo` pede a senha):

  ```bash
  mas install 497799835 && \
  sudo xcode-select -s /Applications/Xcode.app/Contents/Developer && \
  sudo xcodebuild -license accept && \
  xcodebuild -runFirstLaunch && \
  code --install-extension swiftlang.swift-vscode && \
  xcodebuild -version
  ```

  Em ordem: instala o Xcode (ID 497799835 na App Store), aponta as ferramentas de linha de comando para ele, aceita a licença, instala os componentes da primeira execução, instala a extensão do Swift no VS Code e mostra a versão instalada.
- O Xcode tem integração própria com o Claude e, em versões recentes, expõe ferramentas por MCP para agentes externos. Isso é opcional: o fluxo pelo terminal basta.

## Build e instalação

Para compilar e abrir o app (ele não aparece no Dock; mostra um ícone na barra de status enquanto está aberto):

```bash
xcodebuild -project SukkiriDesk.xcodeproj -scheme "SukkiriDesk" -configuration Debug -derivedDataPath .build build
open "/Applications/SukkiriDesk.app"
```

- O alvo tem uma fase de build "Instalar em /Applications", que roda ao fim de todo build, apaga o `SukkiriDesk.app` antigo de `/Applications`, copia o novo com `ditto` e assina a cópia com a mesma identidade (`EXPANDED_CODE_SIGN_IDENTITY`). Para isso a fase precisa de `ENABLE_USER_SCRIPT_SANDBOXING = NO`. Tentou-se antes gerar o app direto em `/Applications` com `DEPLOYMENT_LOCATION`, mas o build falhou com "Cycle inside a single target".
- O build não reinicia o app em execução. Para usar o build novo: `pkill -x SukkiriDesk` e `open /Applications/SukkiriDesk.app`.
- Para fechar: "Encerrar SukkiriDesk" no menu do botão direito no fundo da barra ou no menu do ícone na barra de status, ou `pkill -x "SukkiriDesk"`.
- Início com a sessão: o app se registra (`SMAppService.mainApp`) a partir do caminho de onde foi aberto, e refaz o registro sozinho quando esse caminho muda (`loginItemPath` em `UserDefaults`).

## Assinatura

No início o build saía assinado ad hoc (`CODE_SIGNING_ALLOWED = NO`), e a permissão de Acessibilidade se perdia a cada build. Entre a identidade gratuita do Xcode (Apple ID) e um certificado autoassinado local, o Bernardo escolheu o certificado autoassinado.

- Projeto: `CODE_SIGNING_ALLOWED = YES`, `CODE_SIGN_STYLE = Manual`, `CODE_SIGN_IDENTITY = "SukkiriDesk Local Signing"`. O requisito designado fica `identifier "pro.loureiro.sukkiri-desk" and certificate root = H"<hash do certificado>"`, estável entre builds.
- Identidade: certificado "SukkiriDesk Local Signing" (RSA 2048, 10 anos, uso `codeSigning`), com a chave privada só no keychain de login desta máquina.
- O certificado precisa de confiança para assinatura de código no keychain de login. Sem ela (`CSSMERR_TP_NOT_TRUSTED`) ele assina normalmente, mas no macOS 27.0.1 (30/10/2026) a permissão de Acessibilidade voltou a se perder a cada build: o banco do TCC (`/Library/Application Support/com.apple.TCC/TCC.db`, serviço `kTCCServiceAccessibility`) gravou para o app um requisito `cdhash H"…"`, preso ao build em que a permissão foi dada, em vez do requisito designado. O app continuava marcado como autorizado em Ajustes do Sistema, mas cada build novo era recusado e o pedido de permissão reaparecia. O TCC só usa o requisito designado quando a cadeia do certificado é confiável. Confirmado em 30/10/2026: com a confiança, a permissão concedida de novo ficou gravada com o requisito designado, e um build seguinte, com outro CDHash, continuou autorizado.
- Em 05/11/2026, quando o nome passou a ser escrito junto, o certificado foi recriado como "SukkiriDesk Local Signing" (o anterior, "Sukkiri Desk Local Signing", foi apagado do keychain), com confiança para assinatura de código dada pelo Bernardo e as permissões de Acessibilidade e Monitoramento de Entrada concedidas de novo. No mesmo dia, o produto e o alvo do Xcode passaram de "Sukkiri Desk" para `SukkiriDesk` (o app instalado é `/Applications/SukkiriDesk.app`).
- Em outra máquina, ou se o certificado se perder, recriar com o mesmo nome (as permissões precisam ser concedidas de novo, porque o hash muda):

  ```bash
  cat > cert.cnf <<'CNF'
  [req]
  distinguished_name = dn
  x509_extensions = ext
  prompt = no
  [dn]
  CN = SukkiriDesk Local Signing
  O = loureiro.pro
  [ext]
  basicConstraints = critical,CA:false
  keyUsage = critical,digitalSignature
  extendedKeyUsage = critical,codeSigning
  subjectKeyIdentifier = hash
  CNF
  /usr/bin/openssl req -x509 -newkey rsa:2048 -nodes -keyout key.pem -out cert.pem -days 3650 -config cert.cnf
  P=$(/usr/bin/openssl rand -hex 16)
  /usr/bin/openssl pkcs12 -export -inkey key.pem -in cert.pem -name "SukkiriDesk Local Signing" -out id.p12 -passout pass:$P
  security import id.p12 -k ~/Library/Keychains/login.keychain-db -P $P -T /usr/bin/codesign
  rm -f key.pem id.p12
  ```
- Confiança só para assinatura de código (pede a senha do usuário), depois apagar a permissão antiga presa ao hash e concedê-la de novo, uma vez, ao abrir o app:

  ```bash
  security find-certificate -c "SukkiriDesk Local Signing" -p > /tmp/sukkiri-cert.pem
  security add-trusted-cert -r trustRoot -p codeSign -k ~/Library/Keychains/login.keychain-db /tmp/sukkiri-cert.pem
  tccutil reset Accessibility pro.loureiro.sukkiri-desk
  ```
- Para conferir: `sudo sqlite3 "/Library/Application Support/com.apple.TCC/TCC.db" "select hex(csreq) from access where client = 'pro.loureiro.sukkiri-desk'"`. Com o requisito designado, o valor é longo e contém o hash do certificado; com `cdhash`, é curto (`FADE0C00000000280000000100000008…`).

## Pendências

Itens de engenharia propostos no início e ainda não feitos:

- Testes unitários do núcleo (configuração, agrupamento, regras de exibição). Hoje não há alvo de testes; as conferências foram feitas com executáveis de teste compilados à parte com `swiftc`.
- Pacote Swift local para o núcleo sem interface, para testar com `swift test`, e o layout de pastas que isso pede (app, núcleo, testes).
- Abstrair o `NSWorkspace` e a Acessibilidade atrás de protocolos, para testar sem o sistema real.
- Roteiro de teste manual para o que depende do sistema (permissões, foco de janelas, vários monitores, coexistência com o Dock nativo, posição da barra, teclas do O3C++).
- Roteiro de inspeção visual para confirmar o uso dos componentes e padrões nativos do macOS; toda exceção deve apontar para o pedido expresso que a autorizou.
- Depois da validação do conceito, avaliar um script para esconder e restaurar o Dock nativo (comandos em [`visao.md`](visao.md), "Limitações conhecidas").
