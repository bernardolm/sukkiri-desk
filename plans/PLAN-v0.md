# PLAN-v0

Versão 0 do app: definir o projeto antes de escrever código (nome, princípios, especificação).

**Objetivo da v0:** chegar a uma especificação suficiente para gerar uma versão compilada, instalável, utilizável e testável. Até lá não se escreve código do app, só documentação (este plano e os documentos em `docs/`).

Este arquivo é o plano vivo da v0. Escrever e atualizar este arquivo é documentação, não execução. Atualize o status das tarefas e registre as decisões aqui. A execução das tarefas só começa quando o Bernardo pedir.

## Tarefas

### 1. Convenção de planos (pendente)
- Os planos ficam em `plans/PLAN-vN.md`, em que N é a versão do app, e são mantidos sempre atualizados.
- Registrar a regra no `CLAUDE.md`:
  - Criar a seção "Planos".
  - Na "Situação atual", apontar para este arquivo.

### 2. Corrigir o princípio de animação (pendente)
A sessão anterior registrou "sem animação" e "barra estática", o que está errado. A crítica ao Dock nativo é que ele tem **movimentos demais e lentos**. O desejado é movimento **rápido, curto e com propósito**.

- `docs/visao.md`, em "Por que existe": trocar "**Tem animação demais.** ..." por "**Movimentos demais e lentos.** Ampliação, pulos e transições demoradas atrasam o uso em vez de ajudar."
- `docs/visao.md`, em "Princípios": trocar "**Sem animação desnecessária.** O padrão é estático..." por "**Movimento rápido e com propósito.** Animações são bem-vindas quando curtas e úteis (dar feedback, orientar o olhar). Nada de efeitos lentos ou só decorativos."
- `docs/visao.md`, em "V1: núcleo": trocar "Barra fixa na tela, sem animação." por "Barra fixa na tela, com transições rápidas (sem ampliação, pulos ou efeitos lentos)."
- `CLAUDE.md`: trocar "Evite animações na interface, a não ser que eu peça." por "Animações devem ser rápidas e com propósito; evite movimentos lentos ou só decorativos."

### 3. Definir o nome do app (em aberto)
O nome deve transmitir algo objetivo, simples, pragmático e útil, sem soar feio, antiquado, medíocre ou obsoleto. Pode estar em qualquer língua e ter qualquer número de palavras.

**Avaliação de "Pragmatic Dock" (ou "dock pragmático")**

*Ideia passada à primeira vista:* "um dock sem frescura, que faz o essencial". Quem é dev entende na hora o que o app é e qual é a proposta dele. Para quem não é dev, soa utilitário e honesto, mas também seco e um pouco sem graça.

*Por que faz sentido:*
- Descreve exatamente o que o app é (um dock) e a filosofia dele (funcional, sem enfeite).
- É honesto. Ninguém espera de algo chamado "pragmático" um efeito que atrase o uso.

*Pontos levantados pelo Claude e a posição do Bernardo:*

| Ponto | Posição |
|---|---|
| Parece título de repositório ou categoria, não um nome | Não importa |
| "Pragmatic" é uma palavra gasta no meio dev (lembra *The Pragmatic Programmer*) | Não importa. O nome vale pelo sentido literal da palavra |
| É longo e não gera uma boa abreviação | Não importa |
| **"Dock" prende o nome à forma** | **Procede.** O projeto vai além de um dock: a ideia é estender e personalizar a experiência de uso do macOS do meu jeito |
| Usar "um dock pragmático para macOS" como subtítulo | Aprovado |

*Conclusão:* o problema real é a palavra "dock", não "pragmático". O sentido de **pragmático** (fácil de usar, leve, simples e prático) é justamente o núcleo do app e pode estar no nome.

**Direção atual**
- O propósito e as referências estão em [`docs/inspiracao.md`](../docs/inspiracao.md). Lá estão *mise en place*, KonMari, Danshari, a regra 7-5-1, o 5S e um glossário.
- O nome deve trazer a ideia de **área de trabalho arrumada para uma mente livre para focar**. "Pragmático" pode ir para o subtítulo.
- *Mise en place* fica como referência do objetivo do app, na documentação. "Mise en Mac" foi deixado de lado.
- **Decidido: "Sukkiri" (すっきり) estará no nome.** É a palavra que mais remete ao que se busca com o app: a sensação depois de arrumar (limpo, leve, desobstruído, claro), que em japonês também se usa para a cabeça ("cabeça leve, clara"). Ela entra como um adjetivo de algo: "Sukkiri + substantivo".
- Falta escolher o substantivo. Ele deve cobrir a área de trabalho inteira (dock, menus, barras, janelas, widgets), e não uma peça só.

**Sukkiri + substantivo (a avaliar)**

| Nome | O que o substantivo evoca | Avaliação |
|---|---|---|
| **Sukkiri Desk** | *Desk* vem da "metáfora do desktop", o nome clássico de toda a interface gráfica (mesa, pastas, janelas). Também lembra a mesa física arrumada | Recomendado. Cobre a área inteira, é curto e fácil de dizer. Risco pequeno de ser lido como "papel de parede" |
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

**Brainstorm anterior (registro)**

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

**Descartados ou fora do foco**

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

**Ao decidir o nome**
- Atualizar o título do `docs/visao.md` e o `CLAUDE.md`.
- Registrar o bundle id previsto (`dev.bernardolm.<nome>`), porque ele afeta as permissões de Acessibilidade e Gravação de Tela.
- A pasta do repo não muda de nome.

### 4. Especificação (pendente)
- Responder às questões da seção "Em aberto" do `docs/visao.md` e registrar as respostas em `docs/especificacao.md`.
- Levar para a especificação, como princípio de design, a regra 7-5-1 (ver `docs/inspiracao.md`).
- A implementação só começa depois disso.

## Commits previstos
Commits separados por contexto, no padrão Conventional Commits, sem linha de co-autoria:
- `docs: adiciona convenção de planos em plans/`
- `docs: corrige princípio de animação (rápido, não estático)`
- `docs: define nome provisório do projeto`

## Decisões
- 2026-10-09: os planos ficam em `plans/PLAN-vN.md` e são mantidos atualizados.
- 2026-10-09: animação rápida e com propósito, e não ausência de animação.
- 2026-10-09: a execução do plano só começa quando o Bernardo pedir.
- 2026-10-09: o escopo do projeto vai além de um dock (personalizar a experiência de uso do macOS). O nome não deve ficar preso a "dock". O subtítulo "um dock pragmático para macOS" está aprovado por ora.
- 2026-10-09: a v0 só termina quando houver especificação suficiente para uma versão compilada, instalável, utilizável e testável. Até lá, nada de código do app.
- 2026-10-09: o nome terá "Pragma" mais uma palavra que traga a ideia de área de trabalho arrumada (inspiração: Marie Kondo e Hideko Yamashita). "Mise en place" e "Mise en Mac" ficam para o subtítulo, a descrição e o README.
- 2026-10-09: o propósito do app e as referências (mise en place, KonMari, Danshari, regra 7-5-1, 5S) ficam registrados em `docs/inspiracao.md`.
- 2026-10-09: o nome não precisa conter "Pragma". Sukkiri é o favorito, e Kirei o segundo. O brainstorm continua.
- 2026-10-09: "Sukkiri" estará no nome, como adjetivo de um substantivo ainda a escolher. *Mise en place* fica só como referência do objetivo do app. "Mise en Mac" foi deixado de lado.
