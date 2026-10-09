# ADR-0002: A documentação canônica vive no repositório

- Status: Aceita
- Data: 2026-10-09

## Contexto

Boa parte do projeto é discutida em sessões de chat com agentes de IA. O que fica só na conversa, ou na memória privada de um agente, se perde e não pode ser consultado por outras sessões, outros agentes ou outros modelos.

## Decisão

- Os arquivos markdown do repositório (não só os de `docs/`) são a **única fonte canônica** de documentação.
- As conversas são insumo: orientações, escolhas, contexto, referências e desejos, que devem ser levados para os arquivos.
- As instruções para agentes ficam em `AGENTS.md`, que é o padrão aberto lido por vários agentes. O `CLAUDE.md` só importa o `AGENTS.md`.
- Os porquês, a motivação, as referências, o nome e o histórico ficam em um único arquivo: `docs/contexto.md`.

## Consequências

- Qualquer agente que comece uma sessão encontra no repositório tudo o que precisa.
- Memórias privadas de agentes não substituem os arquivos e devem, no máximo, apontar para eles.
- `docs/inspiracao.md` e `docs/nome.md` foram fundidos em `docs/contexto.md`.
