# Direção de arte de Arena Fighter

## Identidade

Arena Fighter é um jogo de luta 2D em plataformas. A direção visual combina pixel art de fantasia, arenas com profundidade e interface de madeira, ferro e pergaminho. A prioridade é reconhecer lutadores, superfícies jogáveis e informações da partida em movimento.

A referência visual enviada com esta revisão serve como alvo de direção, não como sprites prontos. A interface atual ainda é um protótipo com texturas de carvalho e molduras simples. Cantoneiras, placas ornamentadas e acabamento dourado da referência permanecem propostas.

## Composição e hierarquia

- Manter o centro da arena livre para combate. Cenário distante tem menos contraste que plataformas e lutadores.
- Usar uma fonte de luz coerente por arena. Separar a silhueta do personagem do fundo com contorno escuro.
- HUD compacto nos cantos, cronômetro no alto e mensagens temporárias longe dos lutadores.
- Menus usam títulos claros, ações principais evidentes e espaço entre grupos. Configurações agrupam categorias à esquerda e controles à direita.
- Reservar ornamentos para cantos, títulos e estados importantes. O texto precisa permanecer legível em resolução reduzida.

## Paleta de referência

| Função                  | Cor     |
| ----------------------- | ------- |
| Fundo claro             | #F4E1C4 |
| Base bege               | #E6C99F |
| Painel                  | #CDAA7E |
| Madeira                 | #8B5E3C |
| Madeira escura          | #593F2E |
| Borda clara             | #F8E9C8 |
| Borda                   | #D7B27C |
| Borda escura            | #A67B4D |
| Ferro                   | #6C7887 |
| Ferro escuro            | #3F4954 |
| Vermelho de ação/equipe | #D84A4A |
| Azul de ação/equipe     | #3B7BFF |
| Ouro de destaque        | #F2C14E |
| Sucesso                 | #6EE07A |
| Aviso                   | #F2A33C |
| Perigo                  | #E85D5D |
| Informação              | #5DA9F2 |
| Desabilitado            | #8E8E8E |
| Texto claro             | #FFF7E6 |
| Texto secundário claro  | #E2D4B8 |
| Texto escuro            | #2B2118 |

São cores de partida para a produção artística. Ajustar contraste sobre a textura final e acompanhar cor com ícone, texto ou forma quando comunicar estado ou equipe.

## Materiais e componentes

- **Pergaminho:** bege quente com textura irregular de baixo contraste. Área sob texto deve permanecer tranquila.
- **Madeira:** veios, nós discretos, lascas e variação localizada de luz. Molduras grossas de carvalho escuro nas placas principais.
- **Ferro:** cantoneiras e rebites com reflexos localizados, sombras inferiores e silhueta legível.
- **Ouro:** seleção e ações primárias. Usar brilho contido e contorno ou forma distinta para foco.
- **HUD:** moldura escura de madeira e ferro, barras de vida vermelhas e estamina dourada, ícones de equipamento legíveis.
- **Títulos:** placas escuras ou faixas vermelhas com texto claro. Evitar competir com os valores e ações.
- **Equipes:** combinar cor com identificação textual ou símbolo. Verificar leitura de quatro participantes simultâneos.

## Interação e acessibilidade

| Estado          | Tratamento proposto                                |
| --------------- | -------------------------------------------------- |
| Normal          | Superfície bege, texto escuro e moldura de madeira |
| Hover           | Luz localizada na superfície                       |
| Foco            | Contorno dourado integrado, sem borda duplicada    |
| Categoria ativa | Ouro e indicador persistente, independente do foco |
| Pressionado     | Sombra e superfície rebaixada                      |
| Desabilitado    | Saturação reduzida e texto legível                 |
| Ação destrutiva | Vermelho e confirmação quando necessária           |

Usar navegação previsível por teclado, mouse e gamepad. Manter rótulos visíveis e contraste de texto verificável sobre os pontos mais claros e escuros da textura. Evitar recorte de botões durante animações e rolagem. Voltar e Aplicar têm largura limitada e alinhamento consistente.

## Arenas

As cinco arenas são Ruínas da Mata, Porto das Lanternas, Forja Vulcânica, Jardim Suspenso e Cripta de Cristal. Os arquivos em `assets/arenas/` separam céu, planos de cenário e superfícies jogáveis. As cenas em `scenes/arenas/` definem a composição e as colisões.

- Ruínas da Mata usa pedra coberta por musgo, raízes e folhagem.
- Porto das Lanternas usa água, docas e luz quente de lanternas.
- Forja Vulcânica usa rocha escura, metal e brasa localizada.
- Jardim Suspenso usa terraços, raízes e vegetação em camadas.
- Cripta de Cristal usa pedra fria e cristais com reflexos controlados.

Manter plataformas e colisões alinhadas. Decoração de fundo não deve parecer uma superfície sólida. Verificar pontos de reaparecimento, silhuetas e iluminação em cada cena.

## Personagens e itens

Os lutadores usam sprites e animações do pacote de personagem. Preservar a grade de pixels e as proporções. Usar modulação de cor moderada, contorno escuro e nomes legíveis para distinguir participantes. Armas e pickups precisam de silhueta própria e indicação de coleta. Efeitos de impacto e habilidades devem apontar para a ação sem ocultar a luta.

## Produção e implementação

Usar texturas pixel art com filtragem nearest. Para painéis, separar cantos, bordas e centro repetível com StyleBoxTexture de nove regiões. Conferir emendas, escala dos pixels e espaço para texto. Materiais e modulação podem variar por estado. Validar telas no Godot em diferentes escalas e com mouse, teclado e gamepad.

O tema compartilhado está em `resources/theme.tres`, os estilos em `resources/pixel_*.tres` e as texturas atuais em `assets/ui/wood/`. Os assets Kenney estão organizados em `assets/ui/kenney/`, com informações de licença junto ao pacote. Registrar origem e licença de novos arquivos.

## Revisão visual

Conferir cenas de menu, configurações, conta, partida e resultado em tamanho real e reduzido. Testar foco, seleção, hover, estados desabilitados, contraste, rolagem e navegação. Comparar a referência com capturas do jogo e registrar diferenças antes de aprovar a arte final.
