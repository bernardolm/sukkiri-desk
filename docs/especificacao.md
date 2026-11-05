# Especificação: v0.0.1

Esta é a primeira versão compilável e testável localmente do Sukkiri Desk. As definições abaixo delimitam a validação inicial do conceito; novas alternativas continuam sendo hipóteses até serem pedidas e registradas nos documentos do projeto.

## Objetivo

Disponibilizar uma barra vertical nativa do macOS para abrir e ativar apps agrupados. Ela deve coexistir com o Dock nativo durante esta validação.

## Escopo

- Versão: `0.0.1`.
- Uma barra em um `NSPanel` não ativável, no limite esquerdo do monitor principal por padrão, a 4 pontos da borda (configurável).
- Altura limitada ao conteúdo necessário; não ocupa a altura inteira da tela.
- A barra é um trilho fino com o ícone de cada grupo (SF Symbol definido no YAML). O ícone do grupo tem cerca de 50% do tamanho do ícone do app (área de 18 pt contra 34 pt, símbolo em 11 pt contra ícone de 28 pt), para dar mais atenção aos apps. A primeira tentativa, com cerca de 70% (área de 24 pt, símbolo em 15 pt), não reduziu o suficiente. O nome do grupo aparece no topo da faixa do grupo aberto, acima dos apps (ícone e nome do grupo, em destaque discreto). Ele chegou a ir para baixo dos apps, mas não ficou bom e voltou para o topo. Antes ele aparecia num rótulo flutuante ao passar o mouse no ícone do grupo, mas esse rótulo caía em cima da faixa, que agora abre ao passar o mouse. No futuro, exibir os nomes poderá ser configurável.
- Os apps também aparecem só como ícone. No trilho, passar o mouse sobre o ícone de um app aberto não mostra rótulo flutuante (ele existia e foi tirado a pedido do Bernardo, porque caía em cima da faixa do grupo, que abre ao passar o mouse e já mostra o nome de cada app).
- O Sukkiri Desk não aparece no Dock nativo nem no Cmd+Tab: roda como agente (`LSUIElement = true`). No começo já era assim; depois o Bernardo pediu para ele aparecer no Dock, e mais tarde pediu para tirar de novo, porque o ícone ocupava espaço desnecessário lá.
- Enquanto está aberto, o app mostra um ícone na barra de status (SF Symbol `tray.full`, provisório até existir um logo oficial), para indicar que está ativo. Clicar nele abre um menu com "Encerrar Sukkiri Desk" (⌘Q).
- Clicar com o botão direito no fundo da barra (fora dos ícones) abre um menu nativo com "Encerrar Sukkiri Desk" (⌘Q), que fecha o app. Também dá para encerrar pelo ícone na barra de status.
- A largura do trilho é configurável (`width` no YAML, de 24 a 120 pontos; padrão 40, mais fina que a versão anterior, que tinha cerca de 50). Os ícones se ajustam a ela: o ícone do app ocupa o espaço que sobra dentro do trilho (4 pontos de cada lado) e do contorno do grupo (2 pontos de cada lado), e o ícone do grupo tem cerca de metade desse tamanho. Os tamanhos fixos anteriores (área de 34 pt para o app e 18 pt para o grupo) deixaram de valer. Quando a barra está colada (margem 0) na borda em que fica o Dock, ao lado dele, a barra se alinha à placa de vidro do Dock: tem a mesma espessura dela e fica à mesma distância da borda da tela, no lugar de `width` e de `margin`. Mais grossa, ela cobriria a beirada das janelas que ocupam a área útil inteira. A placa não é exposta por API pública; as folgas dela dentro da faixa que o Dock tira da área útil foram medidas no macOS 27 (5 pontos até a borda da tela e 1 até as janelas; com a faixa de 36 pontos, a placa tem 30). Antes, a barra usava a faixa inteira (36 pontos) e ficava mais alta que a placa. A espessura acompanha o Dock quando ele muda de tamanho ou de lado; com o Dock escondido sozinho, ou com a barra fora da borda dele, volta a valer `width`.
- Os ícones dos apps abertos, no trilho, não mudam de tamanho ao passar o mouse. Antes eles cresciam: primeiro 5 vezes numa janela à parte, com animação; depois dentro da barra até o tamanho dos ícones da faixa, sem animação. O Bernardo preferiu trocar isso por abrir a faixa do grupo, que ficou melhor.
- Os ícones da faixa do grupo aberto têm 4 vezes o tamanho do ícone do trilho (112 pontos com `width: 40`; antes eram 3 vezes), com 8 pontos entre eles. Na faixa, o nome de cada app fica escrito logo abaixo do ícone (12 pontos, até duas linhas, centralizado), e por isso o rótulo flutuante com o nome não aparece para os apps da faixa. Ao passar o mouse sobre o ícone de um app da faixa, só esse ícone ganha um fundo branco translúcido (45% de opacidade, cantos arredondados), na hora e sem animação; o fundo não cobre o nome. Antes o fundo cobria o ícone e o nome juntos.
- A faixa do grupo aberto mostra também os apps abertos do grupo: eles vêm primeiro, agrupados no início da faixa (à esquerda, com a barra na lateral) sobre o mesmo tom de cor do contorno do grupo no trilho, e depois vêm os apps fechados. Antes a faixa mostrava só os fechados.
- O rótulo é uma janela própria com material Liquid Glass, porque o tooltip padrão do macOS (`.help`) não aparece enquanto outro app está ativo, e a barra nunca fica ativa.
- No YAML, cada app é só o bundle identifier, um por item da lista `apps` (ex.: `- com.github.GitHubClient`). O nome é o que o Finder mostra para o app instalado (`FileManager.displayName`), porque o `CFBundleName` às vezes é curto demais (o do Visual Studio Code é só "Code"). Se o app não estiver instalado, aparece o bundle identifier. O formato antigo, com `app:` e `bundle:`, continua aceito.
- Clicar no ícone de um grupo abre, ao lado do trilho e na direção perpendicular a ele, uma faixa com os apps do grupo que ainda estão fechados. Passar o mouse em qualquer lugar do contorno do grupo (o ícone do grupo ou os apps abertos dele) também abre a faixa, na hora e sem animação; passar para outro grupo troca a faixa. Clicar no ícone do grupo que já está aberto fecha a faixa. A distância entre o trilho e a faixa é configurável (`gap` no YAML, de 0 a 40 pontos; padrão 0, encostada). Com o vão fixo de 6 pontos que havia antes, a área transparente entre eles contava como fora da barra, e um movimento lento do ícone do grupo até a faixa a fechava; por isso o vão agora tem um fundo quase invisível (1% de opacidade) que segura o mouse. Ela também se fecha, na hora, quando o mouse sai da barra (do trilho e da faixa), exceto com o botão do mouse pressionado (arrastando a barra ou um app) ou com um menu do botão direito aberto; e quando o foco sai da barra. Com a barra na lateral, essa faixa é horizontal.
- Todo app aberto aparece no trilho, logo abaixo do ícone do seu grupo, não importa se foi aberto pelo Sukkiri Desk ou de outro jeito. Ao abrir um app pela faixa, ele também passa a aparecer no trilho e, na faixa, vai para o grupo de apps abertos.
- O ícone de um grupo e os apps abertos dele ficam sobre um mesmo fundo arredondado (contorno do grupo), para deixar claro a qual grupo cada app aberto pertence. O contorno tem um tom leve da cor do grupo (22% de opacidade sobre o fundo neutro), para ajudar a perceber os diferentes grupos na barra. A cor é uma cor de sistema do macOS, escolhida pela chave `color` do grupo no YAML; sem ela, cada grupo pega a próxima cor da lista (azul, laranja, verde, roxo, rosa, verde-azulado, amarelo, índigo, menta, marrom, vermelho, ciano). Os grupos ficam a 10 pontos um do outro, e o contorno tem 3 pontos de folga interna.
- Só aparecem os apps definidos no YAML. Apps abertos que não estão em nenhum grupo não aparecem na barra. Uma versão anterior os mostrava num grupo extra, "Em execução"; o Bernardo pediu para retirá-lo.
- Grupos sem nenhum app no YAML não aparecem no trilho.
- Ordem dos grupos no trilho: primeiro os que têm algum app aberto, depois os que não têm nenhum; em cada parte, pelo nome do grupo em ordem alfabética. A ordem muda na hora quando um app abre ou fecha. Antes os grupos seguiam a ordem do YAML.
- Clicar em um app fechado o abre. Clicar em um app aberto o traz para o primeiro plano com todas as janelas, como no Dock nativo, e reabre uma janela se ele estiver sem nenhuma.
- Se todas as janelas do app aberto estiverem minimizadas, o clique as restaura e traz o app para frente. Clicar de novo no ícone do app que já está na frente minimiza as janelas dele (alternância abrir/minimizar).
- Minimizar e restaurar janelas de outro app usa a API pública de Acessibilidade (`AXUIElement`, atributo `kAXMinimizedAttribute`) e exige a permissão de Acessibilidade, pedida pelo sistema no primeiro clique que precisar dela. Sem a permissão, o clique no app que está na frente o oculta (como Cmd+H), e o clique num app minimizado depende do próprio app restaurar a janela ao ser reaberto.
- O macOS associa a permissão de Acessibilidade à assinatura do app. No começo o build era assinado ad hoc, e cada novo build perdia a permissão. Agora o app é assinado com um certificado autoassinado local, a permissão é concedida uma vez e continua valendo entre builds (detalhes em `plans/PLAN-001.md`).
- Visual: material Liquid Glass nativo (`glassEffect` do SwiftUI), com translucidez, como o Dock do macOS. O trilho e a faixa usam a variante `.clear` com um tom leve (30%) da cor de fundo de janela do sistema. Com a variante `.regular`, usada no início, o vidro ficava quase opaco, e o Bernardo achou que o efeito tinha sumido; com a `.clear` pura, que veio em seguida, o vidro sumia sobre o fundo. Nos dois casos ele pediu o efeito de vidro aparecendo levemente. O rótulo ao passar o mouse continua com `.regular`, para manter o texto legível. A sombra da janela (`hasShadow`) foi usada no início, mas desenhava um contorno ruim em volta do trilho e da faixa e foi retirada; a profundidade fica só por conta do Liquid Glass.
- Comportamento padrão `autohide`: a barra fica oculta e aparece quando o mouse encosta na borda da tela, sumindo de novo logo depois que o mouse sai dela. Assim ela não esconde as janelas que estão por trás. Alternativas configuráveis: `floating` (sempre por cima) e `normal` (no nível das janelas comuns, atrás delas). Se a chave `behavior` não existir (ou estiver comentada) no YAML, vale `floating`, a barra sempre visível; antes o padrão nesse caso era `autohide`, o que fazia a barra continuar se escondendo com a chave comentada. O `config.yaml` distribuído continua trazendo `behavior: autohide` explícito.
- Um app troca de grupo quando seu ícone é arrastado (do trilho ou da faixa) e solto sobre o ícone ou o contorno do grupo de destino. Durante o arraste, o grupo sob o mouse ganha destaque na cor de realce do sistema. O app vai para o fim da lista do novo grupo, e a mudança é gravada na hora no YAML, alterando só a linha do app e preservando o resto do arquivo. Grupos sem apps não aparecem e, por isso, não recebem apps arrastados; se o último app sair de um grupo, o grupo some da barra. Com o botão do mouse pressionado, a ocultação automática fica suspensa.
- Clicar com o botão direito no ícone de um app abre um menu nativo com "Mover para", que lista todos os grupos do YAML (com ícone e nome), inclusive os vazios que não aparecem na barra, menos o grupo atual do app. Ao escolher um grupo, o app passa a ser exibido nele, e a mudança é gravada no YAML do mesmo jeito que no arraste. É assim que um app chega a um grupo que não está sendo exibido.
- A faixa horizontal aberta se fecha em qualquer perda de foco da barra: mouse fora do trilho e da faixa, clique fora deles (em qualquer app ou na mesa), outro app ativado sem ser pela barra (Cmd+Tab, Dock, clique numa janela), um atalho global da seção `controls` (potenciômetro ou botões do SayoDevice), troca de Space, tela desligada, repouso ou sessão bloqueada. Abrir ou ativar um app pela própria faixa, com o mouse ainda sobre ela, não a fecha, para dar para abrir vários apps do grupo em sequência. Antes, a perda de foco se limitava ao clique fora e à ativação de outro app; o Bernardo pediu que qualquer perda de foco fechasse a faixa.
- O "mouse fora" considera só as áreas visíveis do trilho e da faixa (com o vão do `gap`), e é conferido a cada movimento do mouse, além da saída da área de rastreamento da barra. Antes valia só essa saída, e às vezes a faixa ficava aberta com o mouse já fora dela: a saída não chegava ou chegava com o botão pressionado, e a área transparente do painel em volta da faixa contava como "dentro". Era preciso voltar ao contorno do grupo e sair de novo para ela fechar.
- Se o app estiver aberto, o mesmo menu termina, depois de um separador, com "Encerrar <nome do app>", que encerra o app como o "Encerrar" do Dock (o app pode perguntar sobre documentos não salvos). Para apps fechados, essa opção não aparece.
- O mesmo menu tem "Remover da barra", abaixo de um separador. O app sai da barra na hora, e a linha dele é apagada do YAML, sem confirmação; para trazê-lo de volta, basta adicionar o bundle identifier ao YAML de novo. Se o grupo ficar sem apps, ele deixa de aparecer.
- O ícone de app, o arraste de troca de grupo, o menu do botão direito e o arraste da barra são feitos em AppKit (views que aceitam o primeiro clique), porque o painel nunca fica ativo e, nele, os gestos de arraste do SwiftUI (`.draggable`) e o arraste pelo fundo da janela não respondiam. Os destinos de soltura continuam em SwiftUI (`dropDestination`).
- A barra pode ser arrastada com o mouse pelas áreas sem ícone. Ao soltar, se a barra ainda estiver a até 24 pontos da borda em que estava, ela continua nessa borda, só mudando a distância e o deslocamento ao longo dela; assim dá para levá-la a um canto (por exemplo, a barra vertical da esquerda até embaixo, ou a horizontal de baixo até a esquerda) sem que ela vire. Para trocar de borda, afaste a barra mais que isso da borda atual. Fora desse caso, ela encosta na borda para onde o mouse foi empurrado (o mouse chegou à borda da área útil ou passou dela, entrando no menu ou no Dock) ou, se o mouse não foi empurrado contra nenhuma borda, na borda mais próxima da janela; a nova posição (`position`, `margin` e `offset`) é gravada automaticamente no YAML. Antes, valia só a borda mais próxima da janela: como o sistema não deixa a janela passar do menu nem do Dock, a barra vertical encostada na lateral, arrastada para cima ou para baixo, parava rente à área útil, empatava com a lateral e voltava a ela, sem conseguir ficar na horizontal.
- A configuração fica em `~/.sukkiri/config.yaml` e define grupos, ícones dos grupos, apps, posição, margem, deslocamento e comportamento da barra, além dos atalhos globais (`controls`). Tudo que se tornar configurável nesta fase vai para esse arquivo.
- O app recarrega a configuração sozinho sempre que o `~/.sukkiri/config.yaml` muda fora dele (editado e salvo em qualquer editor): a barra é recriada com as novas definições, cerca de 0,15 s depois de salvar, tempo para juntar as várias notificações de um mesmo salvamento. As gravações feitas pelo próprio app (arrastar a barra, trocar app de grupo, remover app) não disparam o recarregamento. Se o YAML salvo estiver inválido, a barra continua como estava, e o erro vai para o log do sistema.
- A configuração inicial usa os apps encontrados no Dock nativo desta máquina.
- Registrar o app para iniciar com a sessão do macOS.
- Toda a interface usa componentes, materiais e padrões visuais nativos do macOS.

### Controle por atalhos globais (SayoDevice O3C++)

Pedido do Bernardo para controlar apps, janelas e abas pelo SayoDevice O3C++. O app não fala com o dispositivo: o O3C++ é configurado no driver dele ([sayodevice.com](https://sayodevice.com)) para enviar teclas, e o Sukkiri Desk registra essas teclas como atalhos globais. Assim, qualquer teclado ou keypad que envie as mesmas teclas serve.

- A seção `controls` do YAML liga teclas a comandos. Padrão: direcional para cima `previous-app: shift+f16` e para baixo `next-app: shift+f17`; para a esquerda `previous-window: shift+f18` e para a direita `next-window: shift+f19`; potenciômetro para a esquerda `previous-tab: f16` e para a direita `next-tab: f17`; as 4 teclas, da esquerda para a direita, `button-1: f18`, `button-2: f19`, `button-3: shift+f20` e `button-4: ctrl+f20`; apertar o potenciômetro `mute-microphone: f20`. No começo havia só `button-1` e `button-2`; `button-3` e `button-4` entraram em 05/11/2026, quando o Bernardo pediu que as 4 teclas do O3C++ virassem botões do Sukkiri. F13 a F15 foram evitadas porque o macOS pode usá-las para o brilho da tela, e as setas com modificadores, porque o Rectangle as usa.
- Teclas aceitas: `f1` a `f20`, letras, números, `tab`, `space`, `return`, `esc`, `delete`, setas (`left`, `right`, `up`, `down`), `pageup`, `pagedown`, `home`, `end` e os símbolos `[`, `]`, `-`, `=`, `,`, `.`, `/`, `;`, `'`, `` ` `` e `\`, com modificadores opcionais separados por `+` (`cmd`, `ctrl`, `opt`, `shift`), ex.: `ctrl+opt+k`. Tecla desconhecida torna o YAML inválido. A tecla registrada é consumida: não chega ao app em uso. Se outro app já usar o atalho, ele não é registrado e o erro vai para o log do sistema.
- **Lista de apps (direcional para cima e para baixo):** mostra os apps abertos que têm alguma janela comum, do usado mais recentemente para o mais antigo, como o Cmd+Tab: primeiro o app da frente, depois os que têm janela na tela, na ordem de empilhamento, e por fim os que só têm janelas minimizadas, ocultas ou em outros Spaces, na ordem em que foram ativados. O próprio Sukkiri Desk e apps sem ícone no Dock ficam de fora. O primeiro uso monta a lista com o app da frente na posição 0 e já anda um item (para baixo, o app usado antes; para cima, o último da lista). A lista fica congelada enquanto está na tela. Andar na lista não traz o app para a frente.
- **App escolhido:** com a lista na tela, os outros comandos agem no app marcado e o trazem para a frente (reexibindo-o e restaurando uma janela se todas estiverem minimizadas), e a lista some. Sem a lista na tela, agem no app da frente. Se a lista ficar 3 s sem uso, ela some sem trazer nenhum app.
- **Janelas (direcional para a esquerda e para a direita):** passam pelas janelas comuns do app escolhido, da frente para trás e com as minimizadas no fim, trazendo cada uma para a frente na hora (desminimizada, se preciso). Vindo de outro app, o primeiro toque só traz a janela da frente dele. A lista de janelas fica congelada enquanto os toques se seguem e é refeita depois de 1 s parado, com a janela atual em primeiro.
- **Abas (potenciômetro):** cada passo envia ao app escolhido a troca de aba: `ctrl+shift+tab` para a esquerda e `ctrl+tab` para a direita, que valem para navegadores, terminais e Finder. Um app pode usar outras teclas, definidas em `apps` (`previous-tab` e `next-tab`).
- **Botões por app:** em `apps`, cada bundle identifier pode definir o atalho que `button-1` a `button-4` enviam a ele (ex.: no Chrome, `cmd+t` para nova aba e `cmd+w` para fechar a aba). O config inicial traz esse exemplo comentado. Sem atalho para o app escolhido, `button-1` e `button-2` exibem e escondem, em alternância, o app de `toggle-app` (WezTerm no primeiro, Chrome no segundo): com o app fechado, abre; em segundo plano ou oculto, traz para frente com todas as janelas (reabrindo uma janela se não houver nenhuma), como o clique no Dock; já na frente, oculta, como o Cmd+H. O Bernardo escolheu o WezTerm como terminal.
- **Mudo do microfone (apertar o potenciômetro):** cada toque liga ou desliga o mudo do microfone padrão do sistema (o de Ajustes do Sistema > Som > Entrada no momento do toque), sem depender do app escolhido. O mudo fica no próprio dispositivo de áudio, então vale para qualquer app que use o microfone e aparece também nos Ajustes do Sistema. Se o microfone não aceitar mudo, o volume de entrada vai a zero e, ao sair do mudo, volta ao de antes. Trocar de microfone não leva o mudo junto: o novo microfone padrão começa sem mudo. O mudo aparece no visor do O3C++ (ver "Visor do SayoDevice O3C++"). No driver da Sayo, o clique do potenciômetro precisa enviar F20.
- O atalho só é enviado depois que o app escolhido está na frente (espera de até 0,5 s), para cair na janela certa. O envio usa eventos de teclado do Quartz direcionados ao processo do app.
- **HUD da lista:** painel com material Liquid Glass no centro da tela em que está o mouse, com até 4 apps vizinhos em loop (ícone, nome e, abaixo, o número de janelas e "Oculto" quando for o caso). O app escolhido fica sempre na segunda linha, com uma pequena seta à esquerda e fundo na cor de realce do sistema. Com menos de 4 apps, a lista não repete nenhum. É o mesmo formato pedido para o visor do dispositivo.
- Tudo usa APIs públicas: Acessibilidade (janelas, minimizar, trazer para frente), `CGWindowListCopyWindowInfo` (ordem de empilhamento), eventos de teclado do Quartz (envio de atalhos), que também exigem a permissão de Acessibilidade, e CoreAudio (mudo do microfone), que não exige permissão. Sem a de Acessibilidade, só a alternância de apps dos botões e o mudo do microfone funcionam, e o pedido de permissão é mostrado.
- Histórico: a primeira versão (21/10/2026) usava o potenciômetro como um Alt+Tab que passava por todas as janelas de todos os apps, da usada mais recentemente para a mais antiga, com o HUD listando janelas e a janela escolhida vindo para a frente 1 s depois de o giro parar (antes disso, as janelas visíveis vinham para a frente a cada passo), e os botões só alternavam WezTerm e Chrome. Em 22/10/2026 o Bernardo mudou de ideia: a lista passou a ser de apps, no direcional para cima e para baixo; o potenciômetro passou a trocar abas; esquerda e direita, janelas do app; e os botões, a ter função por app. Até 05/11/2026, apertar o potenciômetro enviava, pelo driver da Sayo, a tecla de mudo do sistema, que silenciava o alto-falante; nessa data o Bernardo pediu que o clique passasse a ligar e desligar o mudo do microfone.
### Configuração das teclas do SayoDevice O3C++

Sempre que encontra o O3C++, o Sukkiri configura as 11 teclas dele com os atalhos da seção `controls`, só na memória temporária do dispositivo, sem gravar nada na flash (pedido do Bernardo em 05/11/2026: "vamos sempre configurar o sayo para o sukkiri usando a memória temporária"). Não é preciso configurar nada no driver web. Ao recarregar o YAML, as teclas são reconfiguradas. Com o Sukkiri fechado ou o dispositivo reconectado sem o app, ele volta ao que está gravado nele.

| Controle | Comando | Tecla padrão |
|---|---|---|
| Tecla 1 | `button-1` | F18 |
| Tecla 2 | `button-2` | F19 |
| Tecla 3 | `button-3` | Shift+F20 |
| Tecla 4 | `button-4` | Ctrl+F20 |
| Direcional para cima | `previous-app` | Shift+F16 |
| Direcional para baixo | `next-app` | Shift+F17 |
| Direcional para a esquerda | `previous-window` | Shift+F18 |
| Direcional para a direita | `next-window` | Shift+F19 |
| Potenciômetro para a esquerda | `previous-tab` | F16 |
| Potenciômetro para a direita | `next-tab` | F17 |
| Apertar o potenciômetro | `mute-microphone` | F20 |

Um comando sem tecla no YAML deixa o controle sem função. A posição física de cada controle foi deduzida da configuração de fábrica (teclas Z, X, C e V; direcional pelas setas; potenciômetro pelo volume). Conferido pelo Bernardo: a tecla 1 mostra e esconde o WezTerm.

Histórico: primeiro o repositório trouxe um backup (`.sayobak`) para restaurar no driver web, que gravava as teclas na flash (e, numa primeira versão, trocava a tela principal por "sukkiri" em cinza, o que o Bernardo recusou). Quando o teste mostrou que as teclas também aceitam escrita só na memória temporária, o backup foi retirado.

### Visor do SayoDevice O3C++

Pedido do Bernardo: o visor do O3C++ passa a servir só ao Sukkiri, mostrando o que está ativo ou não. Ele liberou redesenhar o visor inteiro (o que havia nele era só um teste). O protocolo foi descoberto por engenharia reversa (ver `docs/visao.md`).

- Enquanto o app está aberto e o O3C++ conectado, o visor (160 x 80) mostra, de cima para baixo: o nome do app da frente (branco); o uso de CPU e de memória em porcentagem (cinza, atualizado a cada 2 s; a memória conta como o "Memória usada" do Monitor de Atividade); uma linha vazia; e o microfone: "MIC ON" em verde, ou "MIC MUDO" em branco sobre uma faixa vermelha, ou "SEM MIC" em cinza sem microfone.
- Com a lista do direcional na tela, as três primeiras linhas mostram o app anterior, o escolhido (com "> " e em amarelo) e o próximo, os mesmos do HUD; a linha do microfone continua. Quando a lista some, voltam o app da frente e o uso do sistema.
- O estado do microfone acompanha o sistema, não só o potenciômetro: mudo ligado ou desligado em qualquer app ou nos Ajustes do Sistema, ou troca do microfone padrão, aparecem no visor.
- O texto usa a fonte do próprio dispositivo (8 x 16 pixels, 20 caracteres por linha, só ASCII): acentos são removidos e o que passa de 20 caracteres é cortado. O Bernardo perguntou se dá para trocar a fonte; o dispositivo não mostrou outra, e isso depende de enviar imagens (ver `docs/visao.md`).
- O app só escreve na memória temporária do dispositivo, nunca na flash (escolha do Bernardo). Ao encerrar, o app só para de falar com o dispositivo: o visor fica com a última tela do Sukkiri até o dispositivo ser desconectado, quando volta ao que está gravado na flash. O app redesenha o visor quando o dispositivo é conectado de novo. Histórico: a primeira versão guardava a tela do dispositivo ao conectar e a devolvia ao encerrar (com uma cópia no Mac para o caso de o app ser fechado à força); em 05/11/2026 o Bernardo pediu para tirar isso: "quando fechar só para de falar com o sayo e acabou".
- Falar com o visor exige a permissão de Monitoramento de Entrada (a interface do fabricante também se declara teclado). Sem ela, o app pede a permissão, se houver um O3C++ conectado, e o visor fica como está.

### Limitação conhecida

O macOS não oferece API pública para um app reservar uma faixa da tela como o Dock faz, então as janelas não se afastam da barra. A ocultação automática é a resposta adotada para a barra não atrapalhar o que está por trás dela.

## Fora do escopo

- Lista ou miniaturas de janelas na barra. A lista de janelas existe só no HUD do giro de janelas.
- Widgets.
- Atalhos de teclado além dos da seção `controls`. No começo, nenhum atalho fazia parte desta versão; os atalhos globais entraram a pedido do Bernardo, para o SayoDevice O3C++.
- No visor do SayoDevice O3C++: data e hora, troca de modos e qualquer gravação na flash do dispositivo.
- Barra em todos os monitores.
- Substituição ou ocultação automática do Dock nativo.
- Estilo visual próprio, bibliotecas de UI ou recursos visuais não nativos.

## Configuração inicial

O arquivo `config.yaml` é distribuído com estes grupos. O usuário pode alterá-lo depois para adicionar, remover ou reorganizar apps.

| Grupo | Apps iniciais |
|---|---|
| `dev` | Visual Studio Code, GitHub Desktop |
| `work` | Linear, WorkAdventure |
| `db` | DBeaver, Redis Insight, DataGrip, DbGate Premium, tabularis, TablePlus, heidisql, Beekeeper Studio, SaturnSQL, pgAdmin 4, TablePro |
| `cli` | WezTerm, Terminal, iTerm2, cmux, Ghostty, kitty, yaw |
| `internet` | Google Chrome, Google Chat, WhatsApp, Cloudflare WARP |
| `agent` | Claude, ChatGPT, OpenCode, Qwen, Perplexity, Zed, Agent Orchestrator, Gemini |
| `llm` | Ollama, Chatbox, Jan |
| `knowledge` | SiYuan, Obsidian, Notion |
| `fun` | Spotify, Fender Studio |
| `tools` | Sublime Text, Docker, 1Password, Krita |

Os apps são identificados pelo bundle identifier do macOS. Se um app configurado não estiver instalado, ele continua no grupo, mas aparece indisponível.

## Critérios de aceite

1. O projeto compila com `xcodebuild` e gera `Sukkiri Desk.app` versão `0.0.1`.
2. Ao encostar o mouse na borda esquerda do monitor principal, a barra aparece sem ocultar ou mover o Dock nativo, e some quando o mouse sai dela.
3. Os grupos do `config.yaml` aparecem como ícones no trilho; os apps fechados aparecem na faixa do grupo e os abertos, no trilho, abaixo do ícone do grupo.
4. Clicar em um item abre ou ativa o app correspondente.
5. A indicação de app em execução muda quando o estado dos apps muda.
6. A barra pode ter a posição alterada no YAML ou arrastando-a com o mouse; ao arrastar, a nova posição é gravada no YAML.
7. A interface usa somente controles e aparência nativos do macOS.
8. O app solicita registro para iniciar com a sessão e informa o resultado sem bloquear o uso da barra.
9. Com o O3C++ configurado como em `controls`, o direcional para cima e para baixo mostra o HUD com os apps abertos e o escolhido na segunda linha, sem trazê-lo para a frente; girar o potenciômetro traz o app escolhido e troca a aba dele.
10. Esquerda e direita do direcional passam pelas janelas do app escolhido.
11. Cada botão envia o atalho definido para o app escolhido em `apps`; sem atalho, abre, traz para frente ou oculta o WezTerm e o Chrome, em alternância.
12. Com a faixa de um grupo aberta, levar o mouse para fora do trilho e da faixa (inclusive para a área vazia ao lado da faixa) a fecha na hora.
13. Com o clique do potenciômetro configurado para enviar F20, apertá-lo põe o microfone padrão no mudo e apertá-lo de novo tira, sem mudar o volume do alto-falante.
14. Com o O3C++ conectado e a permissão de Monitoramento de Entrada, o visor mostra o app da frente, o uso de CPU e memória e o estado do microfone, e muda na hora quando o mudo muda (pelo potenciômetro ou fora do app).

