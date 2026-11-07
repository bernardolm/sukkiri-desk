# SukkiriDesk: contexto

Este documento reúne os porquês do SukkiriDesk: motivação, propósito, referências, o nome e o histórico de como se chegou a eles. Ele serve de base para a apresentação do app (README, descrição, subtítulo) e para hipóteses de design da especificação.

"Área de trabalho", aqui, é tudo o que se usa no sistema operacional: dock, menus, barras, janelas, widgets. Não é só o desktop.

## Motivação: o que levou a criar o app

No uso do computador, perde-se foco, concentração e calma quando:

- a área de trabalho parece desorganizada;
- não se encontra rápido o que se procura;
- fica a impressão de que as coisas estão fora do lugar;
- há informação demais ao mesmo tempo, útil ou não (excesso de estímulos visuais e sensoriais).

### Controle pelo SayoDevice O3C++

O Bernardo quer chegar à janela certa sem tirar a mão do lugar, usando o keypad SayoDevice O3C++ que ele já tem. É a mesma ideia de "janelas em primeiro lugar" da visão, levada para um dispositivo físico. A primeira ideia era usar o potenciômetro como um Alt+Tab que passa por cada janela de cada app, e os botões para mostrar e esconder, em alternância, o terminal (WezTerm) e o Chrome, os apps a que ele mais volta. Um dia depois ele mudou de ideia: o direcional escolhe o app numa lista vertical (cima e baixo) e troca as janelas dele (esquerda e direita), o potenciômetro troca as abas do app escolhido, e os botões fazem coisas diferentes conforme o app. Ele também quer usar o visor do keypad para mostrar essa lista de apps, o uso do sistema, a data e a hora, ou só o nome do app; isso depende de estudar o protocolo do dispositivo (registro em `docs/visao.md`). Depois ele quis que apertar o potenciômetro, que pelo driver da Sayo silenciava o alto-falante, passasse a pôr o microfone no mudo, com um sinal desse mudo no visor, para controlar o microfone em chamadas sem procurar o botão em cada app. Quando o estudo mostrou que o app consegue escrever no visor, ele liberou redesenhá-lo por inteiro, para servir só ao Sukkiri e mostrar o que está ativo ou não; escolheu o estado do microfone, o app da frente e o uso do sistema, sem gravar nada na memória permanente do dispositivo. Em 07/11/2026 ele pediu que, no VS Code, esquerda e direita do direcional trocassem as abas de workspace ou projeto (abas de janela nativas do macOS), sem mexer no potenciômetro, que já trocava as abas de arquivo.

## Propósito

Deixar a área de trabalho do macOS arrumada e funcional. O objetivo **não** é organizar para abrir espaço vazio. É organizar para:

- facilitar o dia a dia e ser funcional;
- ocupar menos a mente com "onde está cada ferramenta ou informação";
- deixar a cabeça livre para focar no que importa na tarefa do momento.

O app deve ser **pragmático**: fácil de usar, leve, simples e prático. Esse é o núcleo dele, e por isso a palavra está no subtítulo ("um dock pragmático para macOS").

## O nome: SukkiriDesk

- ***Sukkiri*** (すっきり) é a expressão japonesa para a sensação depois de arrumar: limpo, leve, desobstruído, claro. Também se usa para a cabeça ("cabeça leve, clara"). Ela descreve o efeito que o app quer causar, e não a ferramenta.
- ***Desk*** vem da "metáfora do desktop", o nome clássico de toda a interface gráfica (mesa, pastas, janelas). Também lembra a mesa física arrumada. Ela cobre a área de trabalho inteira, e não uma peça só, como "dock".

O caminho até o nome está registrado em [Histórico do nome](#histórico-do-nome), no fim deste documento. Passou por várias ideias de brainstorm (Mise, Pragma, KonMari, Danshari) e por várias combinações com Sukkiri. Esse caminho ajudou a definir o propósito do app, que vai além do nome.

## Mise en place

*Mise en place* ("pôr no lugar") é o princípio das cozinhas profissionais de deixar todos os ingredientes e utensílios separados, organizados e à mão **antes** de começar a cozinhar. Durante o trabalho, ninguém precisa procurar nada.

No app, a ideia é a mesma: os grupos, os apps e as janelas ficam no lugar certo, prontos para o trabalho. *Mise en place* é a referência do objetivo do app.

## Marie Kondo e o método KonMari

Marie Kondo é a autora japonesa do método KonMari de arrumação. Ela ficou conhecida pelo livro *The Life-Changing Magic of Tidying Up* (no original japonês, a palavra para "arrumação" é *katazuke*) e pela série da Netflix *Tidying Up with Marie Kondo*.

| Princípio do KonMari | No app |
|---|---|
| Organizar por categoria, não por local | Apps em grupos por tipo ("Dev", "Navegador", "Comunicação") |
| Cada coisa tem o seu lugar | Cada app fixado tem posição fixa no seu grupo |
| Dobrar de pé, para ver tudo de uma vez | Ver todas as janelas de um app de uma só vez e escolher a certa |
| Manter só o que traz alegria (*spark joy*, em japonês *tokimeki*) | Só aparece o que é útil, com widgets escolhidos a dedo |
| Agradecer e descartar | Fora os movimentos lentos e excessivos do Dock nativo |

Ao arrumar, o KonMari segue uma ordem de categorias: roupas, livros, papéis, *komono* (itens diversos) e itens sentimentais. No computador, os *komono* são os apps, as janelas e os widgets.

## Hideko Yamashita e o Danshari

Hideko Yamashita é a autora japonesa do método **Danshari** (断捨離). O nome junta três ideias:

| Ideia | Significado | No app |
|---|---|---|
| *Dan* (断) | Recusar: não deixar entrar o que não é necessário | Só aparece o que foi configurado. Nada de enfeites, selos ou efeitos que não ajudam |
| *Sha* (捨) | Descartar: tirar o que já existe e não serve | Esconder o Dock nativo e cortar os movimentos lentos |
| *Ri* (離) | Desapegar: libertar-se do apego às coisas | Não ficar preso ao jeito padrão do macOS e montar a área de trabalho do próprio jeito |

### Regra 7-5-1

Yamashita propõe limites para cada tipo de espaço:

| Tipo de espaço | Ocupação máxima | No app |
|---|---|---|
| Armazenamento fechado (o que não se vê) | 70% | O que fica guardado, a um clique: menus, listas, grupos recolhidos |
| Armazenamento à vista (o que se vê, mas não se exibe) | 50% | Listas abertas sob demanda, como a de janelas |
| Espaço de exposição (o que fica à mostra) | 10% | A barra sempre visível: pouca coisa, só o essencial |

A regra conversa diretamente com o propósito: menos estímulo visual no que está sempre à vista, e tudo o mais organizado e fácil de achar. É candidata a princípio de design na especificação.

## KonMari e Danshari juntos

As duas referências se completam:

- o **KonMari** ensina a **organizar** o que fica: categorias e um lugar para cada coisa;
- o **Danshari** ensina a **não acumular**: recusar, descartar, desapegar.

## 5S e Seiton

O **5S** é um método japonês de organização do local de trabalho, que nasceu na indústria (no Sistema Toyota de Produção) e se espalhou para escritórios e serviços. No Brasil, é conhecido como "Programa 5S" ou "os cinco sensos". São cinco palavras japonesas que começam com S:

1. *Seiri*: separar e descartar o que não é necessário (senso de utilização).
2. *Seiton*: um lugar para cada coisa, e cada coisa no seu lugar (senso de ordenação).
3. *Seisō*: manter limpo (senso de limpeza).
4. *Seiketsu*: padronizar o que funciona (senso de padronização, ou de saúde).
5. *Shitsuke*: manter o hábito (senso de autodisciplina).

Aplicado ao app:

| Termo | Senso (como é chamado no Brasil) | Ideia | No app |
|---|---|---|---|
| *Seiri* (整理) | Utilização | Separar e descartar o desnecessário | Só o que foi configurado aparece (como o *dan* e o *sha*) |
| *Seiton* (整頓) | Ordenação | Um lugar para cada coisa, cada coisa no seu lugar | Grupos e posições fixas |
| *Seisō* (清掃) | Limpeza | Manter limpo | Sem ruído visual nem movimento desnecessário |
| *Seiketsu* (清潔) | Padronização (ou saúde) | Padronizar o que funciona | Configuração em arquivo, previsível |
| *Shitsuke* (躾) | Autodisciplina | Manter o hábito | O app sustenta a organização sem esforço diário |

## Glossário de termos japoneses

| Termo | Significado |
|---|---|
| *Danshari* (断捨離) | Método de Hideko Yamashita: recusar, descartar, desapegar |
| *Dan* (断) | Recusar o que não é necessário |
| *Sha* (捨) | Descartar o que não serve |
| *Ri* (離) | Desapegar |
| *Katazuke* (片付け) | Arrumação. É a palavra do título original do livro de Marie Kondo |
| *Tokimeki* (ときめき) | O "*spark joy*" original: aquilo que faz o coração vibrar |
| *Komono* (小物) | Itens diversos, uma das categorias do KonMari |
| *Seiton* (整頓) | "Pôr em ordem", o segundo S do 5S |
| *Sukkiri* (すっきり) | A sensação depois de arrumar: limpo, leve, desobstruído, claro. Também se usa para a cabeça ("cabeça leve, clara"). Origem do nome do app |
| *Kirei* (綺麗) | Ao mesmo tempo "limpo" e "bonito" |
| *Yohaku* (余白) | Espaço em branco, a margem livre que deixa respirar |

## Histórico do nome

Como o nome do app foi escolhido. O caminho foi mantido de propósito: ele ajudou a entender e definir o propósito do app, e não só o nome.

**Nome atualmente usado: SukkiriDesk**, escrito sempre junto, a pedido do Bernardo em 05/11/2026; até então se escrevia "Sukkiri Desk", separado, como na avaliação abaixo. No mesmo dia, o arquivo do app (de `Sukkiri Desk.app` para `SukkiriDesk.app`) e o alvo do Xcode também passaram ao nome junto; o certificado de assinatura também foi recriado como "SukkiriDesk Local Signing". O repositório se chama `sukkiri-desk`. Durante o brainstorm, o bundle identifier sugerido era `dev.bernardolm.sukkiri-desk`; a sugestão atual é `pro.loureiro.sukkiri-desk`, baseada no domínio `loureiro.pro`. A documentação usa o nome SukkiriDesk como referência de trabalho.

### Critérios

O nome deve transmitir algo objetivo, simples, pragmático e útil, sem soar feio, antiquado, medíocre ou obsoleto. Pode estar em qualquer língua e ter qualquer número de palavras.

### Direção que levou a Sukkiri
- O propósito e as referências estão nas seções acima: motivação, *mise en place*, KonMari, Danshari, regra 7-5-1, 5S e glossário.
- O nome deve trazer a ideia de **área de trabalho arrumada para uma mente livre para focar**.
- *Mise en place* fica como referência do objetivo do app, na documentação. "Mise en Mac" foi deixado de lado.
- **Sugestão que guiou o nome de trabalho: "Sukkiri" (すっきり).** É a palavra que mais remete ao que se busca com o app: a sensação depois de arrumar (limpo, leve, desobstruído, claro), que em japonês também se usa para a cabeça ("cabeça leve, clara"). Ela entra como um adjetivo de algo: "Sukkiri + substantivo".
- Falta escolher o substantivo. Ele deve cobrir a área de trabalho inteira (dock, menus, barras, janelas, widgets), e não uma peça só.

### Sukkiri + substantivo (avaliação que levou a SukkiriDesk)

| Nome | O que o substantivo evoca | Avaliação |
|---|---|---|
| **Sukkiri Desk** (escolhido) | *Desk* vem da "metáfora do desktop", o nome clássico de toda a interface gráfica (mesa, pastas, janelas). Também lembra a mesa física arrumada | Recomendado. Cobre a área inteira, é curto e fácil de dizer. Risco pequeno de ser lido como "papel de parede" |
| Sukkiri Workspace | Tradução direta de "área de trabalho" no sentido amplo | O mais preciso. Mais longo, e "workspace" é muito usado em ferramentas (VS Code, Slack) |
| Sukkiri Setup | O "setup" de quem trabalha no computador: a mesa, as ferramentas, o jeito de arrumar | Atual e próximo da cultura dev ("meu setup"). Pode soar como instalador ou assistente de configuração |
| Sukkiri Place | "Um lugar para cada coisa". Ecoa *mise en place* | Bonito e com camada extra de significado. Mais abstrato |
| Sukkiri Way | "O jeito Sukkiri": uma forma de usar o computador, como um método (lembra "KonMari Method", "Toyota Way") | Forte. Abrange tudo o que o projeto vier a fazer, além do dock. Soa mais como filosofia do que como ferramenta, o que combina com as referências |
| Sukkiri Mode | Um estado: "entrar no modo Sukkiri" | Forte para a ideia de um estado de calma e foco. Pode sugerir algo que liga e desliga, e lembra os modos de Foco do macOS |
| Sukkiri Table | A mesa de trabalho | Mesma ideia de Desk, mas no meio dev "table" lê como "tabela" (de dados). Desk é mais claro |
| Sukkiri Shell | A "shell gráfica" do sistema (dock, painéis, menus), como GNOME Shell e Windows Shell | Tecnicamente exato. Para um dev, "shell" é o terminal (zsh), e o nome soa como tema de zsh |
| Sukkiri UI | A interface | Soa como biblioteca de componentes (SwiftUI, Chakra UI), e não como app |
| Sukkiri View | Visão, vista | Em SwiftUI, `View` é o tipo básico de tela, então fica ambíguo. Também sugere um visualizador |
| Sukkiri Mac | O Mac inteiro | Simples e amplo. Prende o nome ao Mac, o que é aceitável hoje |
| Sukkiri Space | Espaço de trabalho | Colide com os "Spaces" do macOS |
| Sukkiri Bar / Sukkiri Dock | A barra, o dock | Voltam a prender o nome a uma peça só |

Nota sobre a gramática: em japonês, a forma adjetiva seria *sukkiri shita* (すっきりした, "arrumado, desobstruído"). Como nome de produto, "Sukkiri + substantivo" funciona bem e é natural para quem lê em português ou inglês.

### Brainstorm anterior (registro)

*Família de Sukkiri: expressões japonesas que descrevem um estado (gitaigo)*

| Nome | Significado | Avaliação |
|---|---|---|
| Kichinto (きちんと) | Tudo direitinho, em ordem, no lugar certo | Muito próximo da ideia de "cada coisa no seu lugar". Sonoro |
| Pittari (ぴったり) | Encaixe perfeito, exatamente o que se precisa | Divertido. Fala de precisão, um pouco menos de arrumação |
| Hakkiri (はっきり) | Nítido, claro, sem ambiguidade | Irmão de Sukkiri, focado na clareza do que se vê |
| Sappari (さっぱり) | Refrescado, desimpedido | Parecido com Sukkiri, menos ligado à arrumação |

*Calma e foco*

| Nome | Significado | Avaliação |
|---|---|---|
| Mushin (無心) | Conceito zen de "mente sem perturbação": foco sem distração | Bonito e ligado ao foco, mas fala da mente e não da organização |
| Ochitsuki (落ち着き) | Calma, estar assentado | Bom significado. Longo e difícil de pronunciar |
| Locus | Latim para "lugar". Também é o "foco" da atenção (*locus of attention*) | Une "cada coisa no seu lugar" com "atenção". Curto e sóbrio |
| Haven | Porto seguro, refúgio | Passa calma e mantém a ligação náutica com "dock" |
| Anchor | Âncora: dá estabilidade | Mantém a ligação com "dock". Nome já usado por outros produtos |

*Ainda na mesa, de rodadas anteriores*
- Com "Pragma" (o `#pragma` é uma diretiva prática para o compilador; o `#pragma mark` organiza o código em seções): Pragma Tidy, Pragma Place, Pragma Joy, Pragma Fold, Pragma Seiton, Pragmashari.
- Japonês: Katazuke, Tokimeki, Komono, Seiton.
- Inglês: Tidy, Neat, Uncluttered, Folded, Kept.

Nota: evitar "Kondo", "KonMari" e "Danshari" por extenso no nome, porque são marcas registradas. Citá-las na apresentação é tranquilo.

### Descartados ou fora do foco

| Nome | Motivo |
|---|---|
| Kirei | Gostou, mas menos que Sukkiri, que acabou escolhida |
| Yohaku | Significado e pronúncia agradam, mas organizar para abrir espaço vazio se afasta do propósito. A ideia é organizar para facilitar o dia a dia e liberar a mente |
| Mise (sozinho), Mac en Place, Mise Pragma | Colisão com a ferramenta `mise` e trocadilhos que não agradaram. "Mise en Mac" também foi deixado de lado |
| Pragma Desk, Pragma Deck, Pragma Shell, Pragma Mac, PragmaOS, Pragma Layer | Dizem onde o app atua, mas não trazem a ideia de área de trabalho arrumada |
| Pragma Dan | "Dan" sozinho lê como nome de pessoa |
| Kanso | O núcleo do app é ser pragmático, não minimalista |
| Ordo | Só OK |
| Rail | Associação forte com Ruby on Rails / DHH |
| Cais | Não agradou |
| Still | Reforça a ideia de algo parado |

### Próximos passos sugeridos
- [x] Atualizar o `CLAUDE.md`, o `docs/visao.md` e o `docs/inspiracao.md` (hoje `docs/contexto.md`) com o nome.
- [x] Registrar a sugestão de bundle identifier (`pro.loureiro.sukkiri-desk`), pois ela poderá afetar as permissões de Acessibilidade e Gravação de Tela se vier a ser adotada.

## Histórico da documentação

- O `plans/PLAN-001.md` planejou a v0.0.1 (pré-requisitos, ambiente, base técnica, módulos, build e testes). Depois da implementação, ele continuou sendo atualizado a cada mudança, como registro de engenharia. Em 07/11/2026 o Bernardo apontou que isso não fazia sentido: um plano vale para o momento em que foi feito. O conteúdo que ainda servia de documentação foi para o [`engenharia.md`](engenharia.md) (base técnica, código, decisões, build, assinatura e pendências), e o plano foi apagado. Os pré-requisitos, já cumpridos, e as caixas de seleção não foram levados; o plano original continua no histórico do git.
