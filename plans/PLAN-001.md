# PLAN-001: v0.0.1 compilável do SukkiriDesk

Plano para construir a primeira versão do SukkiriDesk: engenharia e arquitetura do app para macOS em Swift.

Contexto do produto, hipóteses e sugestões ficam em [`docs/visao.md`](../docs/visao.md) e [`docs/contexto.md`](../docs/contexto.md). Este arquivo trata só de como construir o app quando a especificação estiver pronta.

## Objetivo

Gerar a versão **0.0.1**, compilada, instalável, utilizável e testável do app.

## Pré-requisitos

- [ ] Especificação suficiente em `docs/especificacao.md` (respostas à seção "Em aberto" do `docs/visao.md`). Nenhum código do app é escrito antes disso.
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

## Base técnica sugerida, a validar

| Item | Sugestão | O que é |
|---|---|---|
| Linguagem | Swift 6 (modo de linguagem Swift 6) | Linguagem da Apple, compilada, com tipagem forte. O modo Swift 6 checa em tempo de compilação os erros de concorrência (acesso simultâneo a dados entre *threads*) |
| Interface | SwiftUI para as telas e AppKit para janelas e painéis, com componentes e padrões visuais nativos do macOS | **SwiftUI** é o framework declarativo e moderno de UI (parecido com React: a tela é função do estado). **AppKit** é o framework antigo e imperativo do macOS. Ele dá controle fino sobre janelas, o que o SwiftUI não oferece. Qualquer desvio da UI nativa exige pedido expresso do Bernardo |
| Barra | `NSPanel` não ativável, em nível flutuante | `NSPanel` é um tipo de janela do AppKit pensado para painéis auxiliares (como paletas de ferramentas). Configurado como "não ativável", ele recebe cliques sem tirar o foco do app em uso. O nível flutuante o mantém por cima das janelas comuns |
| Ciclo de vida | Agente (`LSUIElement = true`), sem ícone no Dock, com um `NSStatusItem` na barra de status. O `LSUIElement` foi usado no início, retirado a pedido do Bernardo para o app aparecer no Dock e depois recolocado, também a pedido dele, com o ícone na barra de status no lugar | Chave do `Info.plist` (o arquivo de metadados do app) que transforma o app em "agente": ele roda sem ícone no Dock e sem aparecer no Cmd+Tab, como os apps de barra de menu |
| Sandbox | Desligado | O App Sandbox é o isolamento de segurança do macOS: limita o que o app acessa (arquivos, rede, outros apps). É obrigatório na App Store. Com ele ativo, as APIs de Acessibilidade não podem controlar janelas de outros apps, então ele fica desligado |
| Assinatura | Certificado de desenvolvimento gratuito, sempre a mesma identidade | Todo app no macOS é assinado digitalmente. A assinatura identifica quem gerou o binário. O macOS associa as permissões concedidas a essa assinatura: se ela mudar a cada build, as permissões precisam ser concedidas de novo |
| Bundle identifier | `pro.loureiro.sukkiri-desk` | Identificador único do app no sistema, em notação de domínio invertido. O macOS usa esse identificador para guardar preferências e permissões. Não deve mudar depois da primeira instalação |
| Permissões | Acessibilidade. Gravação de Tela só se houver miniaturas | São autorizações que o usuário concede em Ajustes do Sistema > Privacidade e Segurança. **Acessibilidade** permite ler e controlar a interface de outros apps (listar e focar janelas). **Gravação de Tela** permite capturar a imagem de janelas (miniaturas) |
| Versão mínima do macOS | macOS 27 | A versão mais recente, por ser um app pessoal e para ter acesso às APIs mais novas |
| Versão do app | Tag do git + `MARKETING_VERSION` / `CURRENT_PROJECT_VERSION` | Proposta para quando houver releases |

## Engenharia e arquitetura

### 1. Estrutura do projeto (proposta)
- Projeto Xcode (`.xcodeproj`) para o app, com pastas sincronizadas (*buildable folders*).
- Pacote Swift local (SwiftPM) para o núcleo sem interface, testado com `swift test`.
- Build, testes e assinatura pelo terminal com `xcodebuild`.
- [ ] Layout de pastas (app, núcleo, testes).

### 2. Módulos
Rascunho a validar, a partir das APIs listadas no `docs/visao.md`:
- [ ] **Configuração**: lê e grava `~/.sukkiri/config.yaml`, com grupos (e seus ícones), apps fixados, posição, margem, deslocamento e comportamento da barra. O padrão inicial é o limite esquerdo da tela, com ocultação automática.
  - Recarregamento automático: `ConfigurationWatcher` observa o arquivo com `DispatchSource.makeFileSystemObjectSource` (eventos de escrita, extensão, remoção e renomeação) e reabre o arquivo quando o editor salva trocando-o (gravação atômica). As notificações são agrupadas por 0,15 s. O `AppDelegate` compara o texto com `ConfigurationLoader.lastKnownText` (o último texto lido ou gravado pelo app), para ignorar as gravações do próprio app, e, se mudou, desmonta a barra (`DockPanelController.close()`, que remove monitores e observadores) e cria outra com a configuração nova. Testado com troca do arquivo (`sed -i`) e com escrita no mesmo arquivo (`cp`).
- [ ] **Apps em execução**: observa o `NSWorkspace` (abertura, fechamento, ativação).
- [ ] **Janelas**: lista e foca janelas via Acessibilidade (`AXUIElement`, `AXRaise`) e `CGWindowListCopyWindowInfo`. Entra nesta primeira versão só se a especificação incluir a lista de janelas.
  - Lista de apps e janelas (`AppSwitcher.swift`): `WindowControl.recentApplications` lista os apps `.regular` com alguma janela comum (`kAXStandardWindowSubrole`), menos o próprio Sukkiri. A ordem vem do app da frente e do `CGWindowListCopyWindowInfo(.optionOnScreenOnly)`, que lista as janelas da tela da frente para trás e dá o dono sem a permissão de Gravação de Tela; os demais seguem a ordem de ativação observada no `NSWorkspace`. Sem API privada.
  - `WindowControl.focus` reexibe o app (`unhide`), desminimiza, marca a janela como principal (`kAXMainAttribute`), ativa o app (`kAXFrontmostAttribute`) e faz `kAXRaiseAction`; `WindowControl.activate` faz o mesmo para o app, restaurando uma janela se todas estiverem minimizadas. Cada app tem tempo-limite de 0,25 s nas chamadas de Acessibilidade (`AXUIElementSetMessagingTimeout`), para um app travado não segurar a lista.
  - A lista de apps fica viva enquanto o HUD está na tela (some depois de 3 s sem uso ou quando outro comando usa o app escolhido); a lista de janelas do app, por 1 s depois do último toque. O HUD é um `NSPanel` não ativável em nível `.statusBar`, com SwiftUI e `glassEffect(.regular)`; as linhas (`SwitcherRow`) ficam separadas da view para o visor do dispositivo poder reaproveitá-las.
  - Primeira versão (substituída em 22/10/2026): `WindowSwitcher.swift` passava por todas as janelas de todos os apps, pareando a janela da Acessibilidade com a do `CGWindowListCopyWindowInfo` por PID, posição e tamanho.
- [ ] **Atalhos globais e comandos**: `HotKeys.swift` registra os atalhos com `RegisterEventHotKey` do Carbon (API pública, sem permissão, consome a tecla), traduz o texto do YAML (`KeyShortcut`) e envia atalhos a outro app (`CGEvent.postToPid`, com fonte de eventos `.privateState` para não misturar os modificadores que o dispositivo estiver segurando). `Commands.swift` (`CommandController`) liga cada tecla a um `DeskCommand` (`previous-app`, `next-app`, `previous-window`, `next-window`, `previous-tab`, `next-tab`, `button-1`, `button-2`, `mute-microphone`), resolve o atalho do app escolhido (`controls.apps`, com `ctrl+tab` e `ctrl+shift+tab` como padrão das abas) ou cai na alternância de `toggle-app`, espera o app ficar na frente (até 0,5 s) antes de enviar e, antes de cada comando, fecha a faixa do grupo aberto. O `AppDelegate` recria o controlador quando a configuração é recarregada. Nada depende do modelo do dispositivo.
  - Mudo do microfone (`Microphone.swift`): `mute-microphone` é tratado antes da checagem de Acessibilidade, porque não precisa dela. Pelo CoreAudio, lê o dispositivo de entrada padrão (`kAudioHardwarePropertyDefaultInputDevice`) e inverte `kAudioDevicePropertyMute` no escopo de entrada. Se o dispositivo não tiver mudo ajustável, põe `kAudioDevicePropertyVolumeScalar` (elemento principal ou cada canal) em zero e guarda o volume anterior em `UserDefaults`, pela UID do dispositivo, para restaurar ao sair do mudo. Conferido em 05/11/2026 com um executável de teste (`swiftc` com `Microphone.swift`): no microfone do MacBook Air, que aceita mudo, dois toques ligaram e desligaram o mudo, lido de volta pelo CoreAudio. O caminho do volume não foi testado (nenhum microfone desta máquina precisa dele). Sem observador de troca de dispositivo nem de mudança feita fora do app; o sinal no visor vai precisar dos dois (`AudioObjectAddPropertyListenerBlock`).
  - [ ] Teste manual com o O3C++ configurado no driver da Sayo (F16 a F19, Shift+F16 a Shift+F19 e F20 no clique do potenciômetro). Pendente: daqui não deu para simular as teclas, porque o terminal não tem permissão para enviar eventos. A leitura do YAML foi conferida com um executável de teste compilado com `swiftc` a partir de `Models.swift`, `HotKeys.swift` e `Configuration.swift`.
  - [x] Visor do O3C++ (05/11/2026). `DeskStatus.swift`: `DeskStatus` (app da frente, lista do direcional, CPU, memória e microfone), o protocolo `StatusDisplay` (um por modelo de dispositivo) e `DeskStatusCenter`, que junta o estado (ativação de apps no `NSWorkspace`, `SystemUsage` a cada 2 s com `host_statistics` e `host_statistics64`, `MicrophoneObserver` e as linhas do HUD vindas do `AppSwitcher`) e só repassa aos visores quando ele muda. O `AppDelegate` liga o centro ao abrir e o desliga em `applicationWillTerminate`. `MicrophoneObserver` (em `Microphone.swift`) usa `AudioObjectAddPropertyListenerBlock` no dispositivo de entrada padrão do sistema e no mudo e volume do dispositivo atual, refazendo os observadores quando o padrão muda.
    - `SayoO3CDevice.swift`: `IOHIDManager` com VID `0x8089`, PID `0x0009` e página `0xFF00`, avisos de conexão e remoção na run loop principal. Ao conectar, escreve as camadas do estado (comando `0x22`, tamanho 60). Ao encerrar, só fecha o `IOHIDManager`, sem devolver nada. A primeira versão lia as 16 camadas ao conectar (uma por vez, porque com as 16 leituras seguidas a fila de relatórios de entrada perdia respostas) e as devolvia ao encerrar, com cópia em `UserDefaults`; foi retirada a pedido do Bernardo. Só reenvia as camadas que mudaram. Nunca envia o comando de salvar (`0x0d`). Pacote de 1024 bytes: relatório `0x22`, eco `0x03`, soma de 16 bits sobre o pacote inteiro, comando. Sem a permissão de Monitoramento de Entrada, chama `IOHIDRequestAccess` só se houver um O3C++ conectado.
    - Conferido em 05/11/2026 lendo o framebuffer pela sonda do estudo: com o app aberto, o visor mostrou o app da frente, CPU e memória e "MIC ON"; com o mudo ligado por fora do app (executável de teste), passou a "MIC MUDO" na faixa vermelha. A lista do direcional no visor não foi conferida (as teclas do O3C++ estão sem configuração depois da restauração de fábrica).
    - Teclas do O3C++ (`SayoO3CDevice`, antes `SayoO3CDisplay`): ao conectar e a cada recarga do YAML, lê cada uma das 11 teclas (comando `0x10`, tamanho 4), troca a função principal (bytes 16 a 23 dos dados: modo, três zeros, modificadores HID e tecla HID) pelo atalho de `controls` e a escreve de volta (tamanho 60), uma por vez, sem salvar. `KeyShortcut` ganhou `hidUsage` e `hidModifiers`. O protocolo `StatusDisplay` virou `DeskDevice`, com `configure(_ controls:)`. `DeskCommand` ganhou `button-3` e `button-4`, para as 4 teclas. Conferido em 05/11/2026 lendo as 11 teclas de volta pela sonda. Antes, um gerador de backup (`devices/sayo-o3c-pp/gerar-backup.py`) gravava as teclas num `.sayobak` para restaurar no driver web; foi retirado.
    - Luzes das teclas: `DeskStatus.buttonLights` (cor já convertida para o LED, com o brilho, por `LightColor.ledColor(brightness:)`), calculado pelo `DeskStatusCenter` com o app da frente (`NSWorkspace`, sem estar oculto e com alguma janela de camada 0 na tela pelo `CGWindowListCopyWindowInfo`), nos avisos de ativação, ocultação e fim de apps e a cada 1 s (minimizar não gera aviso). `SayoO3CDevice` escreve o comando `0x11` (efeito estático, cor única, RGB nos bytes 20 a 22) com os ajustes físicos lidos com as teclas, só para as luzes que mudaram. O byte de eco dos pacotes passou de `0x03` para `0x12`, sem o qual os LEDs não mudavam. As teclas são configuradas antes de desenhar o visor: com as escritas do visor logo antes, a leitura da tecla 1 se perdia. `ControlsConfiguration` ganhou `lightColors` (`light`) e `lightBrightness` (`light-brightness`). `LightColor.ledColor(brightness:)` converte a cor do YAML para o LED: sRGB para linear, ganhos por canal (vermelho 2,44, verde 0,41, azul 1, calibrados para o #7e56c2 parecer certo, em 130, 10, 140) e escala com o canal mais forte em `brightness` x 255 (o padrão, 20%, dá 48, 4, 51; o Bernardo escolheu 20% comparando 10%, 15%, 20% e 30%). `RunningApplications.toggle` passou a minimizar e levantar em vez de ocultar e, depois, foi trocado por `bringToFront`, que só ativa o app pelo Launch Services, como o Cmd+Tab.
    - Grade de widgets do visor: `DeskConfiguration.display` (seção `display` do YAML, células `a1` a `b4`, `DisplayWidget`), com `defaultDisplay` quando falta a seção. `DeskStatusCenter` guarda os dados (app da frente, CPU, memória, GPU, microfone, hora) e monta `DeskStatus.cells` (`DisplayCell`: texto e fundo; o texto é branco se tiver contraste WCAG de pelo menos 3:1 com o fundo, senão preto). `SayoO3CDevice.layers(for:)` usa as 16 camadas assim: 0 a 7, um retângulo por célula (juntos cobrem a tela, sem precisar limpar); 8 a 15, o texto de cada célula, centralizado. GPU por `IOServiceGetMatchingServices("IOAccelerator")` e a chave "Device Utilization %" de "PerformanceStatistics". A lista do direcional saiu do visor (`showSwitcher` removido). Cada camada mudada é escrita também na tela de repouso (`0x23`), com o mesmo conteúdo, para o Nyan Cat de fábrica não aparecer. O widget `vpn` procura um processo chamado `openvpn` na lista do `sysctl` (`KERN_PROC_ALL`, `p_comm`), que inclui processos de root sem pedir permissão.
    - Troca de janelas por atalho por app (07/11/2026): `DeskCommand.sendsShortcut` passou a incluir `previous-window` e `next-window`, então `apps` aceita esses comandos. Em `CommandController.perform`, se o app escolhido tem atalho para eles, o atalho é enviado (`send`, que traz o app para a frente antes); senão, segue `AppSwitcher.stepWindow` pela Acessibilidade. Usado no VS Code com `window.nativeTabs`, cujas abas de janela não aparecem em `kAXWindowsAttribute`: `ctrl+opt+f18` e `ctrl+opt+f19`, ligados no `keybindings.json` do VS Code a `workbench.action.showPreviousWindowTab` e `workbench.action.showNextWindowTab` (que chamam `selectPreviousTab:` e `selectNextTab:` do AppKit). Alternativa não adotada: apertar pela Acessibilidade os botões da barra de abas nativa (`AXTabGroup`), que dispensaria o atalho no VS Code mas depende da árvore de Acessibilidade de cada app.
    - Sonda do estudo: app à parte (`Sayo Probe.app`, `pro.loureiro.sukkiri-desk.sayo-probe`, assinado com o certificado local), com a permissão de Monitoramento de Entrada, que lê o framebuffer (`0x25`) e envia comandos crus. Fica fora do repositório.
- [ ] **Permissões**: verifica e solicita Acessibilidade, com mensagem clara ao usuário.
- [ ] **Fechar a faixa**: além da saída da área de rastreamento do painel, um monitor global e um local de movimento do mouse (sempre ligados, não só na ocultação automática) comparam a posição com as áreas visíveis do trilho e da faixa, medidas no SwiftUI (`onGeometryChange` em `.global`, guardadas em `BarState.railRect` e `stripRect`) e convertidas para coordenadas de tela. O painel é maior que o trilho e a faixa (sobra área transparente em volta da faixa), e a saída às vezes não chegava. Troca de Space, repouso, tela desligada e sessão inativa (notificações do `NSWorkspace`) também fecham a faixa.
- [ ] **Tamanho do painel**: só `DockPanelController.updateFrame` muda a janela da barra. O `NSHostingView` usa `sizingOptions = [.intrinsicContentSize]`: com o padrão (`.standardBounds`, que inclui os limites mínimo e máximo), o AppKit redimensionava a janela sozinho a cada mudança do conteúdo, mantendo o canto inferior esquerdo, então a barra colada à direita crescia para fora da tela até o `updateFrame` (chamado num `Task`, depois da atualização do SwiftUI) puxá-la de volta; o trilho saía de baixo do mouse, a faixa fechava e reabria, e a barra sacudia (corrigido em 07/11/2026, conferido com um executável de teste: com `.standardBounds` a janela foi de 100 para 300 de largura com a origem parada; com `.intrinsicContentSize` ficou em 100 e o `fittingSize` continuou certo; com `[]` o `fittingSize` vira zero). O conteúdo também fica preso ao canto da borda da tela (`BarView.screenAnchor`, por `.frame(maxWidth: .infinity, maxHeight: .infinity, alignment:)`), para o trilho não sair do lugar no instante entre a mudança do conteúdo e o ajuste da janela.
- [ ] **Interface**: o painel da barra (AppKit) e as views (SwiftUI), usando componentes e padrões visuais nativos do macOS. A barra deve coexistir com o Dock nativo durante a validação do conceito e iniciar, por padrão, no limite esquerdo da tela. Não criar ou adotar uma linguagem visual diferente sem pedido expresso do Bernardo.

### 3. Build, assinatura e instalação
- [x] Comando de build reproduzível pelo terminal. Para compilar e abrir o app (ele não aparece no Dock; mostra um ícone na barra de status enquanto está aberto):

  ```bash
  xcodebuild -project SukkiriDesk.xcodeproj -scheme "SukkiriDesk" -configuration Debug -derivedDataPath .build build
  open "/Applications/SukkiriDesk.app"
  ```

  Para fechar: "Encerrar SukkiriDesk" no menu do botão direito no fundo da barra ou no menu do ícone na barra de status, ou `pkill -x "SukkiriDesk"`. O app se registra para abrir com a sessão (`SMAppService.mainApp`) a partir do caminho de onde foi aberto.
- [x] Assinatura com identidade fixa. No início o build saía assinado ad hoc (`CODE_SIGNING_ALLOWED = NO`), e a permissão de Acessibilidade, usada para minimizar e restaurar janelas, se perdia a cada build. Entre a identidade gratuita do Xcode (Apple ID) e um certificado autoassinado local, o Bernardo escolheu o certificado autoassinado.
  - Identidade: certificado "SukkiriDesk Local Signing" (RSA 2048, 10 anos, uso `codeSigning`), com a chave privada só no keychain de login desta máquina. Não confiável para o sistema (`CSSMERR_TP_NOT_TRUSTED`), ele assina normalmente, mas no macOS 27.0.1 (2026-10-30) a permissão de Acessibilidade voltou a se perder a cada build: o banco do TCC (`/Library/Application Support/com.apple.TCC/TCC.db`, serviço `kTCCServiceAccessibility`) gravou para o app um requisito `cdhash H"…"`, preso ao build em que a permissão foi dada, em vez do requisito designado. O app continua marcado como autorizado em Ajustes do Sistema, mas cada build novo é recusado e o pedido de permissão reaparece. O TCC só usa o requisito designado quando a cadeia do certificado é confiável; por isso o certificado precisa de confiança para assinatura de código no keychain de login (passos abaixo). Confirmado em 2026-10-30: com a confiança, a permissão concedida de novo ficou gravada com o requisito designado, e um build seguinte, com outro CDHash, continuou autorizado, sem o pedido reaparecer.
  - Em 05/11/2026, quando o nome passou a ser escrito junto, o certificado foi recriado como "SukkiriDesk Local Signing" (o anterior, "Sukkiri Desk Local Signing", foi apagado do keychain), com confiança para assinatura de código dada pelo Bernardo e as permissões de Acessibilidade e Monitoramento de Entrada concedidas de novo. No mesmo dia, o produto e o alvo do Xcode passaram de "Sukkiri Desk" para `SukkiriDesk` (o app instalado é `/Applications/SukkiriDesk.app`), e o registro de início com a sessão passou a ser refeito sozinho quando o caminho do app muda (`loginItemPath` em `UserDefaults`).
  - Projeto: `CODE_SIGNING_ALLOWED = YES`, `CODE_SIGN_STYLE = Manual`, `CODE_SIGN_IDENTITY = "SukkiriDesk Local Signing"`. O requisito designado fica `identifier "pro.loureiro.sukkiri-desk" and certificate root = H"<hash do certificado>"`, estável entre builds.
  - Em outra máquina, ou se o certificado se perder, recriar com o mesmo nome (a permissão de Acessibilidade precisa ser concedida de novo, porque o hash muda):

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
- [x] Instalação local: o target tem uma fase de build "Instalar em /Applications", que roda ao fim de todo build, apaga o `SukkiriDesk.app` antigo de `/Applications`, copia o novo com `ditto` e assina a cópia com a mesma identidade (`EXPANDED_CODE_SIGN_IDENTITY`). Para isso a fase precisa de `ENABLE_USER_SCRIPT_SANDBOXING = NO`. Tentou-se antes gerar o app direto em `/Applications` com `DEPLOYMENT_LOCATION`, mas o build falhou com "Cycle inside a single target". O app em execução não é reiniciado pelo build.
- [ ] Início junto com o login (se a especificação pedir).
- [ ] Depois da validação do conceito, avaliar um script para esconder e restaurar o Dock nativo (comandos em `docs/visao.md`, "Limitações conhecidas"). Isso não integra a primeira versão de validação.

### 4. Testes
- [ ] Testes unitários do núcleo (configuração, agrupamento, regras de exibição) com `swift test`.
- [ ] Abstrair o `NSWorkspace` e a Acessibilidade atrás de protocolos, para testar sem o sistema real.
- [ ] Roteiro de teste manual para o que depende do sistema (permissões, foco de janelas, vários monitores, coexistência com o Dock nativo e posição configurável da barra).
- [ ] Roteiro de inspeção visual para confirmar o uso dos componentes e padrões nativos do macOS; toda exceção deve apontar para o pedido expresso que a autorizou.

### 5. Marcos
A definir depois da especificação.

## Commits
Pequenos, separados por contexto, no padrão Conventional Commits.
