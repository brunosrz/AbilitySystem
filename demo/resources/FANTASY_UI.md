# Materiais da interface

A cena `res://scenes/ui/components/fantasy_surface.tscn` reúne superfície,
iluminação de seleção e moldura. Os três ColorRects ignoram o mouse.
Use a cena atrás dos controles interativos.

- `fantasy_stone.tres` e `fantasy_wood.tres` usam o mesmo shader com cores e
  padrões diferentes. Duplique o material para criar outras paletas.
- `fantasy_bronze_frame.tres` desenha a moldura em degraus.
- `fantasy_selection.tres` adiciona luz suave. Anime o parâmetro `strength`
  de 0 a 1 e opcionalmente `phase` de 0 a 1 com um AnimationPlayer.
- Ajuste `surface_size` nos materiais para o tamanho do retângulo em pixels.
  Use materiais únicos por instância quando os parâmetros forem animados.

Os materiais são uma base procedural. Texturas e ornamentos desenhados podem
ser adicionados depois como nós TextureRect com Mouse Filter em Ignore.
