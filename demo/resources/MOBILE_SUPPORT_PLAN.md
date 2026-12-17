# Suporte mobile

O jogo exibe os controles de toque em plataformas mobile durante a partida. O layout está em `scenes/ui/mobile/touch_controls.tscn` e usa as imagens Kenney Mobile Controls.

- O joystick esquerdo controla movimento, agachamento e direção vertical.
- Os botões direitos acionam ataque, pulo, dash, corrida, interação e próxima arma.
- A área de mira aceita arraste independente. Soltar a mira volta à direção do personagem.
- A pausa abre o menu global. Os controles são ocultados fora da partida e liberam as entradas ao perder foco.
- O layout considera a área segura do dispositivo e usa a orientação horizontal.

Para testar em desktop, execute o projeto com `-- --touch-controls`. O teste headless de multitouch está em `tests/mobile/test_touch_controls.tscn`.

## Validação em dispositivos

Testar Android e iOS com diferentes proporções, recortes de tela e taxas de atualização. Confirmar multitouch, suspensão e retorno ao aplicativo, latência e conexão online. Os binários nativos do Ability System e os templates de exportação precisam estar disponíveis para cada plataforma.
