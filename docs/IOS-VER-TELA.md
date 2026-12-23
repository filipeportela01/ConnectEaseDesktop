# iOS: compartilhar a tela (somente visualização)

A aba **Compartilhar tela** existe só no iOS. O iPhone transmite a tela inteira, e quem conecta vê, mas não controla: a Apple não permite controle remoto.

## Como funciona

1. `flutter/lib/mobile/pages/ios_share_page.dart` chama `start` no canal `connectease/broadcast`.
2. `flutter/ios/Runner/AppDelegate.swift` pede a permissão de notificação e abre o seletor de transmissão do iOS.
3. A extensão `flutter/ios/BroadcastExtension` recebe os quadros do ReplayKit e os entrega ao Rust (`src/ios_broadcast.rs`), que sobe o servidor dentro da extensão.
4. O ID e a senha temporária chegam ao usuário por notificação local.

## O que é bom saber antes de mexer

- **Simulador só mostra a tela do app.** O botão responde com um aviso; a transmissão se testa em aparelho físico.
- **O app não sabe o ID nem a senha da transmissão.** A extensão é outro processo, com configuração própria. Mostrar os dois na aba exige um App Group.
- **Sem permissão de notificação não há como informar o ID e a senha.** Por isso o botão recusa iniciar e avisa.
- **O seletor é aberto pelo botão interno da `RPSystemBroadcastPickerView`.** Não há API pública para isso; se uma versão do iOS mudar a view, a aba orienta a usar a Central de Controle.
- **O bundle da extensão é `__APP_ID__.broadcast`** e precisa continuar filho do bundle do app: o seletor o procura por esse nome. A assinatura é injetada por quem compila.
- **A extensão tem pouca memória** (limite de cerca de 50 MB). Por isso o quadro sai na metade da resolução, a 10 por segundo; a notificação mostra o consumo.

## Testes

`flutter/test/ios_share_view_test.dart` cobre a tela e os avisos. A transmissão não tem teste automático.
