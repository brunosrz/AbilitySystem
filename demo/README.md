# Ability System 2D Fighter Demo

Esta demo é uma pequena arena 2D para mostrar o Ability System junto do Nakama.
Ela usa o template de interface existente e acrescenta quatro personagens na tela.
O foco está em exibir recursos do framework, não em entregar um jogo completo.

## Escopo atual

- A arena tem quatro personagens no arranjo visual 2x2.
- Um único jogador local controla um personagem selecionado por vez.
- As teclas `1`, `2`, `3` e `4` selecionam os quatro personagens.
- Os quatro personagens são instâncias independentes de `CharacterBody2D`.
- Cada personagem tem seu próprio nó `ASComponent`.
- Cada `ASComponent` recebe um conjunto de atributos independente.
- Cada personagem recebe a habilidade `Quick Strike` por recurso.
- A habilidade demonstra ativação, custo de vigor e tempo de recarga.
- O sinal `ability_activated` toca a animação de golpe do personagem.
- O sinal `ability_failed` apresenta o motivo retornado pelo componente.
- Os quatro personagens usam as mesmas folhas de animação.
- A propriedade `modulate` diferencia as quatro cópias do personagem.
- O nome de cada personagem aparece acima de sua sprite.
- O catálogo inclui as folhas PNG atualizadas fornecidas com o projeto.
- A tecla `Q` ou `E` percorre o catálogo completo de animações.
- O cliente Nakama autentica uma identidade de dispositivo persistente.
- Após autenticar, o cliente chama o RPC `demo_server_status`.
- A resposta do RPC aparece no HUD para confirmar a comunicação com o servidor.
- O RPC de status não cria partidas nem replica estado de gameplay.
- A arena ainda não tem combate entre jogadores ou sincronização de rede.
- O servidor não recebe posições, ataques ou atributos dos personagens.
- O próximo trabalho de gameplay pode evoluir sobre esta estrutura visual.

## Inicialização

Abra `demo/project.godot` em uma versão Godot compatível com os artefatos do projeto.
A demo precisa do submódulo Nakama inicializado no checkout do repositório.
A pasta `demo/addons/com.heroiclabs.nakama` aponta para o addon do submódulo.
A GDExtension Ability System deve estar compilada antes de iniciar o projeto.
O workflow de CI da demo compila e prepara o binário antes da importação do Godot.
A inicialização de submódulos deve ser feita a partir da raiz do repositório:

```sh
git submodule update --init --recursive
```

No editor, importe o projeto e aguarde o processamento das texturas.
Em seguida, pressione Play para abrir o menu principal já incluído no template.
Escolha `New Game` para entrar na arena de demonstração.
A arena atual é carregada como `res://scenes/world.tscn`.
A cena principal permanece no gerenciador e menu do template de UI.
O conteúdo da arena é montado por `res://scripts/demo_arena.gd`.

## Controles

| Tecla     | Ação                                                        |
| --------- | ----------------------------------------------------------- |
| `1`       | Seleciona Player 1, no quadrante superior esquerdo.         |
| `2`       | Seleciona Player 2, no quadrante superior direito.          |
| `3`       | Seleciona Player 3, no quadrante inferior esquerdo.         |
| `4`       | Seleciona Player 4, no quadrante inferior direito.          |
| `A` / `D` | Move horizontalmente o personagem selecionado.              |
| `←` / `→` | Também move horizontalmente, conforme o mapa do projeto.    |
| `Space`   | Salta com o personagem selecionado quando está no chão.     |
| `F`       | Tenta ativar `Quick Strike` pelo `ASComponent` selecionado. |
| `Q`       | Mostra a animação anterior no catálogo completo.            |
| `E`       | Mostra a animação seguinte no catálogo completo.            |

Somente o personagem selecionado responde ao movimento do jogador.
Os outros três permanecem visíveis no cenário e mantêm seus componentes ativos.
A seleção e o HUD identificam qual componente receberá a próxima ativação.
A animação de locomoção retorna ao repouso depois de uma ação não repetida.
As folhas incluem ações de arco, espada, katana, combate e exploração.
Use `Q` e `E` para inspecionar ações que não são usadas pela arena básica.

## Demonstração do Ability System

A cena cria quatro componentes por meio da classe registrada `ASComponent`.
Cada componente é filho do `CharacterBody2D` que ele controla.
Essa hierarquia acompanha o requisito documentado do componente nativo.
Cada componente recebe um `ASAttributeSet` novo para evitar compartilhar vigor.
O conjunto contém o atributo `Stamina`, iniciado em 100 e limitado a 100.
A habilidade `Quick Strike` é um recurso `ASAbility` criado para cada personagem.
O recurso define uma tag única e uma recarga curta para demonstrar o fluxo.
A habilidade consome quatro pontos de `Stamina` quando a ativação é aceita.
O vigor recupera gradualmente para permitir repetir a demonstração.
A ativação é solicitada com `try_activate_ability_by_resource`.
A referência do recurso evita depender de um catálogo de tags nesta arena.
O sinal `ability_activated` seleciona a animação `punch_jab`.
O sinal `ability_failed` permite exibir a falha retornada pelo framework.
O HUD lê o valor atual de `Stamina` do conjunto do personagem selecionado.
Os dados de Ability System não são enviados ao servidor nesta etapa.
A demo não declara balanceamento, dano, defesa ou vitória de combate.
A demo não inclui uma lógica de jogo completa nem uma campanha.

## Demonstração do Nakama

O addon oficial Nakama Godot fica em `demo/vendor/nakama-godot`.
O link `demo/addons/com.heroiclabs.nakama` o disponibiliza ao projeto Godot.
O autoload `Nakama` usa as configurações da seção `[nakama]` do projeto.
Por padrão, host local é `127.0.0.1`, porta `7350` e esquema `http`.
A chave `defaultkey` é a chave pública padrão esperada pela configuração local.
O ID de dispositivo é gravado no diretório de dados do usuário do Godot.
Na primeira execução, o cliente autentica o dispositivo no servidor configurado.
A mesma identidade é reutilizada em inicializações futuras deste usuário local.
Depois da autenticação, a demo chama `demo_server_status` uma vez.
O runtime do servidor retorna nome do serviço e versão do runtime.
A resposta exibida comprova autenticação e chamada HTTP do cliente ao servidor.
Se o servidor estiver indisponível, o HUD informa que a conexão está offline.
A ausência do servidor não bloqueia a exploração local das animações ou da arena.
O endereço e a porta podem ser alterados na seção `[nakama]` do projeto.
Em implantação pública, configure o endpoint HTTPS do servidor em vez do endereço local.
Não coloque chaves administrativas ou credenciais secretas em um projeto cliente.
Esta etapa não cria socket, matchmaking, grupo ou sala autoritativa.
Esta etapa não sincroniza movimento, habilidade, vigor nem estado de personagem.
A demonstração de partidas multiplayer será implementada em uma etapa separada.

## Personagens e arena

O fundo é desenhado em tons escuros para destacar as sprites coloridas.
As linhas do cenário e os limites dos dois pisos ajudam a ler os quadrantes.
Cada piso tem uma colisão estática e cada personagem usa um corpo cinemático.
Os limites horizontais impedem que um personagem atravesse para o outro quadrante.
A arena tem dois níveis visuais com duas posições iniciais em cada nível.
As cores de modulação são azul, coral, verde e amarelo.
Os quatro usam o mesmo `SpriteFrames` para manter o conteúdo consistente.
O catálogo carregado é dividido em quadros pelo tamanho definido em JSON.
O arquivo `assets/sprites/player/animations.json` guarda as dimensões e cadência.
O catálogo inclui 51 folhas de animação e 413 quadros individuais.
Os GIFs de prévia não são duplicados no jogo, pois as folhas PNG são a fonte.
A sprite de morte é medida como quadros 48x48, conforme os pixels do arquivo.
As ações com quadros 80x64 e 96x48 conservam a largura original de cada quadro.
Os dois tilesets ficam em `assets/tiles` para uso em futuras variações da arena.

## Catálogo de animações incluídas

Os nomes seguintes correspondem às entradas do catálogo JSON da demo.
Cada folha é copiada do pacote atualizado indicado na seção de créditos.

| Animação                  | Arquivo incluído               | Quadros |
| ------------------------- | ------------------------------ | ------: |
| Air Spin                  | `air_spin.png`                 |       6 |
| Bow Crouch Draw and Shoot | `bow_crouch_draw_shoot.png`    |      10 |
| Bow Crouch Idle           | `bow_crouch_idle.png`          |      12 |
| Bow Draw and Shoot        | `bow_draw_shoot.png`           |      11 |
| Bow Draw Walk             | `bow_draw_walk.png`            |       8 |
| Bow Idle                  | `bow_idle.png`                 |      15 |
| Climb Back                | `climb_back.png`               |       4 |
| Climb Side                | `climb_side.png`               |       4 |
| Climb Side Legacy         | `climb_side_legacy.png`        |       4 |
| Crouch Idle               | `crouch_idle.png`              |      10 |
| Crouch Walk               | `crouch_walk.png`              |      10 |
| Dash                      | `dash.png`                     |       9 |
| Death                     | `death.png`                    |      10 |
| Hurt                      | `hurt.png`                     |       4 |
| Idle                      | `idle.png`                     |      10 |
| Jump                      | `jump.png`                     |       3 |
| Jump Left                 | `jump_left.png`                |       6 |
| Jump New                  | `jump_new.png`                 |       6 |
| Katana Air Attack         | `katana_air_attack.png`        |       9 |
| Katana Attack Sheathe     | `katana_attack_sheathe.png`    |      10 |
| Katana Continuous Attack  | `katana_continuous_attack.png` |       9 |
| Katana Idle               | `katana_idle.png`              |      15 |
| Katana Run Attack         | `katana_run_attack.png`        |       8 |
| Katana Run                | `katana_run.png`               |       8 |
| Katana Walk               | `katana_walk.png`              |      10 |
| Land                      | `land.png`                     |       9 |
| Ledge Climb               | `ledge_climb.png`              |       5 |
| Mining                    | `mining.png`                   |      11 |
| Pull                      | `pull.png`                     |       6 |
| Punch Cross               | `punch_cross.png`              |       7 |
| Punch Jab                 | `punch_jab.png`                |      10 |
| Punch                     | `punch.png`                    |       8 |
| Push                      | `push.png`                     |      10 |
| Push Idle                 | `push_idle.png`                |       8 |
| Roll Quick                | `roll_quick.png`               |       7 |
| Roll Slow                 | `roll_slow.png`                |      11 |
| Run                       | `run.png`                      |       8 |
| Running Aiming            | `running_aiming.png`           |       8 |
| Running Shooting          | `running_shooting.png`         |       8 |
| Shoot Two Handed          | `shoot_two_handed.png`         |      10 |
| Slide                     | `slide.png`                    |       8 |
| Sword Attack              | `sword_attack.png`             |       6 |
| Sword Idle                | `sword_idle.png`               |      10 |
| Sword Run                 | `sword_run.png`                |       8 |
| Sword Stab                | `sword_stab.png`               |       7 |
| Walk                      | `walk.png`                     |       8 |
| Wall Land Left            | `wall_land_left.png`           |       6 |
| Wall Land                 | `wall_land.png`                |       6 |
| Wall Slide Left           | `wall_slide_left.png`          |       3 |
| Wall Slide                | `wall_slide.png`               |       3 |
| Woodcutting               | `woodcutting.png`              |      11 |

## Assets e créditos

As folhas de personagem foram adquiridas pelo mantenedor deste projeto.
O conteúdo original pertence ao artista e vendedor Zegley, conforme a licença da compra.
O projeto inclui uma cópia local otimizada para leitura pelo Godot.
A distribuição desta demo deve respeitar os termos da licença do pacote adquirido.
Crédito do pacote: [2D Platformer / Metroidvania Asset Pack](https://zegley.itch.io/2d-platformermetroidvania-asset-pack).
O projeto não reivindica autoria dos personagens, animações ou tilesets do pacote.
Os tilesets incluídos são `background_tilemap.png` e `basic_tilemap.png`.

Godot Engine é o motor que executa o projeto e importa as cenas e sprites.
Site do Godot: [godotengine.org](https://godotengine.org/).
O binário GDExtension do Ability System é compilado com godot-cpp.
Repositório: [godotengine/godot-cpp](https://github.com/godotengine/godot-cpp).
LimboAI integra-se ao Ability System e mantém seus créditos próprios.
Repositório: [limbonaut/limboai](https://github.com/limbonaut/limboai).
SoundSys e os menus de interface vêm da estrutura de UI usada como bootstrap.
Repositório do template de interface: [brunosrz/ui-demo](https://github.com/brunosrz/ui-demo).
Essas referências identificam os projetos usados, não uma transferência de autoria.

O servidor de exemplo usa Nakama, mantido pela Heroic Labs.
Repositório: [heroiclabs/nakama](https://github.com/heroiclabs/nakama).
O cliente Godot é o addon oficial Nakama Godot.
Repositório: [heroiclabs/nakama-godot](https://github.com/heroiclabs/nakama-godot).
Documentação do cliente: [Nakama client libraries for Godot](https://heroiclabs.com/docs/nakama/client-libraries/godot/).
O repositório principal também reconhece Godot C++ e LimboAI nos créditos gerais.
A demo preserva os créditos e as licenças desses projetos de dependência.
O conteúdo do Ability System permanece sob a licença indicada na raiz.

## Pastas importantes

- `assets/sprites/player/`: as 51 folhas e o manifesto de animações.
- `assets/tiles/`: os dois tilesets básicos do pacote adquirido.
- `scenes/world.tscn`: ponto de entrada da arena dentro do template.
- `scripts/demo_arena.gd`: criação da arena, atores, controles e HUD.
- `addons/ability_system/`: distribuição GDExtension do Ability System.
- `vendor/nakama-godot/`: submódulo do cliente Godot oficial do Nakama.
- `addons/com.heroiclabs.nakama`: caminho usado pelo autoload do cliente.
- `../server/`: runtime de exemplo e configuração Docker do Nakama.
- `export_presets.cfg`: presets de exportação mantidos no projeto.

## Servidor local

O runtime de exemplo está em `../server` na raiz do checkout.
Ele é um módulo TypeScript carregado pelo servidor Nakama.
O RPC `demo_server_status` exige uma sessão autenticada.
Ele retorna apenas identificadores públicos de serviço e versão.
Não há persistência de partidas ou dados de jogadores nesta etapa.
Não há API para alterar estados dos personagens no servidor.
A configuração de execução local está junto dos arquivos de infraestrutura do servidor.
Use o fluxo documentado do servidor para iniciar Docker e carregar o runtime.
Depois, volte à demo e pressione New Game para consultar o serviço.
Sem Docker ou servidor configurado, o jogo continua localmente disponível.

## Builds e publicação

O workflow do repositório prepara os artefatos da GDExtension para a demo.
Os binários devem corresponder à versão de Godot configurada no projeto.
A importação de assets deve ocorrer com os arquivos do submódulo inicializados.
Os presets de exportação cobrem os alvos definidos no arquivo versionado.
A publicação de um build da demo não representa um jogo completo.
A publicação do servidor não substitui a implantação e configuração de infraestrutura.
Consulte os workflows ativos antes de presumir uma plataforma de exportação.
As plataformas devem ser descritas apenas quando existirem artefatos validados.

## Próximas etapas possíveis

- Desenhar uma sala de partida persistente no Nakama.
- Definir o modelo autoritativo do estado dos quatro personagens.
- Escolher como comandos locais serão enviados ao servidor.
- Decidir como reconciliar movimento e animações entre clientes.
- Separar autenticação do dispositivo de uma conta de jogador persistente.
- Modelar cooldown e atributos que precisam ser replicados.
- Adicionar testes do runtime para validação de partidas.
- Adicionar testes da integração cliente-servidor.
- Definir como a demo exibe a conexão e a latência da partida.
- Completar os controles depois que o escopo de gameplay for definido.

Essas ideias não estão implementadas nesta versão.
Elas não devem ser tratadas como recursos já disponíveis.
Esta página descreve o estado presente dos arquivos da demo.
