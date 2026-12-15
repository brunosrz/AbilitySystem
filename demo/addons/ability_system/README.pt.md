<p align="center">
  <img src="https://raw.githubusercontent.com/brunosrz/AbilitySystem/master/doc/images/logo.svg" width="600" alt="Logo do Ability System">
</p>

# Ability System

Habilidades, atributos, efeitos, tags, eventos e nós de entrega orientados a dados para projetos Godot.

O repositório do projeto é [github.com/brunosrz/AbilitySystem](https://github.com/brunosrz/AbilitySystem).

A API pública está documentada nos arquivos XML de classe em [`src/doc_classes/`](https://github.com/brunosrz/AbilitySystem/tree/master/src/doc_classes).

As páginas renderizadas estão na [referência de classes gerada](https://github.com/brunosrz/AbilitySystem/tree/master/doc/source/classes).

[English](README.md) · [Releases](https://github.com/brunosrz/AbilitySystem/releases) · [Guia de uso para LLMs](https://github.com/brunosrz/AbilitySystem/blob/master/LLM.md)

## Escolha uma distribuição

O projeto oferece duas formas de consumir o Ability System.

Elas compartilham os conceitos de gameplay e a implementação em código-fonte.

Não presuma que todas as classes e APIs são idênticas em todas as versões de engine.

### Plugin GDExtension para Godot

Use o plugin compilado em `addons/ability_system` com uma distribuição padrão da Godot.

Baixe um pacote em [Releases](https://github.com/brunosrz/AbilitySystem/releases).

Copie o diretório `addons/ability_system` para o mesmo caminho no projeto Godot.

Abra **Projeto > Configurações do Projeto > Plugins**.

Ative **AbilitySystem**.

O plugin exige binários compatíveis com a API Godot pretendida pelo pacote.

O repositório-fonte atualmente tem como alvo a API GDExtension da Godot 4.6.

Cada asset de release é a referência para os binários que ele realmente contém.

Confira os arquivos da release antes de escolher sistema operacional, arquitetura ou alvo de exportação.

Não deduza disponibilidade pelo nome de um workflow ou pelos assets de outra release.

### Módulo nativo do Zyris Engine

Use uma compilação do Zyris Engine que inclua o módulo nativo Ability System.

Siga as instruções de configuração e compilação de módulos do checkout do Zyris Engine.

Não instale o plugin GDExtension em um projeto que já usa o módulo nativo.

O checkout da engine determina qual revisão e quais APIs do Ability System estão disponíveis.

Use os XML e a revisão de código correspondentes àquele checkout da engine.

Se o código do módulo na engine diferir deste repositório, prefira o código presente na engine.

### Como escolher

Escolha a distribuição antes de seguir instruções de instalação ou compilação.

Para uma distribuição comum da Godot, o caminho relevante é o plugin GDExtension.

Para uma compilação customizada do Zyris Engine com o módulo nativo, use o caminho do módulo.

Não carregue duas cópias do Ability System no mesmo projeto.

O plugin e o módulo são integrações alternativas do sistema.

## O que o sistema oferece

O Ability System organiza regras de gameplay em recursos e componentes de runtime.

Ele oferece tags tipadas, definições de atributos, habilidades, efeitos, eventos, cues e auxiliares de entrega.

A API expõe operações específicas por classe para configurar e executar esses objetos.

O sistema não escolhe os atributos, vocabulário de tags, regras de combate ou protocolo de rede do seu jogo.

Essas decisões pertencem ao projeto que consome o sistema.

### Classes principais

| Classe            | Função                                                                       |
| ----------------- | ---------------------------------------------------------------------------- |
| `AbilitySystem`   | Registro de tags do projeto e utilitários documentados em seu XML.           |
| `ASComponent`     | Componente por ator para estado e operações do Ability System.               |
| `ASAttribute`     | Recurso que define um atributo, valor base e limites.                        |
| `ASAttributeSet`  | Coleção de definições, drivers e habilidades desbloqueadas.                  |
| `ASContainer`     | Arquétipo reutilizável com atributos, habilidades, efeitos, cues e eventos.  |
| `ASAbility`       | Recurso que define ação, configuração, requisitos, custos e ciclo de vida.   |
| `ASAbilityPhase`  | Recurso derivado de habilidade para configurar fases.                        |
| `ASAbilitySpec`   | Instância de runtime e estado associados a uma habilidade.                   |
| `ASEffect`        | Recurso que define modificadores, tags, condições, duração e acúmulo.        |
| `ASEffectSpec`    | Instância de runtime e estado associados a um efeito.                        |
| `ASPackage`       | Grupo reutilizável de efeitos, cues e eventos de entrega.                    |
| `ASDelivery`      | Nó que entrega pacotes a alvos elegíveis.                                    |
| `ASCue`           | Recurso para ações de feedback documentadas.                                 |
| `ASStateSnapshot` | Recurso que armazena um estado capturado do Ability System.                  |
| `ASStateCache`    | Cache circular usado pelo `ASComponent` para captura e restauração recentes. |
| `ASTagSpec`       | Coleção de runtime com tags únicas.                                          |
| `ASTagUtils`      | Utilitários para validar tipo e consultar histórico de tags.                 |

A tabela serve como mapa inicial, não como referência completa da API.

Os XML documentam todas as classes, propriedades, métodos, sinais, enums e valores padrão.

### Definições de recursos e especificações de runtime

Recursos definem configurações reutilizáveis.

Objetos de runtime `Spec` representam estado específico de uma execução.

Um recurso `ASAbility` não é o mesmo objeto que uma instância de runtime `ASAbilitySpec`.

Um recurso `ASEffect` não é o mesmo objeto que uma instância de runtime `ASEffectSpec`.

Leia o XML da classe antes de armazenar ou modificar qualquer um desses objetos.

Prefira APIs documentadas de `ASComponent` para operações de gameplay.

Evite alterar internals de runtime para contornar validações ou o ciclo de vida.

## Fluxo de configuração de gameplay

O esboço abaixo descreve o caminho de configuração por recursos.

Use o Inspector e o XML de cada classe para confirmar nomes e valores padrão.

### 1. Registre tags de gameplay

Crie um vocabulário que represente o domínio do jogo.

Registre tags pelo editor Ability System e escolha o tipo exigido por cada campo.

O sistema usa três tipos de tag com papéis distintos.

| Tipo          | Papel no jogo                                                      |
| ------------- | ------------------------------------------------------------------ |
| `NAME`        | Identifica recursos do Ability System, como habilidades e efeitos. |
| `CONDITIONAL` | Representa estado persistente e é usado em requisitos lógicos.     |
| `EVENT`       | Identifica ocorrências enviadas para lógica reativa.               |

Trate esses papéis como contratos separados.

Não use um evento como estado persistente.

Não use uma identidade de recurso como condição lógica.

Use a grafia registrada da tag nos recursos e nos scripts.

Nomes com pontos expressam uma hierarquia organizacional.

A hierarquia não cria classes ou comportamento de gameplay por si só.

Use o registro de tags e a API relevante para saber a semântica de correspondência.

### 2. Defina atributos

Crie um recurso `ASAttribute` para cada valor numérico gerenciado pelo sistema.

Configure `attribute_name` e `base_value`.

Configure `min_value` e `max_value` quando houver limites.

Agrupe definições em um recurso `ASAttributeSet`.

Mantenha nomes de atributos consistentes entre definições, modificadores, custos e código do jogo.

Não presuma que nomes de exemplo como `Health` ou `Mana` sejam fornecidos pelo sistema.

O jogo define seu próprio esquema de atributos.

Um `ASAttributeSet` também pode declarar habilidades desbloqueadas e drivers de atributo.

Consulte o XML da classe para conhecer a estrutura e o comportamento exatos desses campos.

### 3. Defina habilidades

Crie um recurso `ASAbility` para cada ação que deve usar o ciclo de vida do Ability System.

Defina uma tag de identidade de habilidade registrada.

Configure tags condicionais obrigatórias ou bloqueadas conforme necessário.

Adicione custos de atributos quando a ativação deve consumir um valor.

Adicione requisitos de atributo quando a ativação depende de um valor sem consumi-lo.

Configure tags de cooldown e duração com as propriedades documentadas em `ASAbility.xml`.

Use os callbacks de ativação documentados se precisar de comportamento customizado.

Use `ASAbilityPhase` somente quando a ação precisar de configuração em fases.

Use propriedades e callbacks de fases exatamente como definidos pelo XML.

Adicione a habilidade ao catálogo apropriado de `ASContainer` ou do conjunto de atributos.

Garanta que o componente tenha acesso à habilidade antes de consultá-la ou ativá-la.

### 4. Configure efeitos

Crie um recurso `ASEffect` para uma alteração reutilizável de atributos ou tags.

Defina uma tag de identidade de efeito registrada.

Adicione modificadores para os atributos que o efeito altera.

Escolha uma operação de modificador e magnitude documentadas.

Configure condições obrigatórias e bloqueadas usando tags `CONDITIONAL`.

Escolha a política de duração adequada ao efeito.

Um efeito pode ser instantâneo, ter duração ou ser infinito, conforme seu enum.

Efeitos periódicos usam as propriedades de período documentadas.

Tags concedidas representam estado enquanto o efeito está ativo.

Tags removidas e políticas de acúmulo têm comportamento específico; consulte `ASEffect.xml`.

Requisitos de efeito e requisitos de ativação de habilidade são verificações diferentes.

Não presuma que aplicar um efeito diretamente executa todas as verificações de ativação.

Para o comportamento de um método, consulte a descrição correspondente em `ASComponent.xml`.

### 5. Agrupe recursos em um container

Use `ASContainer` para agrupar um conjunto de atributos, habilidades, efeitos, cues e eventos.

Use-o como configuração reutilizável para atores com o mesmo catálogo inicial.

O método `apply_container()` inicializa um componente a partir de um container conforme o XML.

Confira argumentos e comportamento de inicialização antes de chamá-lo no jogo.

Evite atribuir recursos de gameplay que pertençam a outro arquétipo de ator.

### 6. Adicione e configure um componente

Adicione um nó `ASComponent` a cada ator que usa o sistema.

O XML da classe documenta a relação de nó pai suportada e a API pública.

Conecte aos sinais quando a apresentação do jogo precisar reagir às mudanças.

Use os tipos e a ordem dos argumentos de sinais exatamente como documentados.

Inicialize o componente pelo `ASContainer` pretendido ou por chamadas documentadas.

Não dependa de compartilhamento de recursos sem consultar os contratos do recurso e do componente.

### 7. Ative uma habilidade

Use `can_activate_ability_by_tag()` para consultar se uma habilidade desbloqueada atende às condições.

Use `try_activate_ability_by_tag()` para tentar ativação pela tag de identidade.

Os dois métodos estão documentados em `ASComponent`.

O método `try_` retorna um booleano que informa se a ativação foi bem-sucedida.

Use os métodos por recurso quando o jogo já possui uma referência `ASAbility`.

As APIs `by_tag` e `by_resource` selecionam formas diferentes de busca.

Não presuma que exista uma sobrecarga sem verificar o XML.

```gdscript
func ativar_habilidade_de_fogo(asc: ASComponent) -> bool:
	if not asc.can_activate_ability_by_tag(&"ability.fire"):
		return false
	return asc.try_activate_ability_by_tag(&"ability.fire")
```

A tag de exemplo deve estar registrada e a habilidade correspondente precisa estar disponível no componente.

Substitua-a pela tag e pelo catálogo usados no jogo.

### 8. Reaja às mudanças

`ASComponent` expõe sinais para mudanças documentadas, como ativação de habilidade, aplicação de efeito e mudança de tag.

Use os nomes e argumentos de sinal exatos de `ASComponent.xml`.

Por exemplo, o XML documenta `tag_changed(tag_name, is_present)`.

```gdscript
func _ready() -> void:
	$ASComponent.tag_changed.connect(_on_tag_changed)

func _on_tag_changed(tag_name: StringName, is_present: bool) -> void:
	print("Tag alterada: ", tag_name, " presente: ", is_present)
```

Sinais comunicam eventos do Ability System ao jogo que o consome.

Use-os para atualizar apresentação ou outros sistemas do jogo.

Não use um sinal como substituto para uma consulta de estado documentada.

### 9. Entregue um pacote

Use `ASPackage` para agrupar efeitos, cues e eventos de entrega.

Adicione um nó `ASDelivery` a um projétil, área ou outro nó de cena apropriado.

Atribua o pacote e configure grupos de alvos e duração documentados.

`auto_connect` tenta conectar a sinais `Area2D` ou `Area3D` no nó pai.

`activate()` habilita a entrega; um argumento positivo substitui a duração configurada.

`one_shot` controla a desativação automática após uma entrega bem-sucedida.

`source_component` identifica o componente Ability System que iniciou a entrega quando necessário.

Leia `ASDelivery.xml` para conhecer o ciclo de vida e a validação de alvos exatos.

Não presuma que formas de colisão, grupos ou origem sejam criados automaticamente.

### 10. Use cues e eventos

Use cues para os efeitos de feedback descritos pela classe e configuração de recurso.

O projeto inclui classes como `ASCueAnimation` e `ASCueAudio`.

Consulte o XML antes de depender de um método de reprodução ou campo específico.

Use tags `EVENT` registradas para ocorrências transitórias.

Use as APIs documentadas de envio de eventos e os tipos de payload declarados.

O histórico de eventos serve a consultas reativas de curto prazo onde houver suporte.

Ele não é um log durável, diário de save game ou protocolo de servidor.

## Integração com LimboAI

Este repositório contém classes de ponte do Ability System para o LimboAI.

A ponte inclui ações e condições de Behavior Tree e uma classe de estado HSM documentadas.

Exemplos incluem ativar uma habilidade por tag, enviar ou aguardar um evento e consultar ativação ou tags.

Leia os XML correspondentes em [`src/doc_classes/`](https://github.com/brunosrz/AbilitySystem/tree/master/src/doc_classes).

O LimboAI tem uma referência separada em [`src/limboai/doc_classes/`](https://github.com/brunosrz/AbilitySystem/tree/master/src/limboai/doc_classes).

Use um nó de ponte somente quando a compilação escolhida incluir as classes necessárias do LimboAI.

Configure `asc_node_path`, tags e janelas de tempo conforme os campos documentados.

Não deduza o status de uma tarefa ou transição de estado pelo nome do nó.

Leia os XML de tarefas/estados e as regras de negócio do LimboAI.

Mantenha decisões de IA e execução do Ability System separadas na arquitetura do jogo.

## Limites de snapshots e rede

`ASStateSnapshot` captura e restaura dados documentados do Ability System.

`ASComponent.capture_snapshot()` captura o estado de um componente.

`ASComponent.apply_snapshot(tick)` tenta restaurar um tick capturado anteriormente.

O `ASStateCache` interno é documentado como buffer circular com tamanho padrão de 128 entradas.

Um recurso snapshot atribuído serve como fallback para armazenamento mais longo, conforme o XML.

Essas APIs não replicam o restante do mundo do jogo.

Elas não escolhem um modelo de autoridade do servidor nem definem RPCs para o jogo.

Elas não garantem simulação determinística entre máquinas diferentes.

Elas não sincronizam automaticamente nós, física, inventário, animação ou estado arbitrário do jogo.

Trate predição, reconciliação, autoridade, transporte e política de save game como trabalho do jogo.

Leia o XML relevante e teste o caso de uso exato antes de projetar uma solução de rede baseada em snapshots.

## Referência de API e regras de nomes

Os XML públicos das classes são a fonte de verdade para assinaturas e comportamentos documentados.

Confira herança, argumentos, padrões, enums, sinais e valores de retorno nesses arquivos.

Siga exatamente a grafia e o uso de maiúsculas/minúsculas do XML.

Classes e recursos do Ability System usam o prefixo `AS` e PascalCase.

Classes do LimboAI mantêm seus nomes documentados, como `BTPlayer` e `LimboState`.

Métodos e propriedades geralmente usam `snake_case`.

Use métodos `can_` para consultas e `try_` para tentativas quando o XML os definir.

Use `get_`, `has_` e `is_` de acordo com a semântica de retorno documentada.

Trate `_by_tag` e `_by_resource` como formas de seleção distintas.

Não deduza semântica por semelhança entre nomes de métodos.

`BUSINESS_RULES.pt.md` define regras de gameplay e convenções de API do Ability System.

`LIMBOAI_BUSINESS_RULES.pt.md` define convenções do projeto para a integração do LimboAI.

## Mapa da documentação

- [XML das classes do Ability System](https://github.com/brunosrz/AbilitySystem/tree/master/src/doc_classes)
- [XML das classes do LimboAI](https://github.com/brunosrz/AbilitySystem/tree/master/src/limboai/doc_classes)
- [Referência de classes gerada](https://github.com/brunosrz/AbilitySystem/tree/master/doc/source/classes)
- [Regras do Ability System (English)](https://github.com/brunosrz/AbilitySystem/blob/master/BUSINESS_RULES.md)
- [Regras do Ability System (Português)](https://github.com/brunosrz/AbilitySystem/blob/master/BUSINESS_RULES.pt.md)
- [Regras do LimboAI (English)](https://github.com/brunosrz/AbilitySystem/blob/master/LIMBOAI_BUSINESS_RULES.md)
- [Regras do LimboAI (Português)](https://github.com/brunosrz/AbilitySystem/blob/master/LIMBOAI_BUSINESS_RULES.pt.md)
- [Guia de instalação do plugin](https://github.com/brunosrz/AbilitySystem/blob/master/addons/ability_system/README.pt.md)
- [Guia de uso para LLMs](https://github.com/brunosrz/AbilitySystem/blob/master/LLM.md)
- [Notas de lançamento em inglês](https://github.com/brunosrz/AbilitySystem/blob/master/release_note.md)
- [Notas de lançamento em português](https://github.com/brunosrz/AbilitySystem/blob/master/release_note.pt.md)

## Compilar a partir do código-fonte

As dependências C++ são fixadas como submódulos Git neste repositório.

Clone inicializando recursivamente os submódulos:

```bash
git clone --recurse-submodules https://github.com/brunosrz/AbilitySystem.git
```

Em um checkout existente, inicialize as dependências fixadas com:

```bash
git submodule update --init --recursive
```

A configuração de build está em `deps.env`.

Os commits de submódulos fixam as revisões de código das dependências.

Use a documentação de contribuidores e os workflows de CI para comandos de build e detalhes de toolchain.

Este guia para consumidores não garante suporte a toda toolchain local ou plataforma.

## Disponibilidade de plataformas

A CI do projeto define jobs de build para GDExtension e módulos nativos.

A existência de um job de workflow não prova, por si só, que um binário foi produzido com sucesso.

Os assets anexados a uma release específica mostram quais artefatos foram realmente publicados.

Use esses assets e seus checksums ao escolher um alvo.

Não presuma que todas as releases contenham as mesmas plataformas, arquiteturas ou tipos de build.

Este README não promete uma matriz de plataformas.

## Limites de uso e contribuição

Este README explica como um projeto de jogo consome o Ability System.

Ele não é um guia para contribuir com alterações neste repositório.

Para alterações, builds, testes, formatação, dependências ou Git, leia [`AGENTS.md`](https://github.com/brunosrz/AbilitySystem/blob/master/AGENTS.md).

Para uso em um jogo, comece pelo XML da classe relevante e pelas regras de gameplay.

Quando documentação, exemplos e API divergirem, confira a revisão exata do código.

Use o XML de classe como contrato da API exposta.

Use o código de implementação apenas como contexto adicional se a documentação pública estiver incompleta.

Não prometa comportamentos que a compilação selecionada e seus testes não demonstrem.
