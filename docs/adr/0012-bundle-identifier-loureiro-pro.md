# ADR-0012: Bundle identifier `pro.loureiro.sukkiri-desk`

- Status: Aceita
- Data: 2026-10-09
- Substitui: a parte de bundle identifier do [ADR-0006](0006-nome-sukkiri-desk.md)

## Contexto

O ADR-0006 previa o bundle identifier `dev.bernardolm.sukkiri-desk`, baseado num domínio `bernardolm.dev` que não existe.

O bundle identifier segue a convenção de domínio invertido: parte-se de um domínio próprio para evitar colisões. A colisão importa porque, com a assinatura gratuita, o Xcode registra o identificador na Apple, e o registro falha se outra pessoa já o tiver usado.

O Bernardo tem o domínio `loureiro.pro`, que é dele e que ele usa para seus projetos. É esse domínio que garante a unicidade do identificador. A parte final (o nome do app) é livre, e um subdomínio para o app ainda não existe.

## Decisão

O bundle identifier do app é **`pro.loureiro.sukkiri-desk`**: o domínio `loureiro.pro` invertido, seguido do nome do app. O último componente usa hífen para ficar igual ao nome do repositório (`sukkiri-desk`). `sukkiridesk`, tudo junto, também seria válido e é a forma mais comum entre os apps.

## Consequências

- O identificador fica ancorado num domínio real, que pertence ao Bernardo.
- Tudo em minúsculas, para evitar confusão, porque em alguns lugares a Apple compara identificadores sem diferenciar maiúsculas e minúsculas.
- Ele não deve mudar depois da primeira instalação, porque preferências e permissões do macOS ficam associadas a ele.
- Alternativa considerada: `io.github.bernardolm.sukkiri-desk`, baseada no GitHub. Foi preterida em favor do domínio próprio.
