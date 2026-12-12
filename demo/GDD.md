# GDD — Demo multiplayer do Ability System

## 1. Ficha do projeto

| Campo                  | Definição                                                                       |
| ---------------------- | ------------------------------------------------------------------------------- |
| Nome de trabalho       | Ability System 2D Fighter Demo                                                  |
| Gênero                 | Arena de luta 2D em plataformas                                                 |
| Propósito              | Demonstrar Ability System, Nakama e persistência em GDScript                    |
| Motor alvo             | Godot Engine 4.8 stable oficial                                                 |
| Backend                | Nakama com runtime autoritativo em TypeScript                                   |
| Jogadores por partida  | 2, 3 ou 4                                                                       |
| Duração máxima         | 10 minutos após a contagem regressiva                                           |
| Espera máxima do lobby | 5 minutos desde sua criação                                                     |
| Estado deste documento | Especificação planejada; itens não marcados como atuais não estão implementados |

## 2. Visão do produto

A demo é uma pequena luta online que apresenta as capacidades do Ability System.
Ela deve ser fácil de entender em uma partida curta e demonstrável.
O jogador cria uma conta, encontra amigos, escolhe uma sala e entra na arena.
Cada participante controla um personagem com ataques, vida, estamina e respawns.
A demo contém cinco arenas visualmente distintas com geometria jogável própria.
Nakama controla contas, amizades, convites, salas e regras autoritativas online.
Godot 4.8 executa as cenas, a interface, a física local e os assets 2D.
Ability System organiza a ativação, o custo e a apresentação local das habilidades.
O plugin local `PersistentSnapshot` oferece snapshots simples em GDScript.
Ele grava slots locais, mantém um backup, verifica checksum e aceita migrações.
Ele não salva estado completo de cenas nem substitui persistência do Nakama.

## 3. Princípios de design

A demo prioriza uma partida curta e legível em vez de muitas mecânicas.
Cada recurso visual deve ajudar a explicar o Ability System ou o multiplayer.
Toda regra competitiva deve ser validada pelo servidor Nakama.
O cliente pode mostrar animações imediatamente, mas não decide o resultado final.
Os assets de fundo e arena devem ser originais e produzidos para este projeto.
As cinco arenas compartilham controles, escala de personagem e leitura de combate.
O sistema local de save não substitui a persistência oficial do backend.
Os dados pessoais não são expostos em nomes, placares ou metadados públicos.
O GDD diferencia parâmetros provisórios de requisitos fixos do pedido.
O protótipo oferece interface em português brasileiro e inglês por chaves.
Nenhum outro idioma faz parte do escopo de localização da demo.

## 4. Estado atual e escopo

A branch atual contém uma arena de protótipo com quatro personagens locais.
O protótipo cria um `ASComponent` e uma habilidade demonstrativa por personagem.
A cena atual consulta um RPC Nakama de status depois de autenticar um dispositivo.
Esse fluxo é somente uma prova básica de conexão do cliente com o servidor.
Cadastro por email, senha e data de nascimento ainda não está implementado.
Amizades, convites, salas online e partidas autoritativas ainda não estão implementados.
As cinco arenas descritas neste GDD ainda não foram construídas.
Os backgrounds originais em camadas ainda não foram gerados.
O plugin `PersistentSnapshot` já oferece a base local de snapshots em GDScript.
O combate online, a vida, as equipes e os respawns ainda são requisitos futuros.

A engine definida para desenvolvimento é Godot 4.8 stable oficial.
A configuração atual da branch ainda precisa migrar seu projeto e seus workflows.
A integração GDExtension precisa ser validada contra a API do Godot 4.8.
A migração da engine será considerada concluída somente após os builds de CI passarem.
O projeto não usará Zyris Engine como runtime do jogo.

## 5. Público e sessão

O público esperado são jogadores que querem testar uma arena casual com amigos.
A primeira sessão deve explicar cadastro, lobby, seleção de sala e controles.
A partida deve começar com dois jogadores e suportar até quatro.
O jogo não depende de campanha, progressão narrativa ou mapa aberto.
A sessão termina quando uma condição de vitória acontece ou o cronômetro zera.
O usuário deve conseguir voltar ao lobby e iniciar outra partida.

## 6. Plataformas e distribuição

A primeira meta é validar builds de desktop suportados pelo CI do projeto.
A matriz de plataformas precisa corresponder a builds realmente compilados e testados.
O projeto não deve anunciar console antes de validar as exportações e a autorização.
A Fundação Godot anunciou a doação da tecnologia de portabilidade da W4 Games.
O comunicado descreve uma fase de transição e lançamento de ferramentas em 2027.
O acesso às ferramentas depende de autorização do fabricante do console.
Esse anúncio não significa que esta demo já pode exportar ou publicar em consoles.
O caminho de console deve permanecer como possibilidade futura e decisão separada.

## 7. Loop principal

O jogador inicia o aplicativo e encontra a tela de conta ou login.
Após autenticar, o jogador chega ao menu social e à lista de salas.
O jogador pode procurar um amigo, aceitar pedidos e convidar amigos online.
O jogador pode escolher uma sala pública disponível ou criar uma sala nova.
O anfitrião escolhe a quantidade alvo de participantes: dois, três ou quatro.
O anfitrião escolhe uma arena e define sala pública ou privada.
Participantes entram, conferem os nomes e confirmam que estão prontos.
O anfitrião inicia quando a quantidade alvo e os requisitos de pronto forem atendidos.
A tela mostra uma contagem regressiva sincronizada pelo servidor.
A partida começa, o cronômetro de dez minutos aparece e o combate é liberado.
Jogadores gastam estamina, causam dano e podem usar seus respawns restantes.
A partida termina por eliminação ou por tempo, com resultado calculado no servidor.
A tela de resultado mostra vencedor, mortes, respawns e duração da partida.
O grupo pode retornar ao lobby, escolher outra arena e jogar novamente.

## 8. Fluxo de conta

A tela inicial apresenta opções `Criar conta` e `Entrar`.
A criação pede nickname, email, senha e data de nascimento.
O nickname é o nome público usado em salas e na lista de amigos.
O nickname não pode conter espaços.
A validação do nickname acontece no cliente e novamente no servidor.
O GDD propõe letras, números e sublinhado como caracteres permitidos.
O tamanho inicial proposto é de 3 a 20 caracteres.
A unicidade deve ser verificada pelo backend, sem confiar apenas no formulário.
O email é tratado como identificador privado de autenticação.
A senha segue os requisitos configurados pelo Nakama para autenticação por email.
O jogador existente entra com email e senha sem recriar uma conta.
Erros de cadastro devem ser explicados sem revelar se um email está registrado.
Uma conta parcialmente criada não pode entrar em salas antes de concluir o perfil.

A autenticação por email e senha usa a API de contas do Nakama.
O nickname é enviado como username da conta na criação.
A data de nascimento não pertence ao perfil público padrão do Nakama.
A data não será salva no campo público `user.metadata`.
Um RPC de servidor validará e armazenará o dado no armazenamento privado do Nakama.
O servidor marcará o perfil como completo somente após validar os dados obrigatórios.
O cliente nunca grava a senha em `user://`, em snapshots ou em logs.
O cliente não envia data de nascimento em mensagens de convite ou partida.
A política de idade mínima e o período de retenção ainda precisam de decisão explícita.
O fluxo deve minimizar os dados coletados e permitir tratamento de exclusão da conta.
A data de nascimento não será exibida para amigos nem para outros participantes.
A implementação deve revisar segurança e privacidade antes de liberar cadastro público.

## 9. Amigos e convites

O jogador pode buscar outro usuário pelo nickname.
Adicionar uma pessoa cria um pedido de amizade, não uma amizade automática.
O destinatário pode aceitar, recusar ou bloquear o pedido recebido.
A lista de amigos mostra status online quando essa informação estiver disponível.
O jogador pode remover um amigo ou bloquear futuras interações.
Os pedidos e mudanças de amizade são persistidos pelo grafo social do Nakama.
O cliente não mantém uma lista local como fonte oficial de amizade.

Um anfitrião pode convidar amigos online para uma sala privada.
A interface mostra quem enviou o convite, a sala e o tempo restante do lobby.
O destinatário pode aceitar ou recusar sem abandonar a tela atual.
Um convite aceito leva o jogador à sala correspondente.
O servidor confere se o convite ainda é válido e se há espaço na sala.
Convites expirados não podem adicionar usuários à partida.
Mensagens de convite devem ser limitadas para evitar spam.
O bloqueio de usuários impede convites, pedidos e comunicação direta indesejada.

O desenho combina sala autoritativa e mecanismos sociais do Nakama.
Amigos usam convites em party ou notificação direcionada para a sala privada.
Salas públicas aparecem pela listagem de matches autoritativos em estado de lobby.
Uma party temporária pode agrupar amigos antes de entrar na partida.
O match autoritativo continua sendo a fonte do estado do lobby e da partida.
Party e match são recursos distintos, mesmo quando participam do mesmo fluxo.

## 10. Salas e lobby

A tela de salas mostra salas abertas que ainda aceitam jogadores.
Cada linha exibe nome do anfitrião, arena, vagas, modalidade e tempo restante.
O filtro permite buscar por arena, quantidade de jogadores e sala pública.
Uma sala privada não aparece na lista pública.
O jogador entra em sala pública ao selecionar uma sala com vaga.
O servidor recusa tentativas de entrar após o lobby bloquear novas entradas.

Criar sala abre opções de nome, arena, modalidade de acesso e tamanho alvo.
O tamanho alvo pode ser 2, 3 ou 4 participantes.
O anfitrião pode convidar amigos enquanto a sala estiver em estado de lobby.
A lista de participantes exibe nickname, presença e estado pronto.
O anfitrião pode remover um participante antes de iniciar.
Qualquer participante pode sair do lobby sem gastar respawn.
O anfitrião pode cancelar uma sala antes do começo da partida.
O anfitrião inicia a partida quando todos os assentos necessários estão preenchidos.
A decisão final de iniciar é validada no servidor.

O relógio do lobby começa quando o match de lobby é criado.
O prazo total é de cinco minutos e não reinicia a cada entrada ou saída.
Se o prazo vencer sem início, o servidor encerra o lobby.
Os participantes recebem um aviso e retornam ao menu de salas.
Uma sala não pode iniciar com menos jogadores que o tamanho escolhido.
Todos os participantes devem marcar `Pronto` para liberar o início.
O anfitrião não pode alterar tamanho ou arena depois de iniciar a contagem.

## 11. Modalidades e equipes

Com dois participantes, a modalidade é todos-contra-todos.
Com três participantes, a modalidade é todos-contra-todos.
Com quatro participantes, a modalidade é dois contra dois.
No modo 2x2, o servidor embaralha os participantes e forma dois times.
A composição dos times fica estável até a partida terminar.
A atribuição é calculada no servidor e enviada antes da contagem regressiva.
Nenhum cliente escolhe ou altera seu próprio time.
A interface deve identificar o time com cor, ícone e texto.
O contraste e os ícones impedem depender apenas da percepção de cor.

## 12. Início e duração da partida

Quando o anfitrião solicita início, o servidor congela a lista de participantes.
O servidor transmite uma contagem regressiva sincronizada a todos os clientes.
O valor inicial proposto para a contagem é três segundos.
A contagem pode ser cancelada se um participante desconectar antes do início.
A regra de desconexão durante a contagem será validada no backend.
Após zero, o servidor inicia o relógio oficial da partida.
O cronômetro de dez minutos aparece sempre no topo da tela.
O cliente renderiza o tempo recebido do servidor, sem ser a fonte do tempo.
Pausar ou suspender um cliente não pausa o relógio da partida.

## 13. Arena e controles

A câmera lateral enquadra plataformas e personagens de uma arena curta.
O movimento horizontal usa o mapa de controles configurável do projeto.
O salto usa a ação `jump` e respeita a colisão de plataformas.
As habilidades são acionadas por teclas ou botões configuráveis.
O controle do personagem deve funcionar com teclado e gamepad.
A interface deve mostrar dicas de ação fora do combate.
O jogo não pretende se transformar em um jogo de plataforma completo.

## 14. Especificação das cinco arenas

Todos os fundos são feitos de três a cinco PNGs transparentes por arena.
As camadas de paralaxe variam sua velocidade e profundidade visual.
O céu ou plano mais distante pode ser opaco se a composição exigir.
As camadas decorativas de fundo não têm colisão.
Cada camada tem dimensões alinhadas para compor a mesma câmera e escala.
Os PNGs devem permitir leitura de personagens e HUD em movimento.
O cenário físico fica separado das imagens de paralaxe.
Plataformas e estruturas ocupam um único plano de mundo com colisão.
A forma de colisão deve corresponder às superfícies visíveis e atravessáveis.
Construções sólidas devem impedir atravessar ou cair através da geometria.
Decoração sem interação não deve receber colisão desnecessária.
A arte terá estilo 2D original e não copiará sprites de terceiros.

| Arena               | Camadas | Tema e elementos                                        | Plano jogável                                 |
| ------------------- | ------: | ------------------------------------------------------- | --------------------------------------------- |
| Ruínas da Mata      |       5 | Céu, montanhas, copa distante, ruínas, folhagem frontal | Templos baixos e plataformas de pedra         |
| Porto das Lanternas |       4 | Céu crepuscular, mar, barcos, docas e lanternas         | Cais, caixas e telhados baixos                |
| Forja Vulcânica     |       3 | Céu de cinzas, paredões, fumaça e brilho de lava        | Passarelas metálicas e plataformas de basalto |
| Jardim Suspenso     |       5 | Nuvens, ilhas distantes, cachoeiras, árvores e pétalas  | Pontes, plataformas e construções de jardim   |
| Cripta de Cristal   |       4 | Caverna distante, cristais, ruínas e partículas         | Degraus de pedra e plataformas cristalinas    |

A camada frontal pode conter folhas, poeira ou partículas sem colisão.
As plataformas não se movem com o deslocamento de paralaxe.
Os colliders pertencem aos objetos de cenário no plano principal.
Cada arena deve ter no mínimo dois caminhos de salto entre níveis.
Nenhuma colisão deve bloquear permanentemente a saída do ponto de respawn.
As áreas de respawn devem ficar distantes de bordas e armadilhas de queda.
A queda fora da arena conta como morte se o servidor validar o limite do mapa.
A primeira versão deve preferir geometria simples e previsível.

## 15. Direção de arte e assets

Os quatro personagens usam as mesmas animações de personagem do pacote comprado.
Cada jogador recebe uma cor de modulação e um identificador visual próprios.
Os nomes aparecem acima dos personagens e nos painéis laterais da tela.
O estilo dos cenários será criado para complementar os assets do personagem.
As imagens originais serão geradas em arquivos PNG por camada.
As camadas terão transparência e composição consistente entre parallax e arena.
As superfícies sólidas terão sprite e colisão no mesmo plano de jogo.
O jogo deve manter silhuetas legíveis contra cada fundo.
Ataques devem ter efeito visual claro sem encobrir outros jogadores.
As cinco arenas terão paleta própria, mas compartilharão a mesma leitura de HUD.

## 16. Combate, atributos e habilidades

Cada personagem começa com vida e estamina configuradas pelo servidor.
A proposta de protótipo usa barras de 100 pontos para ambos os atributos.
Esse valor é inicial para teste, não decisão de balanceamento final.
Dano, custo, recuperação e cooldown serão dados de habilidades ajustáveis.
Cada ataque consome estamina quando aceito pelo servidor.
Uma habilidade sem estamina suficiente deve falhar sem aplicar dano.
Cooldowns impedem repetição ilimitada de uma mesma habilidade.
O cliente recebe estado atualizado de vida, estamina e cooldown do servidor.

| Habilidade inicial | Apresentação        | Custo inicial proposto | Resultado esperado             |
| ------------------ | ------------------- | ---------------------: | ------------------------------ |
| Jab rápido         | Soco próximo        |             8 estamina | Dano leve e recuperação rápida |
| Golpe de espada    | Corte horizontal    |            16 estamina | Dano médio em alcance curto    |
| Flecha             | Tiro de arco        |            14 estamina | Projétil de alcance longo      |
| Golpe pesado       | Ataque comprometido |            24 estamina | Dano alto, cooldown maior      |

Os custos da tabela são parâmetros iniciais para prototipagem.
A equipe deve ajustar os valores depois de testar partidas reais.
O servidor decide se o golpe acertou e aplica dano e gasto de estamina.
O cliente pode tocar a animação como previsão após enviar o comando.
Se o servidor rejeitar a ativação, o cliente reconcilia a interface e animação.
O estado do Ability System local não pode conceder dano remoto sozinho.
As regras remotas serão implementadas em TypeScript no runtime Nakama.
O código TypeScript replicará apenas regras necessárias para validar a partida.
O runtime não carregará classes ou recursos do Godot.

## 17. Vida, morte e respawn

Cada personagem inicia com uma vida ativa e três respawns adicionais.
Cada morte consome uma unidade de respawn restante.
Quando não há respawns, o personagem fica eliminado até o fim da partida.
A proposta inicial usa três segundos entre morte e reaparecimento.
A proposta inicial concede invulnerabilidade curta após o respawn.
A duração da invulnerabilidade deve ser configurável e testada.
Um personagem eliminado não pode mover, atacar ou consumir estamina.
A interface mostra vidas restantes e eliminações de cada participante.
A tela lateral apresenta nickname, vida e estamina de cada jogador.
O jogador eliminado ainda pode observar a partida até o resultado.
A regra de espectador deve impedir envio de comandos de combate.

## 18. Regras de vitória

Em FFA, cada jogador compete individualmente contra os demais.
Se restar apenas um jogador não eliminado, ele vence a partida.
Se o tempo terminar, vence quem tiver menos mortes registradas.
Se o número de mortes empatar, vence quem tiver mais respawns restantes.
Se mortes e respawns restantes empatarem, o resultado é empate.

Em 2x2, cada equipe tem dois participantes sorteados pelo servidor.
Se todos os membros de uma equipe forem eliminados, a outra equipe vence.
Se o tempo terminar, vence o time com menos mortes somadas.
Se as mortes somadas empatarem, vence o time com mais respawns restantes.
Se mortes e respawns restantes empatarem, o resultado é empate.
O placar deve exibir critério de desempate usado quando aplicável.
Os valores de morte e respawn são atualizados somente pelo servidor.

## 19. HUD e telas

A tela de conta contém criar conta e login.
A tela social mostra perfil, pedidos recebidos, amigos e estado online.
A tela de salas mostra lista pública, filtros e botão para criar nova sala.
A tela de lobby mostra arena, participantes, convites e estado pronto.
A tela de partida mantém o cronômetro no alto e contagem regressiva central.
O lado esquerdo apresenta os participantes do lado esquerdo da arena.
O lado direito apresenta os participantes do lado direito da arena.
Cada painel lateral mostra nickname, vida, estamina e respawns restantes.
No modo 2x2, cada painel inclui o símbolo e o nome do time.
A barra de vida e a barra de estamina precisam ser visualmente distintas.
A tela de resultado informa vencedor ou empate e estatísticas básicas.
O retorno ao lobby não deve abandonar a conta ou a lista de amigos.
Mensagens de conexão e reconexão não podem cobrir o cronômetro.

## 20. Arquitetura de rede

O cliente Godot 4.8 gerencia interface, câmera, animações e entrada.
O addon Nakama Godot envia requisições autenticadas e usa socket em tempo real.
Nakama gerencia contas, lista de amigos, convites e matches.
Um match autoritativo mantém relógio e estado de jogo.
O cliente envia intenções, como direção, salto e solicitação de habilidade.
O servidor valida comandos, posições, colisões relevantes e custos de ação.
O servidor controla saúde, estamina, cooldowns, mortes e respawns.
O servidor controla seleção aleatória de times, resultado e fim da partida.
O cliente recebe snapshots periódicos do estado autoritativo.
O cliente pode interpolar movimento para suavizar a exibição.
Reconexão deve reentrar no match ativo quando a sessão ainda for válida.
A tolerância a desconexão e o prazo de reconexão precisam ser definidos.
Um cliente não pode escolher vida, estamina, equipe ou contagem de respawn.
Um cliente não pode enviar um resultado final para gravar como vitória.

O Match Listing serve para descobrir salas autoritativas que aceitam jogadores.
A Party serve para reunir amigos e encaminhar convites sociais temporários.
A sala do jogo permanece como match com estado de lobby no servidor.
A listagem pública expõe apenas salas públicas e dados não sensíveis.
Uma sala privada é acessível por convite validado no servidor.
O matchmaker genérico não é requisito da primeira versão.
Uma fila automática pode ser adicionada depois, se o produto precisar dela.

## 21. Persistência local em GDScript

A demo inclui o resource `Snapshot`, derivado de `Resource`.
Ele preserva os seis campos do Zyris: `snapshot`, `metadata`, `tag_slots`,
`thumbnail`, `version` e `checksum`.
Os dados do snapshot são serializáveis e não contêm nós em execução.
Objetos persistentes fornecerão estado por um contrato explícito de GDScript.
Um método de salvar retorna apenas dados aprovados pelo próprio objeto.
Um método de carregar valida os campos antes de modificar o objeto.
A primeira versão não fará serialização genérica de toda a árvore de cena.
A primeira versão não recriará nós dinâmicos ausentes automaticamente.
A primeira versão não apagará filhos órfãos de uma cena carregada.
Esses limites evitam imitar parcialmente recursos internos do engine.

O autoload `PersistentServer` gerencia caminhos e slots em `user://`.
A API inicial oferece salvar, carregar, listar, testar existência e apagar slot.
O autoload emite o resultado de gravação, leitura e exclusão.
O gravador validará e sanitizará cada nome de slot.
O dado será escrito primeiro em arquivo temporário.
Quando a gravação terminar, o arquivo anterior ficará como backup.
O projeto mantém um backup anterior por slot.
O carregamento verifica versão e checksum antes de retornar o snapshot.
Um checksum detecta corrupção acidental, mas não impede edição maliciosa.
O salvamento não será usado para verificar integridade competitiva.
A gravação local não conterá token de sessão, senha ou data de nascimento.

As primeiras informações locais serão preferências, controles e opções de acessibilidade.
Também podem incluir último personagem ou arena de treinamento selecionados.
A conta, amizades e estado oficial de partidas ficam no Nakama.
Resultados competitivos são gravados no backend após validação da partida.
Um snapshot local não restaura uma partida online encerrada ou adulterada.
O save local deve funcionar sem conexão quando guardar apenas opções do cliente.
O formato de save deve permanecer compatível com futuras migrações.
As operações iniciais são síncronas e retornam resultado diretamente.
Elas devem ser usadas com payloads pequenos, antes de buscar paralelismo.
Threading de I/O, compressão e save incremental ficam para etapas futuras.

## 22. Referência estudada: SaveServer e Snapshot do Zyris

O estudo foi feito nos arquivos locais `servers/save/save_server.h/.cpp`.
Também foram lidos `snapshot.h/.cpp`, `doc/classes/SaveServer.xml` e `Snapshot.xml`.
O `Snapshot` do Zyris herda de `Resource` e contém um dicionário principal.
Ele também guarda metadata, mapa de slots por tag, thumbnail e versão.
A implementação expõe ainda um campo checksum.

O `SaveServer` oferece salvamento bruto de slot e snapshots de árvores de nós.
O snapshot de cena percorre nós recursivamente e guarda propriedades persistentes.
O formato da árvore inclui marcadores de ID, cena e filhos.
O sistema oferece uma política de save por nó e IDs de persistência.
O carregamento opcional permite respawn dinâmico de cenas ausentes.
O mesmo carregamento pode remover nós persistentes não presentes no save.
Notificações são propagadas antes e depois de salvar ou carregar.
Tags dividem dados em slot principal e arquivos satélites.
Amend saves combinam registro de IDs, staging e patch de dados alterados.
Exclusões de nós também podem ser staged para remoção no snapshot.
Migrações conectam uma versão de origem a outra por callbacks.
A cadeia de migração detecta ciclo e possui limite de iterações.

O backend possui fila assíncrona, thread de escrita e semáforo.
A gravação passa por arquivo temporário e depois renomeia o resultado.
O sistema mantém backups rotativos e tenta restaurá-los quando o arquivo falha.
Há modo texto `.tres` e modo binário `.data`.
O binário usa compressão opcional e também oferece criptografia por senha.
Os settings abrangem formato, caminho, backups, número de backups e integridade.
O carregamento de snapshots atualiza a base usada pelo amend save.
O código sanitiza nomes de slot para reduzir risco de path traversal.

Existe uma diferença entre documentação e código sobre o algoritmo de checksum.
O XML de `Snapshot` descreve SHA-256 como checksum.
A função `_calculate_checksum` atual em `save_server.cpp` calcula MD5.
O GDScript da demo não deve copiar essa divergência nem prometer segurança.
O checksum local da demo deve ser definido e documentado conscientemente.
A prioridade é detectar corrupção, não criar proteção anti-cheat local.

O plugin `PersistentSnapshot` reaproveita conceitos, não tenta replicar o engine.
O dicionário principal aceita somente nulos, booleanos, números, strings,
arrays e dicionários com chaves string. O thumbnail continua sendo um Resource.
Ele não adiciona propriedades persistentes a `Node` nem altera notificações do engine.
Ele começa com contratos explícitos de save e load em scripts da demo.
Respawn dinâmico, limpeza de órfãos e amend por tags não entram no MVP.
Criptografia local só será considerada com estratégia de chaves adequada.
Partidas competitivas usam estado autoritativo do Nakama, não o save local.

## 23. Requisitos não funcionais

Toda chamada online usa TLS em ambiente publicado.
Chaves administrativas do Nakama nunca são colocadas no aplicativo cliente.
As requisições de cadastro limitam frequência e tamanho de payload.
Nicknames são normalizados antes da checagem de unicidade.
Data de nascimento não aparece em logs, metadata público ou mensagem de match.
O backend autoriza leitura e escrita dos registros privados de perfil.
A interface suporta localização e leitura em diferentes resoluções.
O HUD deve ser legível em 16:9 e em janela redimensionada.
A física e as regras de combate devem usar unidades e limites consistentes.
A partida deve terminar corretamente se todos os clientes desconectarem.
O host não pode editar diretamente um snapshot autoritativo do jogo.
Os workflows de build devem testar os artefatos realmente publicados.

## 24. Casos de falha e resposta

Se o cadastro falhar, preservar os campos não sensíveis e explicar o erro.
Se o login falhar, não revelar a existência de um email específico.
Se o Nakama estiver indisponível, bloquear salas online e manter menu local.
Se o lobby atingir cinco minutos, encerrá-lo e informar todos os presentes.
Se alguém sair antes do início, manter sala ou cancelar conforme configuração.
Se houver queda durante a partida, iniciar o fluxo de reconexão definido pelo servidor.
Se uma sala ficar sem host, eleger novo líder ou fechar o lobby com mensagem.
Se o tempo de partida terminar, o servidor calcula o resultado uma única vez.
Se houver empate nos critérios definidos, registrar empate sem heurística oculta.
Se um snapshot local estiver corrompido, tentar backup e preservar a cópia original.
Se não existir backup válido, oferecer reset apenas das preferências locais.

## 25. Critérios de aceite do produto

### Contas e perfil

- [ ] Um usuário consegue criar conta com nickname, email, senha e data de nascimento.
- [ ] Nickname com espaço ou fora das regras é recusado pelo servidor.
- [ ] O email permanece privado e não é exibido na lista de amigos.
- [ ] A data de nascimento não é publicada em metadata público.
- [ ] Um usuário existente consegue entrar sem criar conta duplicada.
- [ ] Uma conta incompleta não consegue criar ou entrar em partida.

### Social e lobby

- [ ] Um jogador pode enviar, aceitar, recusar e bloquear pedidos de amizade.
- [ ] Um host pode convidar amigos para uma sala privada.
- [ ] Jogadores conseguem listar e entrar em salas públicas com vaga.
- [ ] O anfitrião pode criar lobby com alvo de 2, 3 ou 4 jogadores.
- [ ] O lobby expira cinco minutos depois de criado se não iniciar.
- [ ] Somente o anfitrião inicia e somente quando todos estão prontos.
- [ ] O servidor impede entrada depois que a contagem regressiva começa.

### Partida

- [ ] A contagem regressiva é a mesma para todos os clientes.
- [ ] O cronômetro autoritativo começa depois da contagem e chega a dez minutos.
- [ ] Cada painel lateral exibe nome, vida, estamina e respawns restantes.
- [ ] Cada ataque consome estamina e segue recarga validada no servidor.
- [ ] Cada personagem pode respawnar no máximo três vezes após a vida inicial.
- [ ] Dois e três jogadores competem em FFA.
- [ ] Quatro jogadores recebem equipes aleatórias de dois.
- [ ] Eliminação e fim por tempo produzem o vencedor conforme as regras.
- [ ] O cliente não consegue forjar vida, time, dano ou respawns restantes.

### Arenas e saves

- [ ] Cinco arenas possuem entre três e cinco camadas PNG de paralaxe.
- [ ] Plataformas e estruturas sólidas ficam no plano de colisão principal.
- [ ] Colliders correspondem às superfícies físicas da arte.
- [ ] O save local persiste configurações sem armazenar credenciais.
- [x] O resource Snapshot contém os seis campos compatíveis com o Zyris.
- [x] O plugin detecta slot inválido e tenta o backup após corrupção do arquivo principal.
- [ ] Uma migração de schema transforma um save de versão anterior.
- [ ] Builds Godot 4.8 são compilados e validados no CI definido para release.

## 26. Fases propostas

### Fase 1 — Base técnica e documentos

- Fixar Godot 4.8 stable e atualizar toda a matriz de CI.
- Validar `godot-cpp`, LimboAI e Ability System contra a API 4.8.
- Manter o protótipo local sem declarar recursos online não implementados.
- Definir regras de dados pessoais e idade antes do cadastro real.

### Fase 2 — Conta e persistência local

- Implementar telas de cadastro e login no Godot.
- Conectar autenticação por email ao Nakama.
- Validar username e perfil completo no runtime TypeScript.
- Integrar o plugin `PersistentSnapshot` às preferências explícitas da demo.
- Criar recuperação de backup e migração de schema da primeira versão.

### Fase 3 — Social e salas

- Implementar lista e ações de amizade.
- Implementar convites privados e resposta a convites.
- Implementar match autoritativo com estado de lobby.
- Implementar listagem de salas públicas e timeout de cinco minutos.
- Implementar seleção de arena e modo 2, 3 ou 4 participantes.

### Fase 4 — Partida online

- Implementar contagem regressiva e cronômetro autoritativo.
- Implementar movimento, combate e validação de habilidade no servidor.
- Implementar vida, estamina, morte, respawn e condição de vitória.
- Implementar HUD lateral e telas de resultado.
- Validar partidas FFA e 2x2 com múltiplos clientes reais.

### Fase 5 — Arenas e acabamento

- Gerar e revisar camadas originais para cinco arenas.
- Construir plataformas e colliders no plano principal de cada cenário.
- Testar contraste dos personagens contra todas as composições.
- Afinar custos, cooldowns, dano e respawn em playtests.
- Preparar builds de release somente para plataformas validadas.

## 27. Riscos e decisões em aberto

A política de idade mínima depende da distribuição e do público final.
A retenção e a exclusão da data de nascimento precisam ser definidas.
Verificação de email e recuperação de senha precisam de configuração de email.
O limite de reconnect deve ser escolhido e exercitado com quedas reais.
A janela de respawn e invulnerabilidade precisa de playtests.
Os valores iniciais de atributos e ataques não são valores finais.
A forma de convite privado deve ser testada com as APIs da versão Nakama fixada.
A migração do plugin GDExtension para Godot 4.8 requer validação completa.
O lançamento para consoles exige suporte e autorização próprios.
A geração das cinco arenas ainda precisa de produção e revisão visual.

## 28. Referências técnicas

- [Godot 4.8 stable e data de publicação](https://godotengine.org/download/archive/4.8-stable/).
- [Notas de lançamento Godot 4.8](https://godotengine.org/releases/4.8/).
- [SDK Godot do Nakama](https://heroiclabs.com/docs/nakama/client-libraries/godot/).
- [Contas e campos públicos/privados do Nakama](https://heroiclabs.com/docs/nakama/concepts/user-accounts/).
- [Autenticação Nakama](https://heroiclabs.com/docs/nakama/concepts/authentication/).
- [Amizades e pedidos de amizade](https://heroiclabs.com/docs/nakama/concepts/friends/).
- [Parties em tempo real](https://heroiclabs.com/docs/nakama/concepts/parties/).
- [Listagem de partidas](https://heroiclabs.com/docs/nakama/concepts/multiplayer/match-listing/).
- [Partidas autoritativas](https://heroiclabs.com/docs/nakama/concepts/multiplayer/authoritative/).
- [Runtime TypeScript do Nakama](https://heroiclabs.com/docs/nakama/server-framework/typescript-runtime/).
- [Doação da tecnologia de portabilidade da W4 Games](https://godotengine.org/article/godot-foundation-receives-donation-of-console-porting-technology-from-w4-games/).
- Referência local estudada: `ZyrisEngine/servers/save/save_server.h` e `.cpp`.
- Referência local estudada: `ZyrisEngine/servers/save/snapshot.h` e `.cpp`.
- Referência local estudada: `ZyrisEngine/doc/classes/SaveServer.xml` e `Snapshot.xml`.
- Referência local estudada: `ZyrisEngine/scene/main/node.h` e `.cpp`.

## 29. Vocabulário

**Ability System:** sistema que define e ativa habilidades e atributos de combate.
**Autoritativo:** estado final calculado e validado pelo servidor da partida.
**FFA:** modalidade todos-contra-todos, sem equipes permanentes.
**Lobby:** sala de espera antes da partida, com limite de cinco minutos.
**Match:** instância autoritativa no Nakama para lobby e partida.
**Paralaxe:** movimento relativo de camadas visuais para dar sensação de profundidade.
**Respawn:** reaparecimento depois de uma morte, consumindo uma tentativa restante.
**Snapshot:** resource local versionado com dados aprovados para persistência.
**Stamina/estamina:** atributo gasto ao ativar habilidades.
**PersistentServer:** autoload GDScript que administra snapshots e slots locais.

Este documento especifica o resultado desejado para a demo.
Ele não afirma que as fases futuras já estejam implementadas.
