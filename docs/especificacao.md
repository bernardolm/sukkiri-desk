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
- A largura do trilho é configurável (`width` no YAML, de 24 a 120 pontos; padrão 40, mais fina que a versão anterior, que tinha cerca de 50). Os ícones se ajustam a ela: o ícone do app ocupa o espaço que sobra dentro do trilho (4 pontos de cada lado) e do contorno do grupo (2 pontos de cada lado), e o ícone do grupo tem cerca de metade desse tamanho. Os tamanhos fixos anteriores (área de 34 pt para o app e 18 pt para o grupo) deixaram de valer.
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
- Visual: material Liquid Glass nativo (`glassEffect` do SwiftUI), com translucidez, como o Dock do macOS. O trilho e a faixa usam a variante `.clear`, mais transparente: com a variante `.regular`, usada no início, o Bernardo achou que o efeito de vidro tinha sumido e pediu que ele aparecesse levemente. O rótulo ao passar o mouse continua com `.regular`, para manter o texto legível. A sombra da janela (`hasShadow`) foi usada no início, mas desenhava um contorno ruim em volta do trilho e da faixa e foi retirada; a profundidade fica só por conta do Liquid Glass.
- Comportamento padrão `autohide`: a barra fica oculta e aparece quando o mouse encosta na borda da tela, sumindo de novo logo depois que o mouse sai dela. Assim ela não esconde as janelas que estão por trás. Alternativas configuráveis: `floating` (sempre por cima) e `normal` (no nível das janelas comuns, atrás delas). Se a chave `behavior` não existir (ou estiver comentada) no YAML, vale `floating`, a barra sempre visível; antes o padrão nesse caso era `autohide`, o que fazia a barra continuar se escondendo com a chave comentada. O `config.yaml` distribuído continua trazendo `behavior: autohide` explícito.
- Um app troca de grupo quando seu ícone é arrastado (do trilho ou da faixa) e solto sobre o ícone ou o contorno do grupo de destino. Durante o arraste, o grupo sob o mouse ganha destaque na cor de realce do sistema. O app vai para o fim da lista do novo grupo, e a mudança é gravada na hora no YAML, alterando só a linha do app e preservando o resto do arquivo. Grupos sem apps não aparecem e, por isso, não recebem apps arrastados; se o último app sair de um grupo, o grupo some da barra. Com o botão do mouse pressionado, a ocultação automática fica suspensa.
- Clicar com o botão direito no ícone de um app abre um menu nativo com "Mover para", que lista todos os grupos do YAML (com ícone e nome), inclusive os vazios que não aparecem na barra, menos o grupo atual do app. Ao escolher um grupo, o app passa a ser exibido nele, e a mudança é gravada no YAML do mesmo jeito que no arraste. É assim que um app chega a um grupo que não está sendo exibido.
- A faixa horizontal aberta se fecha quando o foco sai da barra: clique fora dela (em qualquer app ou na mesa) ou outro app ativado sem ser pela barra (Cmd+Tab, Dock, clique numa janela). Abrir ou ativar um app pela própria faixa não a fecha, para dar para abrir vários apps do grupo em sequência.
- Se o app estiver aberto, o mesmo menu termina, depois de um separador, com "Encerrar <nome do app>", que encerra o app como o "Encerrar" do Dock (o app pode perguntar sobre documentos não salvos). Para apps fechados, essa opção não aparece.
- O mesmo menu tem "Remover da barra", abaixo de um separador. O app sai da barra na hora, e a linha dele é apagada do YAML, sem confirmação; para trazê-lo de volta, basta adicionar o bundle identifier ao YAML de novo. Se o grupo ficar sem apps, ele deixa de aparecer.
- O ícone de app, o arraste de troca de grupo, o menu do botão direito e o arraste da barra são feitos em AppKit (views que aceitam o primeiro clique), porque o painel nunca fica ativo e, nele, os gestos de arraste do SwiftUI (`.draggable`) e o arraste pelo fundo da janela não respondiam. Os destinos de soltura continuam em SwiftUI (`dropDestination`).
- A barra pode ser arrastada com o mouse pelas áreas sem ícone. Ao soltar, ela encosta na borda mais próxima e a nova posição (`position`, `margin` e `offset`) é gravada automaticamente no YAML.
- A configuração fica em `~/.sukkiri/config.yaml` e define grupos, ícones dos grupos, apps, posição, margem, deslocamento e comportamento da barra. Tudo que se tornar configurável nesta fase vai para esse arquivo.
- O app recarrega a configuração sozinho sempre que o `~/.sukkiri/config.yaml` muda fora dele (editado e salvo em qualquer editor): a barra é recriada com as novas definições, cerca de 0,15 s depois de salvar, tempo para juntar as várias notificações de um mesmo salvamento. As gravações feitas pelo próprio app (arrastar a barra, trocar app de grupo, remover app) não disparam o recarregamento. Se o YAML salvo estiver inválido, a barra continua como estava, e o erro vai para o log do sistema.
- A configuração inicial usa os apps encontrados no Dock nativo desta máquina.
- Registrar o app para iniciar com a sessão do macOS.
- Toda a interface usa componentes, materiais e padrões visuais nativos do macOS.

### Limitação conhecida

O macOS não oferece API pública para um app reservar uma faixa da tela como o Dock faz, então as janelas não se afastam da barra. A ocultação automática é a resposta adotada para a barra não atrapalhar o que está por trás dela.

## Fora do escopo

- Lista ou miniaturas de janelas.
- Widgets.
- Atalhos de teclado.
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

