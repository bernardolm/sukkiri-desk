# Sukkiri Desk: inspiração e propósito

Este documento reúne o propósito do Sukkiri Desk e as referências que inspiram a forma de organizar a área de trabalho. Ele serve de base para a apresentação do app (README, descrição, subtítulo) e para os princípios de design da especificação.

"Área de trabalho", aqui, é tudo o que se usa no sistema operacional: dock, menus, barras, janelas, widgets. Não é só o desktop.

## Motivação: o que levou a criar o app

No uso do computador, perde-se foco, concentração e calma quando:

- a área de trabalho parece desorganizada;
- não se encontra rápido o que se procura;
- fica a impressão de que as coisas estão fora do lugar;
- há informação demais ao mesmo tempo, útil ou não (excesso de estímulos visuais e sensoriais).

## Propósito

Deixar a área de trabalho do macOS arrumada e funcional. O objetivo **não** é organizar para abrir espaço vazio. É organizar para:

- facilitar o dia a dia e ser funcional;
- ocupar menos a mente com "onde está cada ferramenta ou informação";
- deixar a cabeça livre para focar no que importa na tarefa do momento.

## O nome: Sukkiri Desk

- ***Sukkiri*** (すっきり) é a expressão japonesa para a sensação depois de arrumar: limpo, leve, desobstruído, claro. Também se usa para a cabeça ("cabeça leve, clara"). Ela descreve o efeito que o app quer causar, e não a ferramenta.
- ***Desk*** vem da "metáfora do desktop", o nome clássico de toda a interface gráfica (mesa, pastas, janelas). Também lembra a mesa física arrumada. Ela cobre a área de trabalho inteira, e não uma peça só, como "dock".

O caminho até o nome está registrado em [`nome.md`](nome.md). Passou por "Pragmatic Dock", Mise, Pragma, KonMari, Danshari e por várias combinações com Sukkiri. Esse caminho ajudou a definir o propósito do app, que vai além do nome.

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
