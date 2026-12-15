# Ability System — Notas de Lançamento

[English](release_note.md) · [README](README.pt.md)

Esta release contém o código-fonte do Ability System e, quando incluído nos assets, o plugin GDExtension compilado para Godot. A versão registrada em `VERSION` é a versão do projeto; os arquivos anexados a esta release são a referência para os binários e alvos de compilação realmente disponíveis.

## Funcionalidades incluídas

- `ASComponent` gerencia tags registradas, atributos, ativação de habilidades, efeitos, eventos, cues e operações de estado descritas em sua referência de classe.
- `ASAbility`, `ASEffect`, `ASAttributeSet`, `ASContainer`, `ASPackage` e `ASDelivery` oferecem configuração e entrega de gameplay por recursos.
- `ASStateSnapshot` e `ASStateCache` oferecem operações de captura e restauração do estado do Ability System. Não sincronizam o jogo inteiro nem implementam uma solução completa de predição/rollback multiplayer.
- As classes de integração com LimboAI estão documentadas em `src/limboai/doc_classes/`; sua disponibilidade depende da compilação e da distribuição utilizadas.

## Compatibilidade e artefatos de build

O alvo da API GDExtension neste repositório é Godot 4.6. Estas notas não prometem uma matriz universal de plataformas e arquiteturas. Confira os assets anexados a esta release para saber quais binários e alvos de exportação foram realmente compilados. Para o módulo nativo do Zyris Engine, use uma compilação da engine que inclua o código correspondente do Ability System e siga as instruções de build da própria engine.

## Referência de API e migração

## Referência de funcionalidades

A lista abaixo identifica as principais classes públicas e suas funções documentadas.

É um índice desta release, não substitui os XML individuais das classes.

| Classe                        | Função documentada                                                                  |
| ----------------------------- | ----------------------------------------------------------------------------------- |
| `AbilitySystem`               | Registro global de tags e utilitários do projeto.                                   |
| `ASComponent`                 | Componente de ator para habilidades, atributos, efeitos, tags, eventos e snapshots. |
| `ASAttribute`                 | Identidade do atributo, valor base e limites.                                       |
| `ASAttributeSet`              | Definições de atributos, drivers e habilidades desbloqueadas.                       |
| `ASContainer`                 | Arquétipo de ator que agrupa atributos e recursos de gameplay.                      |
| `ASAbility`                   | Definição de habilidade, verificações, custos, cooldowns e callbacks.               |
| `ASAbilityPhase`              | Recurso para fases de habilidade.                                                   |
| `ASAbilitySpec`               | Estado de runtime de uma habilidade.                                                |
| `ASEffect`                    | Modificadores, condições, tags concedidas/removidas, duração e acúmulo.             |
| `ASEffectSpec`                | Estado de runtime de um efeito.                                                     |
| `ASPackage`                   | Coleção reutilizável de efeitos, cues e eventos de entrega.                         |
| `ASDelivery`                  | Nó de entrega de pacotes a alvos.                                                   |
| `ASCue`                       | Recurso base de cue.                                                                |
| `ASCueAnimation`              | Recurso de cue voltado a animação.                                                  |
| `ASCueAudio`                  | Recurso de cue voltado a áudio.                                                     |
| `ASCueSpec`                   | Contexto de runtime de cue.                                                         |
| `ASTagSpec`                   | Coleção de tags únicas.                                                             |
| `ASTagUtils`                  | Utilitários de validação e histórico de tags.                                       |
| `ASStateSnapshot`             | Recurso de captura do estado Ability System.                                        |
| `ASStateCache`                | Cache recente de estado usado pelo componente.                                      |
| `ASStateUtils`                | Utilitários de comparação e serialização de estado.                                 |
| `ASBridgeState`               | Estado LimboAI com suporte ao Ability System.                                       |
| `BTActionAS_ActivateAbility`  | Tarefa LimboAI que ativa habilidade por tag.                                        |
| `BTActionAS_DispatchEvent`    | Tarefa LimboAI que envia evento Ability System.                                     |
| `BTActionAS_WaitForEvent`     | Tarefa LimboAI que aguarda evento Ability System.                                   |
| `BTConditionAS_CanActivate`   | Condição LimboAI que consulta ativação de habilidade.                               |
| `BTConditionAS_EventOccurred` | Condição LimboAI que consulta histórico recente de eventos.                         |
| `BTConditionAS_HasTag`        | Condição LimboAI que consulta uma tag.                                              |

## Lista de configuração do consumidor

Escolha uma distribuição para o projeto.

Em uma compilação padrão da Godot, instale o pacote GDExtension.

No Zyris Engine, use uma compilação nativa que contenha o código de módulo correspondente.

Não carregue o plugin e o módulo nativo juntos no mesmo projeto de jogo.

Confira o descritor `.gdextension` do plugin e o alvo da API Godot.

Use os assets da release para determinar quais binários compilados estão disponíveis.

Adicione um `ASComponent` a cada ator que participa do comportamento do Ability System.

Defina atributos do jogo usando recursos `ASAttribute`.

Agrupe definições de atributos em `ASAttributeSet`.

Defina catálogos de atores com `ASContainer` quando a configuração for reutilizável.

Registre tags e atribua os tipos exigidos por seus usos.

Adicione habilidades ao catálogo antes de consultar ou ativar seus métodos.

Configure a identidade e as condições de efeitos em recursos `ASEffect`.

Use o XML do recurso para conferir operações de modificador e valores de enum de duração.

Agrupe payloads de entrega com `ASPackage`.

Configure `ASDelivery` para a cena e grupos de alvos pretendidos.

Use cues para as responsabilidades de feedback documentadas.

Use eventos para ocorrências transitórias registradas.

Conecte sinais do componente usando as assinaturas XML exatas.

Mantenha políticas específicas do jogo no projeto consumidor.

## Resumo dos tipos de tag

| Tipo          | Uso                                                                       |
| ------------- | ------------------------------------------------------------------------- |
| `NAME`        | Identidade de recurso, incluindo identidade de habilidade/efeito.         |
| `CONDITIONAL` | Condição persistente ou temporária consultada por requisitos de gameplay. |
| `EVENT`       | Identificador de ocorrência para envio de evento e consultas reativas.    |

Use o registro e os contratos XML para conferir quais campos aceitam cada tipo.

Não trate os três tipos de tag como intercambiáveis.

Não presuma que nomes separados por pontos definam comportamento sem consulta documentada.

## Comportamento de ativação e efeitos

`can_activate_ability_by_tag()` consulta uma habilidade disponível e seus requisitos documentados.

`try_activate_ability_by_tag()` solicita uma ativação pela tag registrada da habilidade.

Use variantes por recurso quando houver uma referência concreta a `ASAbility`.

O recurso e sua especificação de runtime têm responsabilidades distintas.

Use XML para conferir as verificações realizadas por cada método.

Aplicação direta e ativação validada não são operações equivalentes.

Efeitos oferecem políticas documentadas de duração instantânea, temporária e infinita.

Aplicação periódica e acúmulo são configurados no recurso `ASEffect`.

Condições por tags e requisitos de atributos devem ser conferidos antes de escolher um caminho de aplicação.

Use sinais como `ability_activated`, `effect_applied` e `tag_changed` com os tipos de payload documentados.

## Escopo de snapshots e rede

O componente captura estado para o cache interno e para o recurso snapshot atribuído.

O cache interno é documentado como buffer circular com capacidade padrão de 128 entradas.

`apply_snapshot(tick)` restaura o estado documentado de Ability System para um tick capturado, quando disponível.

A API de snapshots não implementa transporte multiplayer.

Ela não escolhe autoridade cliente/servidor nem define RPCs do jogo.

Ela não replica automaticamente nós ou dados do jogo que não pertencem ao sistema.

Ela não prova que toda operação de gameplay é determinística entre peers.

O jogo continua responsável pelas regras de autoridade e reconciliação ao redor dessas chamadas.

Não interprete captura/restauração como suporte completo a predição e rollback multiplayer.

## API e documentação para consumidores

Confira o XML da revisão exata selecionada pelo projeto.

Use RST gerado como visualização renderizada, não como fonte canônica.

Use `BUSINESS_RULES.pt.md` para invariantes de gameplay e política de tags.

Use `LIMBOAI_BUSINESS_RULES.pt.md` para convenções do ciclo de vida de tarefas e estados de IA.

Use `LLM.md` quando uma LLM gerar código de jogo para o plugin ou módulo.

Use `AGENTS.md` somente para instruções de contribuição ao repositório-fonte.

Não trate instruções de contribuidores como contrato de API de gameplay.

Não presuma que tags, atributos, recursos ou cenas de exemplo existam em todos os jogos.

Registre o vocabulário e os recursos específicos do jogo no projeto consumidor.

### Referência de nomes de API

| Padrão             | Interpretação para consumidores                              |
| ------------------ | ------------------------------------------------------------ |
| `can_`             | Consulta uma possibilidade ou precondição documentada.       |
| `try_`             | Tenta uma operação pelo caminho documentado.                 |
| `get_`             | Recupera o valor ou objeto documentado.                      |
| `has_`             | Consulta posse ou disponibilidade documentada.               |
| `is_`              | Consulta um estado documentado.                              |
| `apply_`           | Aplica ou restaura conforme o contrato específico do método. |
| `add_` / `remove_` | Altera coleção ou definição conforme documentado.            |
| `_by_tag`          | Seleciona pela identidade de tag registrada.                 |
| `_by_resource`     | Seleciona por uma referência concreta de recurso.            |

Esses prefixos indicam intenção, mas não substituem a descrição do método.

Confira tipo de retorno, padrões e ordem dos argumentos no XML.

Preserve exatamente a grafia de classe, método, propriedade, sinal e enum.

Não invente método ou sobrecarga por conveniência se não aparecer na referência.

## Disponibilidade de build e pacote

O alvo de API GDExtension configurado pelo repositório-fonte é Godot 4.6.

A compatibilidade exata de um binário depende do descritor e da versão da engine.

Os assets e checksums da release identificam o que foi publicado naquela versão.

Os workflows da CI descrevem jobs pretendidos, não garantem sucesso em todo commit.

O projeto pode compilar binários de editor e templates de exportação em etapas separadas.

Inspecione os arquivos reais do pacote antes de habilitar um alvo no preset de exportação.

No Zyris Engine nativo, a compilação da engine determina plataformas e arquiteturas disponíveis.

Estas notas não prometem a mesma cobertura de plataforma nas duas distribuições.

## Relato de problema de compatibilidade

Inclua a versão exata da Godot ou do Zyris Engine.

Inclua o nome do asset da release ou o commit do código-fonte.

Inclua sistema operacional e arquitetura.

Informe se o projeto usa GDExtension ou módulo nativo.

Inclua as classes e métodos XML relevantes.

Inclua uma reprodução mínima e a saída exata do erro.

Informe se ocorre no editor, no jogo exportado ou em ambos.

Separe ausência de binários, incompatibilidade de API e comportamento em runtime.

Essas informações tornam o relato acionável sem adivinhar o ambiente-alvo.

## Escopo destas notas

Estas notas descrevem as interfaces documentadas do Ability System e os limites das afirmações feitas sobre elas.

Elas não introduzem um serviço de rede ou protocolo multiplayer.

Elas não afirmam que o jogo Arena Fighter faz parte de todo pacote de release do Ability System.

Elas não afirmam que todos os jobs de plataforma ficam verdes em toda revisão.

Elas não implicam paridade completa de API entre GDExtension e módulo nativo.

Use o código-fonte, a engine e os assets da release específicos do projeto.

Quando o comportamento de uma funcionalidade não estiver claro, consulte o XML antes de escrever código de jogo.

Se o XML estiver incompleto, declare a incerteza e confira implementação e testes.

Não apresente uma suposição como funcionalidade suportada.

Consulte o [README](https://github.com/brunosrz/AbilitySystem/blob/master/README.pt.md) para os passos de configuração.

Para inglês, consulte as [notas de lançamento em inglês](https://github.com/brunosrz/AbilitySystem/blob/master/release_note.md).
