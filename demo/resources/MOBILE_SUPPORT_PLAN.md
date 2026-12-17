# Suporte mobile

Planejamento para uma futura implementação.

- Usar os elementos do pacote Kenney Mobile Controls como base visual dos controles de toque.
- Reservar o lado esquerdo para um joystick analógico virtual e o direito para pulo, ataque e dash. Adicionar mira independente e acesso à pausa.
- Encaminhar os valores ao InputMap existente, com identificação por toque para permitir movimento e ataque simultâneos. Liberar entradas ao perder foco ou interromper um toque.
- Respeitar a área segura, orientação horizontal, diferentes proporções e escala configurável. Exibir dicas de toque em dispositivos com controles virtuais ativos.
- Validar em aparelhos Android e iOS com diferentes taxas de atualização, tamanhos de tela e combinações de multitouch. Medir latência e consumo antes de definir o desempenho mínimo.
