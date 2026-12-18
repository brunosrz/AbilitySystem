# Atlas e referências visuais da interface

Os atlas em `source/` são as fontes gráficas compartilhadas da interface. A Godot seleciona suas regiões diretamente para montar os componentes. As imagens em `referencias/` orientam a composição das telas e não são texturas de interface funcionais.

## Atlas

- [Materiais e molduras](source/materiais_molduras.png) reúne superfícies, cantoneiras, vigas e painéis.
- [Controles e HUD](source/controles_hud.png) reúne controles, indicadores, campos e partes de barras.
- [Painéis e botões](source/paineis_botoes.png) reúne painéis, ornamentos e estados de botões.
- [Complementos de interface](source/complementos_interface.png) reúne botões vermelhos, seletor desabilitado, slots claros, faixa de placar, pingente e divisória.

Use `region_rect` com `NinePatchRect` e `StyleBoxTexture`, ou `AtlasTexture` para selecionar regiões usadas por `TextureRect` e outros controles. Meça as regiões e margens nas imagens e preserve as proporções dos ornamentos. O conteúdo e o comportamento da interface permanecem independentes da arte.

## Referências de composição

- [Menu principal](referencias/menu_arena_fighter.png) apresenta um painel central com título em tecido, estandartes laterais e ações verticais. A ação destacada usa dourado e as demais usam madeira escura.
- [Configurações de vídeo](referencias/configuracoes_video_rpg.png) apresenta categorias à esquerda, opções à direita, área de rolagem e ações no rodapé. Pergaminho, madeira e ferro definem a estrutura.
- [Arena e HUD](referencias/arena_medieval_hud.png) apresenta fichas nos cantos superiores, barras, indicadores de vida, inventário e placar central. A composição deve ser adaptada aos dados e à quantidade real de jogadores.

As imagens representam composições visuais. Os nomes, valores, controles, inventário, regras e proporções finais devem corresponder ao jogo e à resolução disponível.
