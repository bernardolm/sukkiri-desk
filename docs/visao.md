# Visão do projeto: Sukkiri Desk

Sukkiri Desk é um app pessoal para macOS. Ele começa como um dock personalizado e pode ir além dele: a hipótese de produto é ajudar a deixar toda a área de trabalho arrumada. A motivação, o propósito, as referências e a origem do nome estão em [`contexto.md`](contexto.md).

- Nome do repositório: `sukkiri-desk`.
- Domínio usado nos identificadores: `loureiro.pro` (do Bernardo). Uma página do app pode vir a existir num subdomínio dele.
- Sugestão de bundle identifier: `pro.loureiro.sukkiri-desk`. Se adotado em uma versão instalada, convém mantê-lo estável, pois as permissões de Acessibilidade e Gravação de Tela ficam associadas a ele e à assinatura.
- Subtítulo provisório: "um dock pragmático para macOS".

## O que é

O Sukkiri Desk é um app nativo para macOS que complementa o Dock do sistema e organiza a experiência de uso da área de trabalho, feito para uso pessoal. Não será distribuído nem publicado na App Store.

## Princípio de integração, não duplicação

O Sukkiri Desk não pretende substituir ferramentas que já executam muito bem uma função específica. Sempre que fizer sentido, deve **integrar e orquestrar ferramentas existentes**, deixando que cada uma faça aquilo em que já é boa. A integração entre apps é desejável e bem-vinda.

Por exemplo, o usuário poderá abrir um grupo de trabalho — como o grupo de programação — definido em uma configuração. Essa configuração poderá indicar quais apps abrir e como deseja que suas janelas sejam organizadas. O Sukkiri Desk deverá delegar o posicionamento das janelas ao Rectangle, que já oferece essa funcionalidade, em vez de criar um sistema próprio para competir com ele.

Exemplos de ferramentas que podem cumprir papéis complementares:

- **Rectangle** ([site oficial](https://rectangleapp.com/)): posicionamento e redimensionamento de janelas.
- **Hammerspoon** ([site oficial](https://www.hammerspoon.org/)): automação do macOS por scripts, com acesso a aplicativos, janelas, dispositivos de entrada e eventos do sistema.
- **Atalhos (Shortcuts)**: execução de automações disponibilizadas pelo macOS e por apps compatíveis.
- **Keyboard Maestro** ([site oficial](https://www.keyboardmaestro.com/)): automações acionadas por atalhos, eventos e macros.
- **BetterTouchTool** ([site oficial](https://folivora.ai/)): gestos, atalhos e ações personalizadas.

**Prioridade para automações:** quando uma automação nativa do macOS conseguir cumprir o objetivo desejado, ela deve ser preferida. Ferramentas externas são alternativas quando oferecem uma capacidade necessária que a solução nativa não atende adequadamente. Gestos têm baixa prioridade para este usuário e não devem orientar as primeiras etapas de implementação.

Esses são exemplos para avaliar, não dependências obrigatórias nem uma lista fechada. O Sukkiri Desk deve coordenar as ferramentas que o usuário já utiliza quando houver um mecanismo de integração adequado.

A integração deve ser projetada conforme as possibilidades reais oferecidas pelo macOS e por cada app externo; não se deve presumir que exista uma API ou mecanismo de automação adequado antes de investigá-lo.

## Por que existe

O Dock nativo não atende ao meu uso diário:

- **Não agrupa apps por tipo.** Não dá para organizar em grupos como "Dev", "Navegador" ou "Comunicação".
- **É ruim com muitas janelas do mesmo app.** Com várias janelas abertas de VS Code, Chrome, Finder, editor de texto etc., não há uma forma rápida de ver e escolher a janela certa.
- **Não tem widgets úteis.** Não é possível colocar informações e atalhos que me ajudem no dia a dia.
- **Movimentos demais e lentos.** Ampliação, pulos e transições demoradas atrasam o uso em vez de ajudar.

Já testei outros apps de dock e várias configurações. Nenhum chegou ao que eu quero.

## Princípios

- **Movimento rápido e com propósito.** Animações são bem-vindas quando curtas e úteis (dar feedback, orientar o olhar). Nada de efeitos lentos ou só decorativos.
- **Janelas em primeiro lugar.** Chegar à janela certa importa mais que abrir o app.
- **Configuração simples.** No início, um arquivo YAML em `~/.sukkiri/config.yaml` em vez de tela de preferências.
- **Leve e nativo.** Binário compilado, baixo consumo de memória e CPU.
- **UI nativa do macOS.** Usar componentes, design system, estilo e padrões visuais nativos do macOS. Qualquer desvio deve ser pedido expressamente antes de ser adotado.
- **Integração antes de reimplementação.** Preferir coordenar ferramentas existentes que já resolvam bem uma necessidade, em vez de duplicar suas funcionalidades no Sukkiri Desk.

## Hipóteses técnicas a validar

| Item | Sugestão atual |
|---|---|
| Linguagem | Swift |
| Interface | SwiftUI para as telas e AppKit para o controle de janelas e painéis |
| Build | Xcode instalado (compilador e ferramentas); desenvolvimento pelo terminal com ferramentas de linha de comando sempre que possível |
| Distribuição | Só local, com assinatura de desenvolvimento gratuita (sem conta paga da Apple) |
| Sandbox | Desligado, se confirmado que as APIs de Acessibilidade necessárias não funcionam com o sandbox ativo |

### APIs do macOS a investigar

| Necessidade | API |
|---|---|
| Listar apps abertos e reagir a abertura e fechamento | `NSWorkspace` e suas notificações |
| Listar as janelas de cada app | API de Acessibilidade (`AXUIElement`, atributo `kAXWindowsAttribute`) e `CGWindowListCopyWindowInfo` |
| Focar uma janela específica | `AXRaise` mais a ativação do app (`NSRunningApplication.activate`) |
| Miniaturas das janelas | `ScreenCaptureKit` |
| Barra flutuante, sempre visível e sem roubar o foco | `NSPanel` não ativável, em nível de janela flutuante |
| Não aparecer no Dock nem no Cmd+Tab | `LSUIElement = true` no `Info.plist` |
| Widgets | Views SwiftUI próprias dentro da barra |

### Permissões possivelmente necessárias

- **Acessibilidade:** para listar e focar janelas.
- **Gravação de Tela:** só para as miniaturas.

Ponto de atenção a confirmar: o macOS associa essas permissões à assinatura do app. Se a assinatura mudar a cada build, as permissões podem precisar ser concedidas de novo. Caso isso se confirme, usar a mesma identidade de assinatura (certificado de desenvolvimento) pode evitar o problema.

## Limitações conhecidas

1. **O Dock nativo não pode ser eliminado.** O mesmo processo controla Mission Control, Spaces, Cmd+Tab e tela cheia. Durante a validação do conceito, ele permanece visível e o Sukkiri Desk convive com ele em outra posição. Depois da validação, esconder o Dock e usar o Sukkiri Desk no lugar dele pode ser avaliado:
   ```sh
   defaults write com.apple.dock autohide -bool true
   defaults write com.apple.dock autohide-delay -float 1000
   killall Dock
   ```
   Para desfazer:
   ```sh
   defaults delete com.apple.dock autohide-delay
   defaults write com.apple.dock autohide -bool false
   killall Dock
   ```
2. **Widgets do sistema (WidgetKit) não podem ser embutidos** em app de terceiros. Os widgets serão próprios.
3. **Spaces e desktops** só são bem controlados com APIs privadas da Apple, que podem quebrar a cada atualização do macOS. Fica fora do escopo inicial.
4. **Janelas em outros Spaces** podem não aparecer pela API de Acessibilidade, que tende a enxergar só o Space atual (além das minimizadas). É preciso testar e decidir como tratar.

## Convivência com o Dock nativo durante a validação

Enquanto o conceito estiver em validação, o Sukkiri Desk deve conviver com o Dock nativo, sem tentar substituí-lo. Para evitar sobreposição, a barra deve ter posição configurável. O padrão inicial sugerido é o limite esquerdo da tela; outras posições só devem ser usadas quando configuradas pelo usuário.

## Fases

### V1: núcleo proposto
- Barra fixa na tela, com transições rápidas (sem ampliação, pulos ou efeitos lentos), configurável e posicionada por padrão no limite esquerdo da tela.
- Apps fixados e apps abertos, organizados em grupos definidos por mim.
- Indicação de quais apps estão abertos.
- Clique abre o app ou traz o app para frente.
- Grupos e apps fixados definidos em arquivo de configuração.

As definições concretas para a primeira versão compilável estão em [`especificacao.md`](especificacao.md).

### V2: janelas proposta
- Ao clicar (ou passar o mouse, a decidir) em um app, mostrar a lista das janelas abertas com o título.
- Escolher a janela leva o foco direto para ela.
- Depois: miniaturas das janelas.

### V3: widgets proposta
- Widgets próprios dentro da barra. Quais serão ainda está em aberto.

### Would-have: integração com keypads e mini keyboards USB

O app poderá futuramente integrar-se a devices USB como mini keyboards e keypads, permitindo acionar comandos do Sukkiri Desk por seus botões e exibir no próprio device informações de status suportadas por ele. Esse recurso é um **would-have**, não um **must-have**, e não deve bloquear ou atrasar as funcionalidades centrais do app.

- **Dispositivo inicial para teste:** Sayodevice O3C++.
- **Camada de drivers por dispositivo:** prever uma abstração no código que isole as particularidades de cada modelo. Cada driver deverá traduzir os recursos e eventos específicos do device para uma interface comum usada pelo app, respeitando as diferenças de componentes, botões, telas, LEDs e outras funcionalidades que cada modelo realmente oferecer.
- **Comandos e status:** quando suportados pelo modelo e pelo respectivo driver, botões poderão acionar comandos do app e o app poderá atualizar ou exibir estados no dispositivo.
- **Implementação gradual:** primeiro investigar e validar a integração com o Sayodevice O3C++; a arquitetura deve permitir adicionar outros modelos sem espalhar condicionais e particularidades de hardware pelo restante do app.
- **Critério de prioridade:** só avançar nessa integração quando for viável sem comprometer o escopo essencial, a simplicidade e a estabilidade do app.
- **Primeiro passo feito (direcional, potenciômetro e botões):** o O3C++ é configurado no driver da Sayo para enviar teclas (F16 a F19, com e sem Shift), e o app as registra como atalhos globais (seção `controls` do YAML, descrita em `docs/especificacao.md`). Para entrada, essa é a "camada de driver" mais simples: o app só conhece comandos e teclas, e nenhum código depende do modelo. Um driver de verdade (leitura direta pelo `IOHIDManager`) só faria sentido para recursos que teclas não cobrem.
- **Visor (pedido do Bernardo; primeira versão feita em 05/11/2026, descrita em `docs/especificacao.md`):** o O3C++ tem um visor IPS de 0,96" (160 x 80). O desejo é que ele mostre, à escolha: (1) a lista vertical de apps abertos, em loop, sempre com 4 itens e o escolhido na segunda linha, marcado por uma pequena seta à esquerda, como no HUD (o direcional para cima e para baixo anda nela; o potenciômetro troca as abas do app escolhido, esquerda e direita trocam as janelas dele, e os botões têm função por app); (2) uso de CPU, GPU, memória e discos, em porcentagem; (3) hora em 24 h, dia da semana, dia do mês, mês, estação do ano e ano; (4) o texto "sukkiri". Em 05/11/2026 ele pediu também (5) um sinal de microfone mudo, ligado e desligado pelo clique do potenciômetro (o mudo em si já funciona pelo app, ver `docs/especificacao.md`). Diferente dos outros, esse sinal precisa acompanhar o estado real do microfone, que pode mudar fora do dispositivo (Ajustes do Sistema, troca de microfone).
  - Hipótese: escrever no visor exige o protocolo HID proprietário da Sayo (interface de fabricante, página de uso `0xFF00`/`0xFF11`/`0xFF12`, VID `0x8089`, PID `0x0009`, que aparece nesta máquina como "SayoDevice O3C PP"). Não há documentação oficial. O que se sabe vem de engenharia reversa da comunidade: as [notas de khang06 sobre o O3C](https://gist.github.com/khang06/6186543b560548370ce7cc08cad7f710) listam comandos de texto (`0x17`, `0x18`), imagem (`0x20`), telas (`0x21` a `0x23`) e leitura do framebuffer (`0x25`), com o formato da maioria ainda em aberto, e o [o3cview](https://github.com/khang06/o3cview) (MIT) só lê o visor. O [driver web oficial](https://github.com/Sayobot/sayo-device-web-hid) não trata do visor.
  - Revisão das fontes em 05/11/2026, para o sinal de mudo: as notas de khang06 dão o formato do pacote da API v2 (ID de relatório `0x22` na página `0xFF12` ou `0x21` na `0xFF11`, soma de verificação de 16 bits, comandos com tamanho, ID e índice), mas os comandos de escrita no visor (texto, imagem, telas) continuam sem formato conhecido, e nada diz se gravam na flash ou só na RAM. O único comando com formato conhecido (`0x25`) só lê o framebuffer. As camadas de tela listadas (cor, widget, contador, texto ASCII, ícone, imagem) e os widgets (pressão de teclas, uso de CPU, Bongocat, teclas, relógio) não incluem nada ligado a um estado do computador além do uso de CPU (provavelmente pelo comando `0x02`, `SysInfo`, que leva só números). A interface de teclado do O3C++ recebe o relatório de LEDs (Num Lock, Caps Lock, Scroll Lock, Compose e Kana), que o app poderia ligar e desligar por API pública, mas não se conhece camada ou widget que mostre esses LEDs. Conclusão: hoje não há caminho conhecido para o sinal de mudo sem antes descobrir o formato de escrita no visor.
  - Estudo iniciado em 05/11/2026, a pedido do Bernardo. Primeiros achados no O3C++ desta máquina: a interface de fabricante é um único dispositivo HID composto, com os relatórios `0x02` (página `0xFF00`, 63 bytes), `0x21` (`0xFF11`, 63 bytes) e `0x22` (`0xFF12`, 1023 bytes), além de teclado (`0x01`), mouse (`0x03`) e teclas de mídia (`0x04`). Por ter teclado, o macOS marca o dispositivo com `RequiresTCCAuthorization`: abri-lo pelo `IOHIDManager` falha com `kIOReturnNotPermitted` sem a permissão de Monitoramento de Entrada. Ou seja, se o app vier a escrever no visor, vai precisar dessa permissão além da de Acessibilidade. Para o estudo, uma sonda à parte (app próprio, assinado com o certificado local) recebe essa permissão, sem dá-la ao terminal ou ao VS Code. Método: capturar, no Chrome, o tráfego WebHID do driver da Sayo (trecho de JavaScript que envolve `HIDDevice.sendReport` e escuta os relatórios de entrada) enquanto o Bernardo edita o visor, e conferir cada escrita lendo o framebuffer (`0x25`).
  - Leitura do visor confirmada em 05/11/2026: pela sonda, o comando `0x25` no relatório `0x22` (pacote de 1024 bytes, byte 1 = `0x03`, soma de verificação de 16 bits sobre o pacote inteiro, comando com tamanho `0x0008`, ID `0x25`, índice e deslocamento de 32 bits) devolve o framebuffer de 160 x 80 em 16 bits por pixel (RGB565), 1012 bytes por resposta. A imagem lida mostra uma seta e 4 textos ("Docker", "WezTerm", "VPN", "Claude"), um por linha e cada um de uma cor. Os pixels são RGB565 em little-endian: lidos assim, a seta fica branca e os textos ficam ciano, magenta, vermelho e laranja, as mesmas cores que o Bernardo confirmou no visor (em big-endian, os textos sairiam amarelo, verde-água, azul e azul). Isso valida, do macOS, o formato do pacote e a soma de verificação, que servirão também para os comandos de escrita.
  - Tentativa anterior, registrada nos dotfiles do Bernardo (`device/sayo-o3c-pp/README.md`, com o backup `sayo-o3c-pp-backup.sayobak`): ao tentar mudar a cor do LED de cada tecla pelo driver web (https://sayodevice.com, no Chrome), o tráfego foi capturado envolvendo `HIDDevice.prototype.sendReport`. As escritas usam o relatório `0x22` (34) com 1023 bytes; na cor da tecla, o byte 6 era o índice da tecla e os bytes 27 a 29, o RGB. A mudança só se aplicava com "Save", que grava na flash, e o LED nem existe neste modelo. O mesmo README descreve as camadas da tela principal (fundo preto, 4 textos ASCII e o widget de estado das teclas).
  - Escrita no visor confirmada em 05/11/2026, a partir da captura do driver web (sayodevice.com) e de testes pela sonda. Pacote sem o ID de relatório: byte 0 = eco (o driver usa `0x12`, a sonda `0x03`), bytes 1 e 2 = soma de verificação, bytes 3 e 4 = tamanho do comando, byte 5 = comando, byte 6 = índice. As telas são `0x21` (inicial), `0x22` (principal) e `0x23` (repouso), com 16 camadas cada (índice 0 a 15). Ler uma camada: comando de tamanho 4 com a tela e o índice. Escrever: o mesmo formato da resposta (tamanho `0x3c`, tela, índice e 56 bytes de dados); o dispositivo devolve o mesmo pacote. Numa camada de texto ASCII, o byte 0 dos dados é o tipo (`0x04`), os bytes 8 e 9 são X, os bytes 10 e 11 são Y (16 bits, little-endian), os bytes 12 e 13 são a cor em RGB565 little-endian, e o texto, terminado em zero, começa no byte 20. No retângulo de cor (tipo `0x01`), os bytes 4 a 7 são largura e altura, e os demais seguem a mesma posição; na limpeza da tela (tipo `0xFF`), também. Tipo `0x00` é camada vazia. Exemplo da tela principal atual, camada 3: `04 01 00 00 00 01 07 00 2d 00 27 00 00 f8 00 00 00 00 00 00` + "VPN". **A escrita vale na hora e só na RAM:** trocar o texto da camada 3 para "MUTE" mudou o visor imediatamente (conferido pelo framebuffer), sem o comando de salvar; depois que o dispositivo foi reconectado, voltou "VPN", o que está na flash. Gravar na flash é outro comando (`0x0d`), que o driver envia no "Save". Ou seja, o app pode mudar o visor quantas vezes quiser sem desgastar a flash. Na captura, o driver também leu a configuração das teclas pelo comando `0x10`, que não é usado aqui.
  - Fonte (pergunta do Bernardo, 05/11/2026): a camada de texto ASCII só mostrou uma fonte, de 8 x 16 pixels (20 caracteres por linha). Trocar os bytes 1, 5 e 6 dos dados não mudou o desenho, e os bytes 2 e 3 diferentes de zero esconderam a camada (talvez uma condição de exibição). Fonte diferente, ou acentos, só desenhando o texto como imagem: o app renderizaria com as fontes do macOS e enviaria numa camada de imagem (tipo `0x07`) ou pelo comando `0x20`, cujo formato ainda não é conhecido. Próximo passo sugerido: capturar o driver web enviando uma imagem.
  - Formato do arquivo de backup do driver web (`.sayobak`), lido em 05/11/2026: cabeçalho de 64 bytes ("Sayo Device Backup File 1.0" e zeros), um byte `0x09` e registros [comando][índice][tamanho de 32 bits][dados], com os mesmos comandos do protocolo HID: `0x03` (opções), `0x10` (11 teclas), `0x11` (luzes), `0x12`, `0x16`, `0x17`, `0x19`, `0x1a` (scripts), `0x1c`, `0x1d`, `0x20` (imagens, 245760 bytes) e `0x21` a `0x23` (telas). Não há soma de verificação. Numa tecla (`0x10`, 56 bytes), os bytes 0 a 15 são ajustes físicos, os bytes 16 a 23 a função principal (modo, três zeros, modificadores e tecla HID; modo 0 = tecla simples, 1 = com modificadores, 3 = mídia) e os bytes 24 a 31 uma segunda função. Os 11 controles do O3C++: 4 teclas (índices 0 a 3, de fábrica Z, X, C, V), direcional (4 cima, 5 esquerda, 6 direita, 7 baixo, pelas setas de fábrica) e potenciômetro (8 direita, 9 esquerda, 10 apertar; a fábrica deixa o 8 com abaixar o volume, mas na prática o 8 é o giro para a direita, conferido pelo Bernardo).
  - Luzes (05/11/2026): o comando `0x11` tem uma entrada por tecla (4), com os mesmos 16 bytes de ajuste físico da tecla e, a partir do byte 16 dos dados, o efeito. Byte 16: modo nos 4 bits baixos (0 Static, 1 Indicator, 2 Breathing, 3 Breathing Once, 4 Wave, 6 Switch, 7 Switch Once, 8 Blink, 9 Blink Once, 14 Fade Out, 15 Fade In, nomes do código do sayodevice.com) e, nos bits 4 e 5, o modo de cor (cor fixa, tabela em loop, tabela aleatória, cor aleatória); o byte 17 varia com o modo (velocidade, gatilho ou, no Indicator, a fonte); os bytes 18 e 19 parecem os tempos aceso e apagado; os bytes 20 a 22 são a cor RGB. Não há brilho por tecla: o brilho é o próprio valor RGB (o Breathing só varia esses valores). A escrita vale na hora, sem salvar, **mas só com o byte de eco `0x12`** (o do driver web): com `0x03`, o do o3cview, o dispositivo aceitava e devolvia as luzes novas, mas os LEDs não mudavam (tela e teclas mudam com qualquer um). O comando `0x26` (48 bytes) parece guardar ajustes gerais das luzes (o driver alternou o byte 3 dele); mudar os bytes 0 e 2 não mudou o brilho. Não foram achados manual ou documentação oficial das luzes.
  - Fábrica: durante o estudo, em 05/11/2026, o dispositivo foi restaurado de fábrica pelo Bernardo (não por um comando do app). Na flash ficaram as camadas de fábrica, cuja tela principal pede a calibração das teclas ("Please calibrate the keys. Press and hold the knob to open the menu", em chinês, japonês e inglês), e as teclas perderam a configuração (F16 a F20).
  - Riscos: os comandos conhecidos parecem gravar a configuração do dispositivo (camadas de tela), possivelmente na memória flash; atualizar o visor a cada segundo pode desgastá-la. Um comando errado pode desconfigurar o dispositivo. O protocolo pode mudar com o firmware.
  - Estudo sugerido, antes de qualquer código: capturar o tráfego WebHID do driver da Sayo no Chrome ao editar textos e imagens do visor; descobrir se há escrita só em RAM (pré-visualização) ou se toda escrita vai para a flash; testar, no O3C++, se dá para mandar uma imagem de 160 x 80 gerada pelo app. Só depois decidir entre desenhar o visor inteiro pelo app ou usar os widgets e camadas do próprio dispositivo.
  - No primeiro pedido, os 4 botões direcionais escolheriam o modo do visor. Depois o Bernardo passou o direcional para a lista de apps (cima e baixo) e para as janelas (esquerda e direita), então falta decidir como trocar o modo do visor (por exemplo, com uma combinação de teclas). O clique do potenciômetro chegou a ser cogitado para isso, mas em 05/11/2026 passou a ligar e desligar o mudo do microfone. Isso só vale a pena depois que o estudo confirmar que o app consegue escrever no visor.

## Futuro (sem compromisso)

- Tela de preferências.
- Integração com Spaces, se valer o risco das APIs privadas.

## Em aberto para versões posteriores

- Lista de janelas: abre com clique, com hover ou com os dois?
- Formato da lista de janelas: só títulos, títulos com miniatura ou grade de miniaturas?
- Quais widgets entram na V3?
- Atalhos de teclado: quais são necessários? Os primeiros, para o SayoDevice O3C++, estão na seção `controls` do YAML.
- Comportamento com mais de um monitor.
- O app inicia junto com o login?
