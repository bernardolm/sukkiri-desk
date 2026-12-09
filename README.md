# SukkiriDesk

**Um dock pragmático para macOS.**

*Sukkiri* (すっきり) é a palavra japonesa para a sensação depois de arrumar: limpo, leve, claro. Também vale para a cabeça. É o efeito que o SukkiriDesk quer causar na área de trabalho do Mac.

## O que faz

O SukkiriDesk é um app nativo de uso pessoal que complementa o Dock do macOS:

- **Barra com apps em grupos** ("Dev", "Navegador", "Comunicação"), definidos num arquivo YAML (`~/.sukkiri/config.yaml`).
- **Apps abertos sempre à vista**, cada um sob o seu grupo; os fechados ficam a um passar de mouse, numa faixa ao lado da barra.
- **Movimento rápido e com propósito**: sem ampliação, pulos ou animações lentas.
- **Controle por keypad** (SayoDevice O3C++, ou qualquer teclado que envie as mesmas teclas): trocar de app, de janela e de aba, e pôr o microfone no mudo, sem procurar nada na tela.
- **Visual nativo do macOS**, com Liquid Glass, leve e sem aparecer no Dock nem no Cmd+Tab.

## Por quê

O Dock nativo não agrupa apps, é ruim com muitas janelas do mesmo app, não tem widgets úteis e gasta tempo com efeitos. Outros docks também não resolveram.

Por trás disso há uma motivação pessoal: uma área de trabalho bagunçada, com informação demais e coisas fora do lugar, tira foco e traz ansiedade. A ideia não é abrir espaço vazio, e sim deixar cada coisa no seu lugar e à mão, como no *mise en place* das cozinhas, para a cabeça ficar livre para a tarefa do momento.

O app prefere integrar ferramentas que já fazem bem o seu trabalho (como o Rectangle, para posicionar janelas) a reinventá-las.

## Situação

A v0.0.1 está implementada e em uso diário. Próximos passos previstos: lista de janelas por app e widgets próprios na barra.

## Mais detalhes

- [`docs/visao.md`](docs/visao.md): visão, fases e limitações
- [`docs/contexto.md`](docs/contexto.md): motivação, referências e o nome
- [`docs/especificacao.md`](docs/especificacao.md): comportamento do app
- [`docs/engenharia.md`](docs/engenharia.md): base técnica, build e instalação
