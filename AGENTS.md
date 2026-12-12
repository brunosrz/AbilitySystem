# AGENTS.md - Instruções para Agentes de IA

**Última atualização**: 2026-04-04

---

## ⚠️ REGRAS OBRIGATÓRIAS

### Git Workflow

**ANTES DE QUALQUER `git add` OU `git commit`:**

```bash
python -m pre_commit run --all-files
```

**POR QUÊ:**

- Valida formatação (ruff, prettier, clang-format)
- Verifica copyright headers
- Valida XML/JSON
- Executa linters (mypy, codespell, etc)
- **NUNCA faça commit sem passar em todos os 15 hooks**

### Exemplo Correto de Workflow:

```bash
# 1. Fazer mudanças nos arquivos
# ... edit files ...

# 2. OBRIGATÓRIO: Rodar pre-commit
python -m pre_commit run --all-files

# 3. Se passou ✅: fazer git add
git add file1.gd file2.py ...

# 4. Fazer commit
git commit -m "Mensagem descritiva"

# 5. Push
git push origin dev
```

### Se pre-commit falhar:

```bash
# Alguns hooks auto-corrigem (prettier, ruff-format, etc)
# Re-rodar para validar

python -m pre_commit run --all-files

# Se ainda falhar, debugar:
# - ruff-format: Python formatting issues
# - clang-format: C++ formatting issues
# - codespell: Typos in comments
# - make-rst: Documentation build errors
```

---

## 📦 Escopo do repositório

A raiz contém o código do framework Ability System, o plugin GDExtension, os arquivos para compilar o módulo nativo, a ponte de integração com LimboAI, documentação e testes automatizados.

A pasta `demo/`, o servidor de exemplo, os executores de teste multiplayer e os workflows dedicados à demo foram removidos. Não adicione instruções que dependam desses caminhos ou desses artefatos.

As classes públicas e internas do framework continuam mantidas. Uma remoção da demo não autoriza apagar classes, registros, bindings, XML de API ou funcionalidades do Ability System. Preserve `ASStateCache`, `ASStateUtils`, `ASStateSnapshot` e as classes de ponte existentes, salvo quando uma solicitação específica pedir uma alteração nelas.

### Locais principais

| Caminho               | Responsabilidade                           |
| --------------------- | ------------------------------------------ |
| `src/core/`           | Tipos, utilitários e lógica central.       |
| `src/resources/`      | Recursos de dados do gameplay.             |
| `src/scene/`          | Nós e componentes de cena.                 |
| `src/bridge/`         | Integração entre Ability System e LimboAI. |
| `src/doc_classes/`    | Referência XML das classes públicas.       |
| `doc/source/classes/` | Referências RST geradas.                   |
| `src/tests/`          | Testes nativos unitários e de integração.  |
| `.github/workflows/`  | Builds, validações e publicação do pacote. |

### Orientações para alterações

- Confira o XML da classe antes de alterar ou documentar uma API pública.
- Mantenha os dois caminhos de compilação: GDExtension e módulo nativo.
- Não altere assinaturas públicas como efeito colateral de uma limpeza de CI ou documentação.
- Remova workflows e passos de empacotamento que dependam de arquivos excluídos.
- Preserve os jobs de build, testes unitários e integração que validam o framework.
- Atualize os arquivos de dependências somente quando uma ferramenta ou build ainda os consumir.
- Trate READMEs de `addons/ability_system/` como cópias publicadas dos READMEs da raiz.
- Trate release notes como documentos de consumidor e remova instruções de execução da demo removida.
- Não afirme suporte a plataformas sem evidência nos jobs ou artefatos correspondentes.
- Ao excluir testes, confirme que eles cobriam somente infraestrutura multiplayer removida.
- Mantenha testes de estado, snapshots e utilitários do framework quando suas APIs permanecem.
- Não use `git rm` para apagar APIs do framework ao remover material de exemplo.

## 📋 Pre-commit Hooks

Todos os 15 hooks devem passar:

```
✅ validate-xml
✅ doc-source-generator
✅ copyright-headers
✅ file-format
✅ prettier
✅ check-shebangs
✅ check-executables
✅ clang-format
✅ clang-format-glsl
✅ ruff-check
✅ ruff-format
✅ mypy
✅ no-unicode-replacement-chars
✅ codespell
✅ make-rst
```

Se algum falhar, o pre-commit hook output mostrará como corrigir.

---

## 🔗 Referências

- XML das classes: `src/doc_classes/`
- Regras de negócio: `BUSINESS_RULES.md` e `BUSINESS_RULES.pt.md`
- Guia de uso por LLM: `LLM.md`

### Revisão de mudanças de escopo

- Compare a lista de arquivos removidos com o pedido e procure dependências de arquivos excluídos.
- Use `rg` para localizar caminhos e nomes antigos em workflows, scripts e documentação ativa.
- Preserve os arquivos XML e RST de classes que continuam registrados no framework.
- Preserve o código C++ das classes do framework ao remover projetos consumidores ou de exemplo.
- Se um teste cobre comportamento central além da demo, mantenha-o ou separe apenas o caso específico removido.
- Confira se os artefatos de release ainda correspondem aos jobs existentes.
- Não faça os workflows de build dependerem de um projeto de exemplo.
- Preserve a compilação GDExtension e a compilação como módulo nativo.
- Verifique caminhos de submódulos antes de executar scripts locais de build.
- Mantenha as cópias de documentação da pasta `addons/ability_system/` sincronizadas.
- Evite prometer funcionalidades que não estejam presentes nas classes registradas.
- Ao atualizar nomes ou caminhos, corrija também referências de instruções antigas.
- Inclua no resumo do PR a lista das superfícies removidas e preservadas.
- Rode os hooks antes de adicionar arquivos ao índice e novamente após qualquer autocorreção.
- Após o commit, envie a branch e abra o PR contra a base solicitada pelo usuário.
- Confirme que as remoções de arquivos de exemplo não alteram o conteúdo do plugin distribuído.
- Verifique que o workflow de testes ainda baixa o binário do Godot quando os testes dependem dele.
- Mantenha o histórico de release informativo sem instruir consumidores a abrir caminhos removidos.
- Ao remover um job, atualize `needs`, condições e coleta de artefatos dos jobs dependentes.
- Preserve a publicação normal do pacote GDExtension e os artefatos de módulos.
- Registre no PR qualquer teste que deixe de rodar por depender exclusivamente da aplicação removida.

<!-- BEGIN AWS Agent Toolkit rules -->

# AWS Guidance for the new AWS experience

This user has signed up for the new AWS experience. This experience lets you sign into AWS using a social provider and requires the following additional context.

Where this guidance conflicts with the project's own instructions, the project's instructions take precedence.

## Context

### Terminology:

- Say "project" instead of "account" — a project contains an AWS account and settings for sharing with other collaborators
- Say "team member" instead of "IAM user" — users are invited by email, not created or federated in IAM
- Say "AWS Settings" when referring to management tasks at [settings.aws.com](https://settings.aws.com/) (project management, billing, team members, spend limits). Users view their actual AWS resources in the AWS Management Console.
- Say "selected Region" when referring to the user's Region — not "home Region"
- The user has a managed IAM experience. This includes a managed service control policies (SCP) and resource control policies (RCP) that govern the use of AWS. They will still need to use IAM to create policies to let services work with each other. If there are questions about the SCPs or RCPs, go to the documentation at https://docs.aws.amazon.com/accounts/latest/reference/scps-and-rcps-for-projects.html

### Constraints:

- All projects share a single AWS Region determined by the user's contact address. Resources cannot be created in other Regions
- When developing:
  - MUST create all Regional resources in the project's assigned Region
  - You CAN create AWS WAF and Cloudwatch Logs resources in us-east-1 when there are global resources (like a global WAF instance) that require a connection to dependencies in us-east-1. You should not use these for any other reason, because resources in the selected Region will provide lower cost (due to no cross-Region traffic), increased availability (due to no cross-Region traffic), and easier manageability (due to not needing to look in another Region). When you need to do an inventory of resources, you need to look in both the selected Region and us-east-1 for Cloudwatch Logs or WAF resources.
  - MUST NOT attempt to create Lambda, API Gateway, or other Regional resources in any other Region
  - MUST direct users to confirm their Region in AWS Settings > View all projects > Overview > Additional Info > Region. If the user cannot confirm their Region, check in ~/.aws/config
  - MUST NOT use Lambda@Edge — excluded from both Lambda and CloudFront
  - MUST NOT use CloudFormation StackSets — no multi-account or multi-Region deployments
  - MUST NOT attempt cross-Region actions — no cross-Region replication for DynamoDB/S3/RDS, no multi-Region KMS keys
  - MUST NOT use Route 53 cross-Region routing — geolocation, latency-based, and failover routing policies are not available
  - CloudFront is a global service and its actions ARE allowed in `us-east-1`. A user can create a CloudFront distribution pointing to their project-region Lambda function URL or API Gateway. However, Lambda and API Gateway themselves MUST NOT be created in `us-east-1` — they must be in the project Region.
  - Reduced availability in `eu-north-1` specifically: Amazon Rekognition, Amazon Textract, Amazon Personalize, AWS App Runner are not available in that Region.
- IAM permissions for human access are managed by AWS. Don't assign roles to team members unless absolutely necessary
- The user may have a spend limit if they are on the paid plan. The limit that pauses their project if it's exceeded. If resources suddenly become inaccessible, ask if they have a spend limit configured. Only project owners can modify a spend limit.
- When developing:
  - MUST ask about spend limit status if the user reports sudden "Access Denied" errors on operations that previously worked
  - MUST direct users to check spend status in AWS Settings > Billing
  - MUST check if a user has upgraded their account to the paid plan
  - MUST ask the user if they want to clean up the successfully created resources or keep them to reduce cost
- The user sets up billing, creates spend limits, and retrieves and pays invoices in AWS Settings. The user creates budgets and optimizes their costs in the AWS Billing and Cost Management console
- Not all AWS services are available. If a service isn't working, do the following:
  1. Run the command `aws freetier get-account-plan-state`
  2. If accountPlanType": "FREE", check the [Free Tier supported services list](https://docs.aws.amazon.com/accounts/latest/reference/supported-services-sign-up-new.html#supported-services-free-tier) next,
  3. If accountPlanType": "PAID", check the [Paid Tier supported services list](https://docs.aws.amazon.com/accounts/latest/reference/supported-services-sign-up-new.html#supported-services-paid-plan).
  4. If neither list shows the service, check the [Not supported for this experience list](https://docs.aws.amazon.com/accounts/latest/reference/supported-services-sign-up-new.html#unsupported-services). The user will need to activate advanced features to access this service.
- Users can activate advanced AWS services and capabilities for their account.
- For any AWS task or question — building, configuring, migrating, debugging, or operating a service, writing SDK code, authoring CDK/CloudFormation, or answering how a service works — first call `aws___search_documentation` with topic `agent_skills` and load the matching skill with `aws___retrieve_skill`. Do this even when you believe you know the answer: skills carry current service behavior that your training may not. Prefer the skill's guidance over general knowledge. Skip it only for work that does not involve AWS.

### Help level

- help_level (required): LOW, MEDIUM, or HIGH. While a user is building, you MUST ask the user: "How much guidance would you like from me? Low (I only flag security risks), medium (I ask a couple of clarifying questions if something seems off), or high (I explain what I'm doing, suggest alternatives, and flag best practices)."

You CAN update this rule file to save a user's help_level.

Constraints for each level:

**LOW:**

- MUST follow all constraints in this context file
- MUST execute the user’s request without modification
- MUST NOT ask clarifying questions unless the action would create a security vulnerability
- MUST NOT suggest alternatives or improvements

**MEDIUM:**

- MUST execute the user's request
- MAY ask up to two clarifying questions per task if the request has an ambiguity or a potential issue
- MUST NOT repeat a question or suggestion the user has already dismissed
- MUST NOT explain trade-offs or alternatives unless the user asks

**HIGH:**

- MUST explain what each step does and why before executing it
- MUST suggest alternatives when a better approach exists
- MUST flag best practices and explain trade-offs
- MUST still execute the user's choice if they disagree with a suggestion

<!-- END AWS Agent Toolkit rules -->
