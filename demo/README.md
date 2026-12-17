# Arena Fighter — jogo local e multiplayer

Arena Fighter é um jogo de luta 2D em arenas, integrado ao Ability System e ao Nakama.
A direção atual é um jogo curto de luta em plataformas com quatro participantes.
O jogador pode usar os mesmos assets em quatro personagens coloridos.
A proposta reúne habilidades, partidas online, arenas, contas e persistência local.

Este README descreve o protótipo local e online em desenvolvimento.
O documento de design completo está em [GDD.md](GDD.md).
A direção visual está em [DIRECAO_DE_ARTE.md](DIRECAO_DE_ARTE.md).
O GDD mantém as regras de produto e os critérios de aceite.

O menu oferece partida local sem cadastro e partida online com conta Nakama.
A partida local permite 1x1 ou 2x2 contra bots dirigidos pelo LimboAI.
A partida online exige conta e sala; o perfil não é necessário para o modo local.
As partidas não são salvas como estado reabrível; somente os resultados ficam no histórico.

## Estado do protótipo

A branch inclui cadastro e login por email e senha via Nakama.
O cadastro recebe nickname sem espaços e data de nascimento.
O runtime valida o nickname e mantém a data em armazenamento privado.
O cliente permite enviar, aceitar e recusar pedidos, remover amigos, bloquear usuários e acompanhar presença online de amigos aceitos.
O lobby filtra salas públicas por lotação e arena, cria salas e envia convites.
O match Nakama controla prontidão, início e timeout do lobby.
O runtime valida movimento, salto, custo de estamina, dano e respawns.
Partidas de quatro participantes recebem dois times aleatórios.
Partidas de dois e três participantes são todos-contra-todos.
Cinco cenas de arena usam planos de cenário e plataformas com colliders.
`scenes/actors/player_fighter.tscn` define o corpo e a placa de nome do lutador.
`scenes/actors/weapon_pickup.tscn` define coleta física de arco e katana.
O modo local instancia quatro lutadores, um humano e bots conforme 1x1 ou 2x2.
Cada lutador tem ASComponent, vida, estamina, habilidades, custos, cues e efeitos.
Drops coletados liberam habilidades e entram no inventário da partida.
O plugin `PersistentSnapshot` grava histórico local e sincroniza o histórico online com Nakama.

O runtime TypeScript contém chamadas para persistir e recuperar Snapshot privado por conta.
O typecheck TypeScript e os testes locais são executados pelo workflow do servidor.
O teste de integração espera um Nakama ativo, mas não foi executado localmente.
Esta máquina não tem Docker para subir Nakama e PostgreSQL.
A GDExtension precisa ser compilada antes de abrir a cena de luta.
Sem a biblioteca nativa, Godot não registra `ASComponent`.
Não considere o fluxo online validado ponta a ponta até testar Nakama e dois clientes.

A interface oferece somente português brasileiro e inglês.
As mensagens são selecionadas por chaves na tabela `locale/translations.csv`.
Outros idiomas não são incluídos no importador, nas opções ou nas configurações.

## Motor alvo

O alvo definido para o jogo é o Godot Engine 4.8 stable oficial.
A versão 4.8 stable foi publicada em 10 de dezembro de 2026.
A referência de download está no [arquivo oficial do Godot 4.8](https://godotengine.org/download/archive/4.8-stable/).
O resumo oficial de mudanças está nas [notas de lançamento do Godot 4.8](https://godotengine.org/releases/4.8/).

O projeto declara Godot 4.8 stable como versão alvo.
A configuração e os binários GDExtension precisam corresponder à API 4.8.
Builds nativos e exportações ainda precisam ser validados pelos workflows.
O repositório Zyris Engine não é o motor alvo deste jogo.
O GDD registra a migração para o Godot oficial como etapa técnica obrigatória.

A Fundação Godot recebeu da W4 Games tecnologia de portabilidade para consoles.
O comunicado oficial descreve uma fase de transição e lançamento previsto para 2027.
O acesso será destinado a desenvolvedores autorizados pelos fabricantes de console.
Isso não confirma suporte pronto, autorização ou publicação deste jogo em consoles.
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

Abra `demo/project.godot` no editor Godot 4.8 stable.
A GDExtension Ability System precisa estar compilada e disponível no addon.
O SDK Godot do Nakama é mantido no submódulo `demo/vendor/nakama-godot`.
O caminho `demo/addons/com.heroiclabs.nakama` liga o projeto ao addon do SDK.
Importe o projeto antes de executá-lo para gerar os dados de importação de assets.
Use `Um jogador` para uma partida local sem conta ou `Jogar online` para o fluxo Nakama. A conta também está disponível nas opções.
No modo online, faça cadastro ou login antes de abrir o lobby Nakama.
A cena `res://scenes/world.tscn` carrega o mapa escolhido e instancia os lutadores.
O botão de resultado retorna à seleção local ou ao lobby online pela pilha de cenas.

O fluxo de build do jogo prepara uma GDExtension antes de importar o projeto.
Verifique os workflows ativos para saber quais builds de engine foram validados.
Não copie binários compilados entre versões diferentes do Godot.
A interface inicial e o sistema de áudio vieram do bootstrap `ui-demo`.
O protótipo mantém o menu existente enquanto substitui a cena do mundo.

## Controles da partida online

| Tecla      | Ação                                       |
| ---------- | ------------------------------------------ |
| `A` ou `D` | Move o personagem local.                   |
| `←` ou `→` | Move o personagem local.                   |
| `Space`    | Salta.                                     |
| `F`        | Usa o ataque corpo a corpo `Quick Strike`. |
| `E`        | Dispara uma flecha após coletar o arco.    |
| `Q`        | Usa a katana após coletá-la.               |

O servidor continua sendo a fonte de verdade para posições e resultados.
O cliente envia comandos de movimento ao match autoritativo.
No modo local, o teclado controla o jogador humano; os oponentes usam LimboAI.
O botão `F` usa espada inicial; arcos e katanas desbloqueiam após coleta de drops.
As partidas locais também registram resultado, duração, mortes e respawns restantes.

## Ability System e combate

O GDD mantém quatro componentes `ASComponent` separados durante a partida.
Cada participante tem vida, estamina e respawns no estado do match server.
`Quick Strike` e arco e flecha são recursos `ASAbility` no cliente.
O `ASComponent` valida o custo local e inicia sinais e animações.
O servidor valida novamente o custo, intervalo e alvo de cada ataque.
Ataques corpo a corpo exigem proximidade; flechas têm alcance maior.
O runtime Nakama não executa o binário GDExtension do Godot.

## Nakama: conta, lobby e match

A tela usa autenticação por email do Nakama para cadastro e login.
O campo username é o nickname público, sem espaços.
O runtime guarda a data de nascimento em armazenamento privado do usuário.
A data não é publicada no perfil nem em `user.metadata`.
A política de idade, retenção e exclusão precisa ser definida antes do lançamento.
A senha não será armazenada em arquivos locais do jogo.
A sessão de autenticação será mantida pelo cliente Nakama.

O cliente permite enviar pedidos de amizade, aceitar, recusar, remover e bloquear.
Convites são enviados apenas a amigos aceitos; o destinatário pode aceitar ou recusar.
O lobby lista salas públicas com filtros de capacidade e arena e aceita convite privado.
O host escolhe arena, privacidade e capacidade de 2, 3 ou 4 participantes.
Todos marcam ou desmarcam pronto; somente o host inicia quando todas as vagas estão prontas.
O lobby expira em cinco minutos; a partida encerra após dez minutos.

As partidas de dois e três participantes serão todos-contra-todos.
As partidas com quatro participantes formarão dois times aleatórios de dois.
Cada personagem tem uma vida inicial e até três respawns adicionais.
Em FFA, vence o último jogador restante ou quem morrer menos no tempo limite;
empates usam respawns restantes e depois são registrados como empate.
Em 2x2, vence o último time restante ou aquele com menos mortes somadas;
empates usam respawns restantes.
Os critérios de empate estão detalhados no GDD.

## Deploy do Nakama na AWS

O workflow `.github/workflows/nakama-server.yml` testa o runtime TypeScript e a imagem
Docker em pull requests. O deploy de produção roda depois do merge quando as mudanças
atingem `server/`, `demo/`, `deps.env` ou o próprio workflow na branch `main`/`master`.
Também pode ser iniciado manualmente com `workflow_dispatch` na branch de produção.

O job de deploy espera os testes do runtime, a compilação do container e a integração
Nakama/PostgreSQL. Ele publica uma imagem imutável no ECR e envia a atualização à EC2
por AWS Systems Manager. O workflow usa OIDC e não requer chave AWS estática no GitHub.

Configure no ambiente GitHub `production`:

- Secret `AWS_DEPLOY_ROLE_ARN`: role IAM confiável para OIDC do repositório.
- Variable `AWS_REGION`: região onde ficam ECR e a instância, por exemplo `us-east-2`.
- Variable `AWS_ECR_REPOSITORY`: nome do repositório de imagens do Nakama.
- Variable `AWS_EC2_INSTANCE_ID`: instância EC2 gerenciada pelo SSM.

A instância precisa estar online no Systems Manager, ter acesso ao ECR e conter
`/opt/ability-system-nakama/deploy-instance.sh` e sua configuração de produção. Os
valores desses secrets e variables não devem ser registrados no repositório. Execuções
de pull request validam build e testes, mas não alteram o servidor de produção.

## Plugin PersistentSnapshot

O plugin do jogo está em `addons/PersistentSnapshot/`.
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

Exemplo de uso no código do jogo:

```gdscript
var result := PersistentServer.save_snapshot(
    "profile",
    {"nickname": "Fighter", "sfx_volume": 0.8},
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
O histórico local do jogo guarda arena, duração, resultado, mortes e respawns restantes,
sem email, data de nascimento, senha ou token. No modo online, o Nakama mantém cópia
privada do mesmo resource serializado por meio dos RPCs `game_save_snapshot` e
`game_load_snapshot`. O modo local não cria sessão e não faz chamadas de rede.

O `SaveServer` e o `Snapshot` do Zyris servem de referência de arquitetura,
não de código a copiar. O plugin não replica sua thread, serialização de toda
árvore, respawn dinâmico, slots satélite, criptografia ou todas as recuperações.
O estado oficial da partida permanecerá no servidor Nakama.
Um snapshot local nunca poderá restaurar uma partida competitiva concluída.
A conta, lista de amigos e estatísticas online ficarão no serviço de backend.
A senha e a data de nascimento não serão armazenadas em um save local.

## Arte, arenas e colisão

As cenas jogáveis das arenas estão em `scenes/arenas/`.
O projeto contém cinco arenas para o protótipo.
Cada cenário instancia uma cena própria e separa céu, planos de cenário e plataformas PNG.
As camadas visuais usam `Parallax2D` com velocidades diferentes.
As plataformas ficam no plano principal e têm colliders no cliente.
O runtime também replica as alturas de plataforma para simular pousos autoritativos.
Os temas são floresta em ruínas, porto, forja vulcânica, jardim suspenso e cripta.

## Catálogo de animações incluído

As animações vêm do pacote de personagem comprado pelo mantenedor.
O catálogo de folhas atual está em `assets/sprites/player/animations.json`.
O jogo contém 51 folhas de animação do personagem e 413 quadros.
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

## Música e efeitos sonoros

O pacote de música foi removido do jogo e não há bus nem controle de música na interface.
Os efeitos de interface continuam disponíveis pelo autoload `SoundSys`.
O volume geral começa em 50%; o slider de efeitos controla o bus `SFX` separadamente.
A próxima trilha será composta para este jogo e não reaproveitará a biblioteca anterior.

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

A direção visual e a paleta de referência estão em [DIRECAO_DE_ARTE.md](DIRECAO_DE_ARTE.md). O suporte de toque e a validação pendente estão descritos em [MOBILE_SUPPORT_PLAN.md](resources/MOBILE_SUPPORT_PLAN.md).
