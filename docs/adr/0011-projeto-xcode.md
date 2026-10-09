# ADR-0011: Estrutura do projeto: projeto Xcode, mais um pacote Swift para o núcleo

- Status: Aceita
- Data: 2026-10-09

## Contexto

Era preciso escolher entre um projeto Xcode (`.xcodeproj`) e um pacote do Swift Package Manager (SwiftPM). O critério pedido foi: a opção recomendada, mais atual, mais usada e com mais recursos. Também é preciso fazer build e testes pelo terminal.

## Decisão

- **Projeto Xcode** para o app. É o padrão para apps de macOS: gera o pacote `.app`, gerencia o `Info.plist`, os *entitlements*, a assinatura, os ícones (*asset catalog*) e os *previews* do SwiftUI, e se integra ao depurador e ao Instruments.
- Usar as **pastas sincronizadas** do Xcode 16 ou posterior (*buildable folders*): os arquivos no disco entram no projeto automaticamente, o que reduz conflitos no `project.pbxproj`.
- **Pacote Swift local** (SwiftPM) para a lógica que não depende de interface (configuração, agrupamento, regras), testável rapidamente com `swift test`.
- Build, testes e assinatura pelo terminal com `xcodebuild`.
- Versão mínima do macOS: a mais recente (macOS 27), por ser um app pessoal e para ter acesso às APIs mais novas.
- Swift 6, com o modo de linguagem Swift 6 (checagem estrita de concorrência).

## Consequências

- **Exige o Xcode completo instalado.** Hoje a máquina só tem as Command Line Tools, e o `xcodebuild` não funciona sem o Xcode.
- Um pacote SwiftPM puro foi descartado: ele não gera um `.app` assinado com `Info.plist` sem trabalho manual.
- Geradores de projeto (XcodeGen, Tuist) foram descartados por ora: são menos usados e acrescentam uma ferramenta a mais.
