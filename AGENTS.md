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
