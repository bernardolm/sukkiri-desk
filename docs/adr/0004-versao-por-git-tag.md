# ADR-0004: A versão do app vem da tag do git e da configuração de empacotamento

- Status: Aceita
- Data: 2026-10-09

## Contexto

Com os planos desligados das versões (ADR-0003), é preciso definir onde mora a versão do app.

## Decisão

A versão do app é controlada por tag do git e pela configuração de empacotamento do Swift (no projeto Xcode, os campos `MARKETING_VERSION` e `CURRENT_PROJECT_VERSION`, que alimentam o `Info.plist`).

## Consequências

- Planos e versões são independentes.
- O processo de *release* (criar a tag e alinhar a versão do projeto) será definido num plano.
