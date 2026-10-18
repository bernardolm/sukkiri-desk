# Especificação: v0.0.1

Esta é a primeira versão compilável e testável localmente do Sukkiri Desk. As definições abaixo delimitam a validação inicial do conceito; novas alternativas continuam sendo hipóteses até serem pedidas e registradas nos documentos do projeto.

## Objetivo

Disponibilizar uma barra vertical nativa do macOS para abrir e ativar apps agrupados. Ela deve coexistir com o Dock nativo durante esta validação.

## Escopo

- Versão: `0.0.1`.
- Uma barra em um `NSPanel` não ativável, no limite esquerdo do monitor principal por padrão, a 4 pontos da borda (configurável).
- Altura limitada ao conteúdo necessário; não ocupa a altura inteira da tela.
- A barra é um trilho fino com o ícone de cada grupo (SF Symbol definido no YAML). O nome do grupo aparece só no tooltip. No futuro, exibir os nomes poderá ser configurável.
- Os apps também aparecem só como ícone, com o nome e o grupo no tooltip.
- Clicar no ícone de um grupo abre, ao lado do trilho e na direção perpendicular a ele, uma faixa com os apps do grupo que ainda estão fechados. Com a barra na lateral, essa faixa é horizontal.
- Todo app aberto aparece no trilho, logo abaixo do ícone do seu grupo, não importa se foi aberto pelo Sukkiri Desk ou de outro jeito. Ao abrir um app pela faixa, ele sai da faixa e passa para o trilho.
- Apps abertos que não estão em nenhum grupo aparecem num grupo extra, "Em execução", no fim do trilho.
- Clicar em um app o abre ou o traz para frente.
- Visual: material Liquid Glass nativo (`glassEffect` do SwiftUI), com translucidez e sombra da janela, como o Dock do macOS.
- Comportamento padrão `autohide`: a barra fica oculta e aparece quando o mouse encosta na borda da tela, sumindo de novo logo depois que o mouse sai dela. Assim ela não esconde as janelas que estão por trás. Alternativas configuráveis: `floating` (sempre por cima) e `normal` (no nível das janelas comuns, atrás delas).
- A barra pode ser arrastada com o mouse pelas áreas sem ícone. Ao soltar, ela encosta na borda mais próxima e a nova posição (`position`, `margin` e `offset`) é gravada automaticamente no YAML.
- A configuração fica em `~/.sukkiri/config.yaml` e define grupos, ícones dos grupos, apps, posição, margem, deslocamento e comportamento da barra. Tudo que se tornar configurável nesta fase vai para esse arquivo.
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
| `dev` | Visual Studio Code, Zed, Sublime Text, Docker Desktop, GitHub Desktop, Linear |
| `ia` | ChatGPT, Claude, OpenCode, Agent Orchestrator, Perplexity, Qwen, Gemini, Chatbox, Jan, Ollama |
| `db` | Redis Insight, DBeaver, Beekeeper Studio, DataGrip, DbGate Premium, heidisql, SaturnSQL, pgAdmin 4, Postico 2, tabularis, TablePlus, TablePro |
| `music` | Spotify, Studio |
| `internet` | Google Chrome, Google Chat, Cloudflare WARP, 1Password |
| `cli` | WezTerm, Ghostty, kitty, cmux, yaw |
| `organização` | WhatsApp, Notion, Obsidian, SiYuan |
| `criação` | Krita |
| `sistema` | Captura de Tela, Ajustes, Apps |
| `outros` | WorkAdventure |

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

