# ADR-0003: Planos de execução numerados e independentes de versão

- Status: Aceita
- Data: 2026-10-09

## Contexto

Os planos começaram em `plans/PLAN-v0.md` (e depois `PLAN-v000.md`). O "v0" no nome dava a entender que o plano era da versão 0 e que haveria um único plano por versão. Além disso, o plano chegou a acumular histórico, pesquisa e definições de produto, que não são plano de execução.

## Decisão

- Os planos ficam em `plans/PLAN-NNN.md`, numerados em sequência própria de 001 a 999. A numeração **não** representa versão. Um plano é só "um plano de fazer algo", e pode haver quantos forem necessários, para quaisquer versões.
- Um plano trata só de engenharia e arquitetura do app em Swift. Contexto e histórico vão para `docs/`.
- O plano é escrito e atualizado direto no arquivo. Escrever um plano não é executá-lo.
- A execução de um plano só começa quando o Bernardo pedir.

## Consequências

- O primeiro plano é o `plans/PLAN-001.md` (primeira versão compilável).
- A versão do app é tratada no ADR-0004.
