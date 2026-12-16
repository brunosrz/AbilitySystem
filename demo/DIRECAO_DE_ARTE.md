# Direção de arte de Arena Fighter

## Objetivo

Este documento define a linguagem visual do jogo de luta 2D para que personagens, arenas, interface e materiais pareçam pertencer ao mesmo jogo.

O jogo deve parecer uma pequena aventura de fantasia ilustrada, com combate legível e personagens expressivos.

O acabamento busca pintura digital de guache e lápis de cor, com textura de papel sutil e contornos desenhados à mão.

A direção precisa funcionar em telas de navegador, em tamanhos reduzidos e em partidas com até quatro lutadores.

## Leitura visual

- Cada tela deve ter um foco principal claro.
- A silhueta dos lutadores deve continuar legível sobre qualquer arena.
- As plataformas precisam se destacar do fundo sem parecerem elementos de interface.
- Os indicadores de vida, fôlego e equipe devem ser identificados num relance.
- Detalhes decorativos nunca podem esconder colisões, itens ou personagens.
- A imagem deve sugerir um mundo artesanal, acolhedor e fantástico.
- O combate pode ser enérgico sem transformar a tela em uma massa de efeitos.

## Pintura e contorno

- Pintar volumes com pinceladas visíveis, suaves e controladas.
- Usar contornos orgânicos, ligeiramente irregulares e integrados ao volume.
- Variar a espessura do contorno entre silhueta externa e detalhes internos.
- Usar sombra colorida em vez de preto puro para modelar os objetos.
- Reservar linhas escuras para separar formas importantes e melhorar a leitura.
- Aplicar uma granulação fina, sem ruído excessivo em áreas pequenas.
- Manter bordas pintadas e evitar o acabamento de vetor perfeitamente geométrico.
- Evitar aparência fotográfica, plástico 3D e luz de neon.

## Paleta

| Uso               | Família de cores                                   |
| ----------------- | -------------------------------------------------- |
| Sombras profundas | carvão azulado, azul-marinho e grafite frio        |
| Luz ambiente      | creme, âmbar e cobre usados em pequenos pontos     |
| Pedra             | ardósia azulada, cinza frio e calcário             |
| Madeira           | madeira envelhecida em castanho frio e cinza       |
| Vegetação         | sálvia, verde-azulado e musgo                      |
| Água e céu        | azul-petróleo, azul acinzentado e turquesa apagado |
| Acentos de equipe | coral, azul-claro, verde folha e ouro              |
| Interface         | azul-marinho, ardósia, cinza claro e azul-celeste  |

As cores de equipe devem diferenciar jogadores sem alterar a cor-base pintada do cenário.

Modulate nos personagens deve ser moderado; preservamos a luz, a textura e os detalhes da arte original.

Evitar banhos monocromáticos roxos em personagens, plataformas e fundos ao mesmo tempo.

## Luz e atmosfera

- Cada arena deve ter uma fonte de luz principal reconhecível.
- A luz pode vir de um sol baixo, uma forja, lanternas ou cristais.
- Superfícies voltadas para a luz recebem reflexos dourados ou coloridos.
- Sombras de contato ajudam a fixar personagens e objetos no plano de jogo.
- Brilhos mágicos aparecem em poucos lugares e sempre têm uma origem visível.
- Partículas servem para acentuar impacto, coleta e habilidades específicas.
- Não cobrir toda a tela com partículas, névoa ou bloom.
- Usar o contraste com cuidado para manter os elementos de jogo legíveis.

## Materiais

- Madeira deve mostrar tábuas, fibras e variação de cor entre peças.
- Pedra deve ter planos irregulares, rachaduras e bordas gastas.
- Metal pode ter marcas de martelo e reflexos localizados.
- Tecido deve ter dobras que acompanhem o movimento do personagem.
- Cristais podem refratar a luz em pequenas áreas de cor saturada.
- Papel, placas e pergaminhos devem parecer materiais, não retângulos planos.
- Itens colecionáveis devem ter contorno forte e brilho controlado.
- Interfaces podem usar metal, madeira ou papel como moldura, mas sem atrapalhar o texto.

## Composição das arenas

Cada cenário usa três a cinco planos de fundo com profundidade parallax.

O plano de jogo contém plataformas, paredes e construções com colisão real.

Os elementos de primeiro plano podem enquadrar a cena, mas não podem cobrir os lutadores.

O plano mais distante tem pouco contraste e formas grandes.

Os planos intermediários introduzem a identidade do local e repetem motivos de forma discreta.

O plano de jogo tem contraste alto o suficiente para separar plataformas de fundo e cenário.

O primeiro plano usa detalhes e sombras de borda sem criar falsas plataformas.

As cinco arenas devem ter clima, silhueta, iluminação e cores secundárias diferentes.

Cada arena usa três PNGs independentes para o fundo: céu e paisagem distante, estruturas
intermediárias e moldura de primeiro plano. As imagens são ilustrações pintadas, não
formas geométricas de composição. As camadas mantêm o centro da luta livre de detalhes.

O arquivo `platforms.png` contém arte de plataformas separada do fundo. A cena usa
`AtlasTexture` para posicionar os trechos visuais e corpos `StaticBody2D` com formas de
colisão explícitas na mesma altura das superfícies pintadas. Elementos sem colisão nunca
devem parecer uma superfície de jogo.

### Ruínas da Mata

Usar pedra antiga coberta por musgo, raízes, copa de árvores e luz quente filtrada.

As plataformas podem parecer degraus de ruínas ou pontes de madeira.

Reservar espaço livre ao redor de cada ponto de reaparecimento.

### Porto das Lanternas

Usar água azul-petróleo, embarcações distantes, cordas e lanternas de cobre.

Reflexos quentes aparecem na água sem comprometer as bordas das plataformas.

As estruturas precisam sugerir cais, armazéns e pequenas docas.

### Forja Vulcânica

Usar rocha escura, brasa localizada, metal gasto e fumaça distante.

O brilho da lava fica atrás das plataformas e não deve saturar a tela inteira.

As áreas seguras e as regiões de combate devem ser fáceis de distinguir.

### Jardim Suspenso

Usar folhagem em camadas, flores pouco saturadas, pontes e estruturas de pedra.

Luz atravessando folhas dá profundidade sem ocultar os personagens.

As plataformas sugerem terraços construídos e passarelas suspensas.

### Cripta de Cristal

Usar pedra azulada, cristais translúcidos e reflexos ciano discretos.

As formas cristalinas devem apontar para a arena sem imitar plataformas sólidas.

O centro da luta precisa manter contraste entre personagem, cenário e interface.

### Plano de jogo e colisão

As cinco arenas compartilham um piso largo e duas plataformas elevadas, mas variam a
altura e o tema das plataformas laterais. O piso tem um `RectangleShape2D` contínuo;
cada plataforma elevada tem uma forma retangular estreita na face superior pintada.
O cenário distante e as molduras decorativas usam camadas `Parallax2D`, sem colisão.

| Arena               | Plataforma esquerda | Plataforma direita  | Identidade da superfície         |
| ------------------- | ------------------- | ------------------- | -------------------------------- |
| Ruínas da Mata      | baixa               | um pouco mais baixa | laje antiga e ponte com raízes   |
| Porto das Lanternas | nivelada            | nivelada            | doca de madeira e pedra          |
| Forja Vulcânica     | nivelada            | nivelada            | basalto reforçado com metal      |
| Jardim Suspenso     | alta                | baixa               | terraço de pedra e raízes        |
| Cripta de Cristal   | baixa               | alta                | prateleira de calcário e cristal |

Os pontos de reaparecimento ficam no piso principal, fora dos limites das bordas e
distantes o suficiente para evitar sobreposição entre quatro personagens. Os itens
caem sobre uma superfície física; a arte do fundo não determina a altura de coleta.

### Revisão dos arquivos de arena

- `sky.png` é o plano opaco de céu e paisagem distante.
- `far.png` contém estruturas de meio-distância em PNG com transparência.
- `middle.png` contém os detalhes próximos de cenário em PNG com transparência.
- `platforms.png` é uma folha de superfícies pintadas, separada dos planos de fundo.
- `*.tscn` define offsets de parallax, atlas de plataformas e colisões jogáveis.

Os arquivos `foreground.png` temporários foram removidos quando suas funções passaram
para `middle.png`; não mantenha cópias antigas dos placeholders junto dos novos assets.
O panorama base e as duas camadas transparentes devem ter o mesmo enquadramento de
1280×720 após o fator de escala da cena. Ao substituir um PNG, atualize a cena e confira
o alinhamento com o topo das colisões.

## Personagens

- Usar o mesmo conjunto de sprites para os lutadores do jogo.
- Diferenciar equipes com modulate suave, nome e marca visual na interface.
- Posicionar o nome acima da cabeça sem cobrir animações de salto.
- Usar os quadros reais das animações compradas e manter suas proporções.
- Não esticar sprites para preencher espaços nem redesenhar quadros com formas simples.
- Animações de ataque devem antecipar o golpe, mostrar impacto e recuperar a pose.
- Dano, invulnerabilidade e eliminação precisam ter sinais distintos.
- O jogador humano deve ser identificável sem depender apenas da cor.
- Bots podem ter um pequeno selo textual ou ícone de interface.
- Manter silhueta e contraste mesmo com quatro personagens próximos.

## Itens e efeitos

- Armas e itens caídos ficam no plano de jogo e têm colisão de coleta.
- Cada item recebe silhueta própria, cor de destaque e animação curta.
- Uma arma nova mostra seu nome e o comando para equipar.
- A coleta usa som de interface e um brilho breve.
- Habilidades mostram custo, recarga e resultado com cores consistentes.
- Impactos devem apontar para o alvo atingido, não para a câmera.
- Evitar números, partículas ou flashes persistentes sobre a ação.
- As habilidades precisam continuar compreensíveis em tela pequena.

### Pixel art para ícones de itens

Os ícones de equipamentos e itens usam pixel art em uma tela de **128 × 128 pixels**, com fundo transparente. Essa regra se aplica aos ícones de punho, espada, katana, arco, flecha, pistola, picareta e machado; os cenários continuam seguindo a direção pintada descrita neste documento.

- Use uma grade consistente, contornos definidos, paleta limitada e silhueta legível no tamanho do pickup e da HUD.
- Mantenha iluminação, perspectiva e espessura do contorno coerentes entre itens. Não inclua texto, moldura nem efeitos de interface na imagem da arma.
- Quando a ferramenta gerar a arte em resolução maior, converta uma cópia para exatamente 128 × 128 com Pillow e `Image.Resampling.NEAREST`, preservando o canal alpha. Esse filtro evita borrão por interpolação.
- Abra o resultado em tamanho real e ampliado por um fator inteiro com nearest neighbor. Confira dimensões, transparência, contorno, silhueta, detalhes e consistência da grade.
- Nearest neighbor garante tamanho e bordas sem interpolação, mas não reconstrói automaticamente uma grade de pixels coerente. Se os blocos tiverem tamanhos irregulares ou o item perder detalhes, ajuste a arte em uma grade de 128 × 128 ou gere outra versão antes de aprová-la.
- Configure a renderização do ícone no Godot com filtragem nearest para preservar os pixels. Preserve os originais e registre a origem dos assets conforme as restrições de produção.

## Interface para navegador

- Construir telas responsivas para janela estreita e larga.
- Manter o conteúdo principal centralizado e limitar a largura dos formulários.
- Não depender de hover para revelar ações importantes.
- Usar áreas de clique grandes para mouse, toque e controles.
- Dar foco de teclado visível a todos os botões e campos.
- Separar ações primárias, secundárias e destrutivas por hierarquia visual.
- Usar contraste suficiente para texto pequeno e estados desabilitados.
- Mostrar estados de carregamento, erro, sucesso e conexão em texto claro.
- Não deixar mensagens de tradução como chaves visíveis na interface.
- Evitar inputs desalinhados, cortados ou sem rótulo persistente.

### Cartões e botões

- Cartões usam superfícies de azul-marinho e ardósia com borda azul-celeste discreta.
- O texto principal usa creme claro e o texto auxiliar usa cinza quente.
- A ação primária recebe fundo de âmbar ou coral e texto escuro de alto contraste.
- A ação secundária usa fundo escuro e contorno claro.
- Botões têm estado normal, foco, pressionado, ocupado e desabilitado.
- Raio de canto moderado; evitar aparência de painel genérico de aplicação.
- Textura decorativa deve ser sutil e nunca competir com o rótulo.

### Formulários

- Campos de email, senha e apelido têm rótulos sempre visíveis.
- O placeholder complementa o rótulo e não o substitui.
- O campo de senha usa modo secreto e ação de revelar opcional.
- A data de nascimento informa claramente o formato esperado.
- Erros de validação ficam junto ao formulário e preservam o texto digitado.
- Enquanto uma requisição está ativa, desativar envio repetido e mostrar progresso.
- O botão principal de continuação fica visível sem rolagem em telas comuns.
- A opção de jogo local aparece sem exigir email, senha ou apelido remoto.

## Acessibilidade e escala

- A interface precisa funcionar em 1280×720 e em viewport de navegador menor.
- Usar anchors e containers adaptáveis, não posições fixas para formulários.
- Em telas estreitas, reorganizar colunas em vez de cortar conteúdo.
- Usar tamanho de texto legível e espaçamento consistente.
- Não comunicar equipe, erro ou disponibilidade apenas pela cor.
- Respeitar a configuração de escala da interface quando aplicável.
- Manter controles essenciais navegáveis por teclado.
- Testar zoom do navegador e proporções próximas a 16:9 e 4:3.

## Som

- O jogo mantém efeitos curtos de interface.
- O jogo não inclui música até que uma trilha original seja produzida.
- Efeitos de interface começam em volume moderado.
- Feedback sonoro nunca substitui mensagens visuais de confirmação ou erro.

## Restrições de produção

- Não gerar texto, logotipos ou marcas d'água dentro de imagens de cenário.
- Não adicionar conteúdo visual que imite marcas ou personagens de terceiros.
- Assets livres precisam ter origem e licença registradas junto ao jogo.
- Assets comprados devem seguir os termos de licença da compra.
- Imagens geradas devem ser revisadas quanto a artefatos e consistência entre camadas.
- Camadas parallax precisam alinhar horizonte e iluminação.
- Plataformas devem corresponder exatamente à colisão jogável.
- Interface e sprites precisam manter uma escala visual coerente.
- Rejeitar formas geométricas temporárias como arte final de cenários.
- Substituir placeholders antes de declarar a direção de arte completa.

## Revisão de arte

Antes de aprovar uma arena, verificar sua leitura em miniatura.

Confirmar que cada plataforma visível corresponde à colisão configurada.

Confirmar que as quatro cores de equipe continuam legíveis sobre todos os planos.

Confirmar que o fundo mantém profundidade sem competir com a luta.

Confirmar que o ponto de reaparecimento não fica coberto por decoração.

Antes de aprovar um formulário, testar alinhamento, rolagem e teclado em janela estreita.

Antes de publicar novos assets, registrar fonte, licença, arquivos e alterações realizadas.

## Prompt-base para novas ilustrações

Ilustração digital de fantasia para um jogo de luta 2D, pintada à mão com guache e lápis de cor sobre papel granulado. Mostrar uma arena de plataforma com planos bem separados, silhuetas pintadas de pedra, madeira e vegetação, luz quente localizada e sombras azul-marinho e grafite. Composição horizontal ampla, área de combate central desimpedida, plataformas legíveis e cenário com profundidade atmosférica. Contorno orgânico desenhado, pinceladas sutis, materiais táteis e acabamento de livro ilustrado. Sem texto, sem letras, sem logotipo, sem marca d'água, sem fotorrealismo, sem render 3D plástico, sem vetor plano, sem neon, sem excesso de partículas e sem formas geométricas simples como arte final. O plano de jogo deve ser separado do fundo e permitir recorte em camadas transparentes.

## Prompt-base para interface ilustrada

Elementos de interface de fantasia pintados à mão para um jogo de luta 2D, com painéis azul-marinho e ardósia, bordas cinza-azuladas, pequenos detalhes de couro e papel, textura discreta de guache e contorno orgânico. Formas limpas, contraste forte e áreas internas simples para receber texto real do jogo. Sem texto desenhado, sem letras aleatórias, sem logotipo, sem marca d'água, sem brilho neon e sem reduzir a legibilidade.

## Estado atual

As camadas `sky.png`, `far.png` e `middle.png` das cinco arenas foram substituídas por
ilustrações pintadas geradas para este projeto. `sky.png` é opaco; as duas camadas de
parallax usam transparência e mantêm o centro da luta aberto. As cinco folhas
`platforms.png` existentes continuam separadas das pinturas de fundo, e as cenas
preservam suas colisões e posições de jogo.

As novas ilustrações foram geradas em 12 de dezembro de 2026 com a ferramenta de
geração de imagens da OpenAI, seguindo o prompt-base desta direção e prompts específicos
para cada arena e profundidade. Elas não foram baixadas de pacotes externos. A revisão
visual no jogo e o ajuste fino de offsets continuam necessários antes de considerar a
direção de arte finalizada.

As imagens de personagem do pacote comprado permanecem a fonte visual dos lutadores enquanto a arte final é produzida.

A direção de arte define o padrão pretendido, mas sua existência não significa que a
revisão visual final das camadas e plataformas já foi concluída.

Cada substituição de asset precisa preservar colisões, camadas, pontos de reaparecimento e leitura do combate.

## Direção de interface e experiência

A interface acompanha a fantasia ilustrada das arenas. A paisagem estabelece a atmosfera
e a interface oferece uma camada de leitura tranquila. As referências de menus de ação
e de configurações de jogos orientam a hierarquia e a navegação, preservando a identidade
própria de Arena Fighter.

### Composição

- Manter a paisagem visível em toda a tela, com contraste localizado para leitura.
- Usar vidro levemente difuso nos painéis principais. A imagem deve continuar perceptível
  através do vidro, com preenchimento suficiente para ler os textos. A luz suave no alto
  à direita ilumina a paisagem e a borda do vidro na mesma posição.
- Evitar painéis opacos encaixados em outros painéis opacos. Separar grupos por espaço,
  alinhamento e divisórias discretas.
- Reservar superfícies para áreas interativas ou conteúdo que precise de contraste.
- Manter pelo menos 24 unidades de margem nas superfícies principais e 12 nas bordas
  internas dos controles. Alinhar títulos, campos e ações pela mesma grade.
- Nas configurações, organizar categorias à esquerda e valores à direita. Manter as
  ações de voltar e aplicar em uma área própria com botões de largura limitada.

### Cor e estados

- Usar tons neutros de baixa saturação com luminosidade média nas superfícies.
  Evitar violetas ou azuis dominantes. Escolher acentos conforme a cena e a função.
- Usar luz quente discreta e reservar o dourado para ações de destaque. Mostrar o foco atual de forma
  consistente com mouse, teclado e controle.
- Distinguir categoria ativa, foco e estado desabilitado. A categoria ativa permanece
  identificável por um marcador lateral mesmo quando o foco muda.
- Evitar aplicar cores saturadas a todos os controles. Usar texto claro e bordas
  discretas para estados em repouso.

### Movimento e seleção

- Listas de botões e abas usam a mesma linguagem do menu inicial. A seleção cresce
  suavemente em largura e altura durante 0,36 s, com aumento discreto. A tipografia
  mantém tamanho fixo para preservar a nitidez dos caracteres. Os itens vizinhos
  acompanham a mudança de tamanho pelo contêiner.
- Em abas, a categoria ativa conserva o contorno claro e o tamanho ampliado até a
  troca de categoria. O foco de navegação continua visível nos demais itens.
- Usar AnimationPlayer para a transição e garantir navegação por controle e teclado.

### Navegação e acessibilidade

- Toda ação deve ser alcançável por teclado e controle, com ordem de foco previsível.
- Indicar foco por forma e contorno, além da cor.
- Manter títulos curtos, campos rotulados e feedback visível após ações.
- Usar rolagem apenas na região de conteúdo que exceder o espaço disponível.
- Conferir telas em diferentes resoluções e escalas antes de aprovar mudanças visuais.
