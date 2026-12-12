# Demo multiplayer do Ability System

Este projeto é uma arena de demonstração 2D para Ability System e Nakama.
A direção atual é um jogo curto de luta em plataformas com quatro participantes.
O jogador pode usar os mesmos assets em quatro personagens coloridos.
A proposta reúne habilidades, partidas online, arenas, contas e persistência local.

Este README explica o estado do protótipo e aponta a especificação planejada.
O documento de design completo está em [GDD.md](GDD.md).
O GDD é a fonte do escopo futuro da demo e de seus critérios de aceite.

## Estado do protótipo

A branch atual contém a arena 2D inicial com quatro personagens de demonstração.
Um jogador local seleciona um personagem com as teclas `1`, `2`, `3` e `4`.
Cada personagem é criado com um `ASComponent` separado.
Cada personagem recebe um conjunto de atributo de vigor separado.
Cada personagem tem a habilidade `Quick Strike` criada como recurso `ASAbility`.
O ataque ativa a animação correspondente quando o Ability System o aceita.
O HUD demonstra seleção, vigor e o resultado da chamada ao Nakama.
O Nakama atual autentica um dispositivo e consulta `demo_server_status`.
Essa chamada confirma a comunicação básica entre cliente e runtime do servidor.

A versão atual ainda não implementa contas por email e senha.
A data de nascimento ainda não é recolhida nem armazenada.
A versão atual ainda não implementa lista de amigos nem convites.
A versão atual ainda não implementa salas públicas ou partidas autoritativas.
A versão atual ainda não contém as cinco arenas do GDD.
A demo inclui o plugin local `PersistentSnapshot`, que grava snapshots simples.
A versão atual ainda não possui a lógica completa de combate e vidas.

Os itens acima são requisitos do projeto futuro, não funcionalidades já entregues.
Use o GDD para acompanhar decisões de produto e etapas de implementação.
Não use screenshots ou a cena inicial como evidência de multiplayer funcional.

A interface oferece somente português brasileiro e inglês.
As mensagens são selecionadas por chaves na tabela `locale/translations.csv`.
Outros idiomas não são incluídos no importador, nas opções ou nas configurações.

## Motor alvo

O alvo definido para a demo é o Godot Engine 4.8 stable oficial.
A versão 4.8 stable foi publicada em 10 de dezembro de 2026.
A referência de download está no [arquivo oficial do Godot 4.8](https://godotengine.org/download/archive/4.8-stable/).
O resumo oficial de mudanças está nas [notas de lançamento do Godot 4.8](https://godotengine.org/releases/4.8/).

A branch atual do protótipo ainda precisa migrar sua configuração do projeto,
seus artefatos GDExtension e seus workflows para o alvo Godot 4.8.
Até essa migração e a validação dos builds terminarem, não declare a branch
como executável validado em Godot 4.8.
O repositório Zyris Engine não é o motor alvo deste jogo.
O GDD registra a migração para o Godot oficial como etapa técnica obrigatória.

A Fundação Godot recebeu da W4 Games tecnologia de portabilidade para consoles.
O comunicado oficial descreve uma fase de transição e lançamento previsto para 2027.
O acesso será destinado a desenvolvedores autorizados pelos fabricantes de console.
Isso não confirma suporte pronto, autorização ou publicação desta demo em consoles.
O plano inicial continua focado em builds de desktop que o CI validar.
Veja o [comunicado da Godot Foundation e W4 Games](https://godotengine.org/article/godot-foundation-receives-donation-of-console-porting-technology-from-w4-games/).

## Abrir o protótipo atual

Faça clone do repositório com seus submódulos:

```sh
git clone --recurse-submodules https://github.com/brunosrz/AbilitySystem.git
```

Para inicializar submódulos em um clone já existente:

```sh
git submodule update --init --recursive
```

Abra `demo/project.godot` no editor Godot da versão usada pelos artefatos atuais.
A GDExtension Ability System precisa estar compilada e disponível no addon.
O SDK Godot do Nakama é mantido no submódulo `demo/vendor/nakama-godot`.
O caminho `demo/addons/com.heroiclabs.nakama` liga o projeto ao addon do SDK.
Importe o projeto antes de executá-lo para gerar os dados de importação de assets.
Use o menu `New Game` para carregar `res://scenes/world.tscn`.

O fluxo de build da demo prepara uma GDExtension antes de importar o projeto.
Verifique os workflows ativos para saber quais builds de engine foram validados.
Não copie binários compilados entre versões diferentes do Godot.
A interface inicial e o sistema de áudio vieram do bootstrap `ui-demo`.
O protótipo mantém o menu existente enquanto substitui a cena do mundo.

## Controles da cena atual

| Tecla      | Ação                                               |
| ---------- | -------------------------------------------------- |
| `1`        | Seleciona Player 1 no quadrante superior esquerdo. |
| `2`        | Seleciona Player 2 no quadrante superior direito.  |
| `3`        | Seleciona Player 3 no quadrante inferior esquerdo. |
| `4`        | Seleciona Player 4 no quadrante inferior direito.  |
| `A` ou `D` | Move horizontalmente o personagem selecionado.     |
| `←` ou `→` | Move horizontalmente o personagem selecionado.     |
| `Space`    | Salta com o personagem selecionado.                |
| `F`        | Tenta ativar a habilidade `Quick Strike`.          |
| `Q`        | Mostra a animação anterior do catálogo.            |
| `E`        | Mostra a animação seguinte do catálogo.            |

A seleção controla qual personagem responde às entradas locais.
As teclas de movimento não controlam os quatro personagens simultaneamente.
A cena atual não envia comandos de movimento para o Nakama.
A consulta de status não cria nem entra em uma sala.

## Integração planejada com Ability System

O GDD mantém quatro componentes `ASComponent` separados durante a partida.
Cada jogador terá seus próprios atributos de vida e estamina.
Cada ação de combate será uma habilidade definida por dados do Ability System.
As habilidades planeadas incluem arco e flecha, espada, katana e ataques próximos.
Cada habilidade consumirá estamina e seguirá recarga e regras de ativação.
O servidor deverá validar custo, cooldown, alcance e estado antes do efeito remoto.
O cliente poderá prever animação, mas não decidir resultado competitivo sozinho.
O Ability System continua responsável pela execução local e pelos sinais visuais.
O runtime TypeScript do Nakama valida as regras autoritativas da partida.
O runtime do Nakama não executa o binário GDExtension do Godot.

## Integração planejada com Nakama

O cadastro e o login utilizarão a autenticação por email do Nakama.
O campo username será o nickname público, sem espaços.
A conta receberá uma data de nascimento no fluxo de primeiro cadastro.
A data não deve ser publicada no perfil ou em `user.metadata`.
O desenho propõe guardar dados pessoais em armazenamento privado controlado pelo servidor.
A política de idade e retenção da data precisa ser definida antes do lançamento.
A senha não será armazenada em arquivos locais do jogo.
A sessão de autenticação será mantida pelo cliente Nakama.

A lista de amigos usará pedidos de amizade do Nakama.
Um pedido enviado só se torna amizade mútua após ser aceito.
Convites para uma sala estarão disponíveis para amigos do jogador.
O menu de sala também permitirá escolher uma sala pública existente.
A partida usará um match autoritativo para proteger regras e estado.
O host poderá escolher o tamanho de lobby e o início da partida.
A lista de partida mostrará arena, modalidade, ocupação e fase do lobby.
O timeout de lobby será de cinco minutos desde sua criação.
O início da partida mostrará a contagem regressiva definida no GDD.
O limite ativo de uma partida será de dez minutos.

As partidas de dois e três participantes serão todos-contra-todos.
As partidas com quatro participantes formarão dois times aleatórios de dois.
Cada personagem terá uma vida inicial e até três respawns adicionais.
Em FFA, vence o último jogador restante ou quem morrer menos no tempo limite.
Em 2x2, vence o último time restante ou aquele com menos mortes somadas.
Os critérios de empate estão detalhados no GDD.

## Plugin PersistentSnapshot

O plugin da demo está em `addons/PersistentSnapshot/`.
O projeto ativa o plugin `PersistentSnapshot` e registra `PersistentServer`.
O resource `Snapshot` expõe os seis campos do sistema do Zyris:
`snapshot`, `metadata`, `tag_slots`, `thumbnail`, `version` e `checksum`.
O autoload salva snapshots em slots locais dentro do diretório `user://`.
Os slots aceitam apenas letras minúsculas, números, hífen e sublinhado.
O limite do nome de slot é 48 caracteres.
Cada gravação escreve um arquivo temporário antes de substituir o slot.
O slot anterior é mantido como um backup `.backup.tres`.
Se o arquivo principal falhar na validação, o servidor tenta ler o backup.
Um checksum SHA-256 detecta corrupção acidental do conteúdo serializado.
O checksum não é assinatura e não protege contra adulteração deliberada.
O sistema oferece sinais para resultado de gravação, leitura e exclusão.
Migrações são registradas com `register_migration()` entre versões do projeto.
Após carregar uma versão antiga, salve novamente o snapshot para persistir a migração.
Os dados aceitos são valores nulos, booleanos, números e strings,
além de arrays e dicionários com chaves string contendo esses mesmos tipos.
Referências a objetos, Nodes e Callables não são aceitas no dicionário principal.
O campo separado `thumbnail` aceita um `Resource` salvo com o resource Snapshot.

Exemplo de uso no código da demo:

```gdscript
var result := PersistentServer.save_snapshot(
    "profile",
    {"nickname": "Fighter", "music_volume": 0.8},
    {"source": "settings_menu"}
)
if result == OK:
    var snapshot := PersistentServer.load_snapshot("profile")
    if snapshot != null:
        print(snapshot.snapshot.get("nickname", ""))
```

As APIs principais são `save_snapshot`, `load_snapshot`, `delete_snapshot`,
`list_slots`, `has_snapshot` e `register_migration`.
As operações da versão inicial são síncronas e devem gravar payloads pequenos.
Não use o plugin para dados pessoais, senhas, tokens ou datas de nascimento.
Não use o snapshot local como fonte oficial do resultado de uma partida.

O `SaveServer` e o `Snapshot` do Zyris servem de referência de arquitetura,
não de código a copiar. O plugin não replica sua thread, serialização de toda
árvore, respawn dinâmico, slots satélite, criptografia ou todas as recuperações.
O estado oficial da partida permanecerá no servidor Nakama.
Um snapshot local nunca poderá restaurar uma partida competitiva concluída.
A conta, lista de amigos e estatísticas online ficarão no serviço de backend.
A senha e a data de nascimento não serão armazenadas em um save local.

## Arte, arenas e colisão planejadas

O GDD especifica cinco arenas com ambientes visuais próprios.
As imagens de fundo serão assets originais gerados para este projeto.
Cada arena terá de três a cinco camadas de paralaxe em PNG transparente.
O número de camadas e a velocidade de deslocamento variam por cenário.
As camadas de fundo não terão colisão e ficarão atrás do plano jogável.
Plataformas e estruturas utilizáveis ficarão no mesmo plano de mundo.
Cada superfície sólida terá collider próprio alinhado à arte.
Decoração não interativa não poderá bloquear movimento ou ataques.
O GDD inclui temas, composição e aceite visual de cada arena.
Os assets ainda não foram gerados nesta mudança documental.

## Catálogo de animações incluído

As animações vêm do pacote de personagem comprado pelo mantenedor.
O catálogo de folhas atual está em `assets/sprites/player/animations.json`.
A demo contém 51 folhas de animação do personagem e 413 quadros.
Os tilesets básicos copiados estão em `assets/tiles/`.
A lista abaixo espelha os nomes normalizados do catálogo.

| Animação                         | Arquivo                        |
| -------------------------------- | ------------------------------ |
| Giro no ar                       | `air_spin.png`                 |
| Arco agachado: puxar e atirar    | `bow_crouch_draw_shoot.png`    |
| Arco agachado: parado            | `bow_crouch_idle.png`          |
| Arco: puxar e atirar             | `bow_draw_shoot.png`           |
| Arco: andar mirando              | `bow_draw_walk.png`            |
| Arco: parado                     | `bow_idle.png`                 |
| Escalar de costas                | `climb_back.png`               |
| Escalar de lado                  | `climb_side.png`               |
| Escalar de lado, versão anterior | `climb_side_legacy.png`        |
| Agachar parado                   | `crouch_idle.png`              |
| Agachar andando                  | `crouch_walk.png`              |
| Investida                        | `dash.png`                     |
| Morte                            | `death.png`                    |
| Dano                             | `hurt.png`                     |
| Parado                           | `idle.png`                     |
| Pulo                             | `jump.png`                     |
| Pulo para a esquerda             | `jump_left.png`                |
| Pulo alternativo                 | `jump_new.png`                 |
| Ataque aéreo de katana           | `katana_air_attack.png`        |
| Atacar e embainhar katana        | `katana_attack_sheathe.png`    |
| Ataques contínuos de katana      | `katana_continuous_attack.png` |
| Katana parada                    | `katana_idle.png`              |
| Ataque correndo com katana       | `katana_run_attack.png`        |
| Correr com katana                | `katana_run.png`               |
| Andar com katana                 | `katana_walk.png`              |
| Aterrissar                       | `land.png`                     |
| Agarrar e escalar borda          | `ledge_climb.png`              |
| Minerar                          | `mining.png`                   |
| Puxar                            | `pull.png`                     |
| Cruzado                          | `punch_cross.png`              |
| Jab                              | `punch_jab.png`                |
| Soco                             | `punch.png`                    |
| Empurrar                         | `push.png`                     |
| Empurrar parado                  | `push_idle.png`                |
| Rolamento rápido                 | `roll_quick.png`               |
| Rolamento lento                  | `roll_slow.png`                |
| Correr                           | `run.png`                      |
| Correr mirando                   | `running_aiming.png`           |
| Correr atirando                  | `running_shooting.png`         |
| Atirar com duas mãos             | `shoot_two_handed.png`         |
| Deslizar                         | `slide.png`                    |
| Ataque de espada                 | `sword_attack.png`             |
| Espada parada                    | `sword_idle.png`               |
| Correr com espada                | `sword_run.png`                |
| Estocada de espada               | `sword_stab.png`               |
| Andar                            | `walk.png`                     |
| Aterrissar na parede, esquerda   | `wall_land_left.png`           |
| Aterrissar na parede             | `wall_land.png`                |
| Deslizar na parede, esquerda     | `wall_slide_left.png`          |
| Deslizar na parede               | `wall_slide.png`               |
| Cortar madeira                   | `woodcutting.png`              |

## Créditos e referências

As sprites foram compradas no pacote publicado por Zegley.
Crédito do pacote: [2D Platformer / Metroidvania Asset Pack](https://zegley.itch.io/2d-platformermetroidvania-asset-pack).
A licença associada à compra deve ser respeitada na distribuição.
O projeto não reivindica autoria das sprites, animações ou tilesets comprados.

O jogo usa [Godot Engine](https://godotengine.org/) como motor alvo.
A extensão nativa utiliza [godot-cpp](https://github.com/godotengine/godot-cpp).
A integração de comportamento usa [LimboAI](https://github.com/limbonaut/limboai).
A infraestrutura online usa [Nakama](https://github.com/heroiclabs/nakama).
O addon para Godot é [Nakama Godot](https://github.com/heroiclabs/nakama-godot).
O bootstrap de interface e áudio veio de [ui-demo](https://github.com/brunosrz/ui-demo).
Esses créditos reconhecem dependências e referências sem transferir autoria.

## Documentação externa consultada

[Arquivo oficial Godot 4.8 stable](https://godotengine.org/download/archive/4.8-stable/).
[Notas oficiais Godot 4.8](https://godotengine.org/releases/4.8/).
[Autenticação e SDK Godot do Nakama](https://heroiclabs.com/docs/nakama/client-libraries/godot/).
[Contas de usuário do Nakama](https://heroiclabs.com/docs/nakama/concepts/user-accounts/).
[Amizades no Nakama](https://heroiclabs.com/docs/nakama/concepts/friends/).
[Partidas autoritativas](https://heroiclabs.com/docs/nakama/concepts/multiplayer/authoritative/).
[Lista de partidas](https://heroiclabs.com/docs/nakama/concepts/multiplayer/match-listing/).
[Parties em tempo real](https://heroiclabs.com/docs/nakama/concepts/parties/).
[Runtime TypeScript do Nakama](https://heroiclabs.com/docs/nakama/server-framework/typescript-runtime/).
[Referência local SaveServer do Zyris](../../ZyrisEngine/doc/classes/SaveServer.xml) se o checkout estiver ao lado deste repositório.
[Referência local Snapshot do Zyris](../../ZyrisEngine/doc/classes/Snapshot.xml) se o checkout estiver ao lado deste repositório.

## Como ler o GDD

O GDD em `demo/GDD.md` descreve o produto final pretendido.
Ele separa requisitos, regras, fluxo de telas, arquitetura e aceite.
Os detalhes numéricos ainda não decididos estão marcados como parâmetros iniciais.
As decisões de idade e retenção de dados devem preceder o cadastro real.
A implementação deve evoluir por etapas e validar os fluxos no servidor.
Os critérios de aceite não significam que o protótipo atual já os cumpre.
