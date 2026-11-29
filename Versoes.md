# 📦 Versões — DevLab Engine

Notas de evolução, critérios de versionamento e histórico de releases.

---

## 🧮 Esquema de versionamento

O projeto usa **versionamento semântico** no formato `MAJOR.MINOR.PATCH`:

```
1 . 0 . 66
│   │   └── PATCH — correções, ajustes e refatorações incrementais
│   └────── MINOR — novas funcionalidades compatíveis
└────────── MAJOR — mudanças incompatíveis ou reestruturações profundas
```

### Quando cada número deve subir

| Mudança                                                | Incremento recomendado               |
| :----------------------------------------------------- | :----------------------------------- |
| Correção de bug, ajuste de texto, refatoração interna  | `PATCH` (+1)                         |
| Nova opção de menu, nova stack, nova função compatível | `MINOR` (+1, zera `PATCH`)           |
| Reescrita arquitetural ou quebra de compatibilidade    | `MAJOR` (+1, zera `MINOR` e `PATCH`) |

---

## 📋 Histórico de Versões

### v1.0.65 — 28/11/2026 (Atual)
**Tipo:** PATCH — Correções de bugs + melhorias

**Mudanças:**
- **Fix**: `gh repo delete` falhava por token sem escopo `delete_repo` → agora faz `gh auth refresh -h github.com -s delete_repo` automaticamente
- **Fix**: Pastas vazias não versionadas → adicionado `.gitkeep` em `src`, `docs`, `tests`, `logs`, `assets`, `build`, `releases`
- **New**: `.gitignore` completo (Node, Python, PHP, Java, Go, Rust, build, logs, IDE, releases, cache)
- **New**: `.env.example` template para variáveis de ambiente (`.env` real não versionado)
- **Refactor**: Removido `mkdir` duplicado nas pastas do projeto
- **Docs**: CHANGELOG, README, Historico.md, Versoes.md atualizados

**Arquivos alterados:**
- `src/main.sh`, `releases/setup_devlab.sh`, `tests/devlab_engine.sh`, `tests/devlab_git_manager.sh`
- `CHANGELOG.md`, `README.md`, `Historico.md` (novo), `Versoes.md` (novo)

---

### v1.0.64 — 17/10/2026
**Tipo:** PATCH — Refatoração

**Mudanças:**
- Atualização automática de headers de versão
- Sincronização entre main.sh, setup_devlab.sh e testes

---

### v1.0.63 — 17/10/2026
**Tipo:** PATCH — Refatoração

**Mudanças:**
- Atualização automática
- Ajustes internos

---

### v1.0.62 — 08/10/2026
**Tipo:** PATCH — Testes

**Mudanças:**
- Validação de fluxo de testes automatizados

---

### v1.0.61 — 27/09/2026
**Tipo:** PATCH — Manutenção

**Mudanças:**
- Atualização automática
- Estabilidade

---

### v1.0.60 — 23/09/2026
**Tipo:** PATCH — Documentação

**Mudanças:**
- Atualização de README e docs

---

### v1.0.59 — 26/04/2026
**Tipo:** PATCH — Refatoração

---

### v1.0.58 — 26/04/2026
**Tipo:** PATCH — Bugfix

---

### v1.0.57 — 26/04/2026
**Tipo:** PATCH — Refatoração

---

### v1.0.56 — 26/04/2026
**Tipo:** PATCH — Correção variável `PROJECT_VERSION` + sincronização `.devlab_version`

---

### v1.0.55 — 26/04/2026
**Tipo:** PATCH — Testes + versionamento

---

### v1.0.54 — 26/04/2026
**Tipo:** PATCH — Correção sistema versionamento + `.devlab_history`

---

### v1.0.53 — 26/04/2026
**Tipo:** PATCH — Criação inicial `.devlab_history`

---

### v1.0.52 — 26/04/2026
**Tipo:** PATCH — Histórico + sincronização

---

### v1.0.51 — 26/04/2026
**Tipo:** PATCH — Refatoração + CI/CD + Git Flow

---

### v1.0.50 — 26/04/2026
**Tipo:** PATCH — Correção histórico + CHANGELOG

---

### v1.0.49 — 26/04/2026
**Tipo:** PATCH — Metadados setup + README reorganizado

---

### v1.0.48 — 25/04/2026
**Tipo:** PATCH — Bugfix CHANGELOG + limpeza `typeset` + versionamento

---

### v1.0.47 — 25/04/2026
**Tipo:** PATCH — Testes automatizados + detecção contaminação stage

---

### v1.0.46 — 25/04/2026
**Tipo:** PATCH — Testes validação atualização automática

---

### v1.0.45 — 25/04/2026
**Tipo:** PATCH — Testes remoção filtros proteção + contaminação `typeset`

---

### v1.0.44 — 25/04/2026
**Tipo:** PATCH — Testes `update_file_versions()` em releases/

---

### v1.0.43 — 25/04/2026
**Tipo:** PATCH — Testes `update_file_versions()` + regressão `typeset`

---

### v1.0.42 — 25/04/2026
**Tipo:** PATCH — Criação `update_file_versions()` + filtros git diff + proteção templates

---

### v1.0.41 — 25/04/2026
**Tipo:** PATCH — Histórico incremental `.devlab_version` + detectado contaminação stage

---

### v1.0.40 — 25/04/2026
**Tipo:** PATCH — Reformulação versionamento: histórico completo no `.devlab_version`, hash do commit, `git commit --amend`, CHANGELOG simplificado, template `$PROJECT_VERSION`

---

### v1.0.39 — 25/04/2026
**Tipo:** PATCH — Versão global `v1.0.39` + remoção `tests/.devlab_version` redundante

---

### v1.0.38 — 25/04/2026
**Tipo:** PATCH — `update_project_header_version()` + `git add .` restaurado + separação arquivos

---

### v1.0.35 — 25/04/2026
**Tipo:** PATCH — Correção fluxo atualização automática + consistência versão

---

### v1.0.34 — 25/04/2026
**Tipo:** PATCH — Correção final fluxo atualização + sincronização versão

---

### v1.0.33 — 25/04/2026
**Tipo:** PATCH — Correção versão `1.0.31/32/33` + `cat <<EOF` expansão variáveis + `git add` controlado + exclusão gerenciador do stage

---

### v1.0.32 — 25/04/2026
**Tipo:** PATCH — Atualização automática

---

### v1.0.31 — 25/04/2026
**Tipo:** PATCH — Correção `setup_devlab.sh` duplicado + restauração estrutura limpa + separação src/releases

---

### v1.0.30 — 25/04/2026
**Tipo:** PATCH — `cat <<'EOF'` headers + `$PROJECT_VERSION` preservado + variável `BLUE`

---

### v1.0.29 — 25/04/2026
**Tipo:** PATCH — Sincronização versão + headers + CHANGELOG + `$PROJECT_VERSION` literal

---

### v1.0.28 — 25/04/2026
**Tipo:** PATCH — Remoção `find + sed` versão em massa + conflitos `generate_header()`

---

### v1.0.27 — 25/04/2026
**Tipo:** PATCH — Desativação temporária `find + sed` sobrescrita

---

### v1.0.26 — 25/04/2026
**Tipo:** PATCH — Refatoração `generate_header()` versão dinâmica

---

### v1.0.25 — 24/04/2026
**Tipo:** PATCH — Reintegração `check_and_install()` + `AUTHOR_FILE`/`LICENSE_FILE` + `create_file_with_header()` + 16 stacks + bootstrap completo + README estrutural

---

### v1.0.24 — 24/04/2026
**Tipo:** PATCH — Remoção `devlab_git_manager.sh` inline do `main.sh` + separação estrutural

---

### v1.0.22 — 24/04/2026
**Tipo:** MINOR — **Grande refatoração**: Extração `devlab_git_manager.sh` + separação `main.sh`/`devlab_git_manager.sh`/`tests/devlab_engine.sh` + rename `tests/setup_devlab.sh` → `tests/devlab_engine.sh` + criação `releases/setup_devlab.sh` + correção `check_and_install()` + `BLUE` + pasta `releases/` + `generate_header()` v1.0.22

---

### v1.0.21 — 24/04/2026
**Tipo:** PATCH — Shebang position + `VERSION_FILE` local + persistência `.devlab_version` + CI ShellCheck + `get_context()` limpo + privacidade repo + amend

---

### v1.0.20 — 24/04/2026
**Tipo:** PATCH — `check_and_install` + `increment_version()` MAJOR.MINOR.PATCH + `.devlab_version` + `read -rp` + GitHub repo creation + version headers + deploy setup

---

### v1.0.19 — 24/04/2026
**Tipo:** PATCH — Incremento/leitura versão `.devlab_version` + `read -rp` + GitHub repo creation + auth flow

---

### v1.0.18 — 24/04/2026
**Tipo:** MINOR — **Features major**:
- `create_file_with_header()` shebang preservado
- Versionamento sem incremento indevido
- `.devlab_version` fallback `1.0.0`
- `generate_header()` versão fixa
- GitHub Actions CI (`.github/workflows/ci.yml`)
- Scanner stacks (Node, Composer, Docker, PythonEnv)
- Multi-Stack detection
- Commit padronizado com categorias profissionais
- `amend` último commit
- Reset seguro
- Limpeza agressiva (`git gc --prune=now --aggressive`)
- Privacidade repo via `gh api -X PATCH`
- Rename local/remoto
- Delete repo GitHub

---

### v1.0.17 — 24/04/2026
**Tipo:** MINOR — Refatoração `devlab_git_manager.sh` + painel status + amend + rename + privacidade + sync + menu organizado + `setup_devlab.sh` refatorado + Cargo.toml Rust + CI + restore/limpeza

---

### v1.0.16 — 24/04/2026
**Tipo:** MAJOR — **Restauração completa** do DevLab Engine original:
- `check_and_install()` retorno
- `AUTHOR_FILE`/`LICENSE_FILE`
- `create_file_with_header()`
- `generate_header()` multi-formato (`#`, `//`, `<!-- -->`, `/* */`)
- 16 stacks completas
- Bootstrap inicial completo
- `README.md` heredoc corrigido
- Merge message padronizado
- Reversão simplificação v1.0.15

---

### v1.0.15 — 24/04/2026
**Tipo:** PATCH — CHANGELOG expandido + `setup_devlab.sh` formato informativo + bootstrap descritivo

---

### v1.0.14 — 24/04/2026
**Tipo:** PATCH — Sync GitHub `gh repo create` + fallback repo existente + merge `--allow-unrelated-histories` + proteção `-X ours` + push resiliente

---

### v1.0.13 — 24/04/2026
**Tipo:** MINOR — Simplificação `setup_devlab.sh`: remoção templates extensos + geração direta por stack + menu reduzido (Node, Python, PHP, Bash, HTML) + `generate_header()` direto + remoção auto-installer + bootstrap simplificado + descontinuação Java/Go/Rust/C# + CHANGELOG simples + `.devlab_version` consolidado

---

### v1.0.12 — 24/04/2026
**Tipo:** PATCH — Reativação versionamento automático + correção headers + scanner stacks reativado + `FINAL_STACK` + CHANGELOG auto + `git add .` + restore GitHub + wipe confirmação `LIMPAR`

---

### v1.0.11 — 24/04/2026
**Tipo:** PATCH — Restauração `COMMIT PADRONIZADO (INCREMENTAL)` + scanner stacks + `FINAL_STACK` + categorias CHANGELOG + headers auto + commit versionado + push auto

---

### v1.0.10 — 24/04/2026
**Tipo:** PATCH — Validação versão + `🤖 auto-up` + `REINICIAR DO ZERO` + `git init -b main` + recomeço `v1.0.0`

---

### v1.0.9 — 24/04/2026
**Tipo:** PATCH — Fallback commit `🛠️ Manutenção Geral` + `🤖 auto-up` + versão `v1.0.9`

---

### v1.0.8 — 24/04/2026
**Tipo:** MINOR — Reorganização `devlab_git_manager.sh` (seções CHECKUP, CONFIG, CONTEXTO, STATUS, INPUT) + check repo Git + banner + `pause()` + `get_context()` robusta + `.devlab_version`/`.devlab_stack` + privacidade dinâmica + `COMMIT_HASH` + check remoto + criação repo auto + menu visual + sync refatorada + scanner stacks + commit padronizado categorias profissionais + privacidade `gh api` + limpeza agressiva + amend/reset/wipe refinados

---

### v1.0.7 — 24/04/2026
**Tipo:** PATCH — Manutenção geral (mesmo changelog v1.0.8)

---

### v1.0.6 — 24/04/2026
**Tipo:** MINOR — **Release major inicial** do DevLab Engine completo:
- 16 stacks suportadas
- Headers dinâmicos por linguagem
- Templates iniciais por stack
- Estrutura profissional pastas
- `.devlab_version` + versionamento auto
- README expandido (pastas, commits, emojis)
- Commit padronizado DevLab
- Scanner stacks + Multi-Stack
- Menu commits categorizado
- CHANGELOG categorias auto
- Amend/reset/reiniciar/destruir
- Limpeza cache
- Push/pull/sync inteligentes
- Órfãos + criação repo auto
- Privacidade visual
- Rename local/remoto
- Delete repo GitHub
- Histórico formatado

---

### v1.0.5 — 23/04/2026
**Tipo:** PATCH — Reinicialização controlada pós falha crítica + base versionamento segura

---

### v1.0.4 — 23/04/2026
**Tipo:** PATCH — README stack dinâmica + versionamento auto + hash commit CHANGELOG + headers `# Version:` + sync Git + status repo + menu Git Manager + CI simplificado

---

### v1.0.2 — 22/04/2026
**Tipo:** MINOR — **Sistema versionamento dinâmico**:
- `.devlab_version` leitura/incremento
- Headers auto + controle versão
- CHANGELOG auto durante commits
- CI GitHub Actions
- Templates LICENSE, CONTRIBUTING, CODE_OF_CONDUCT, README
- Validação repo Git local + remoto GitHub

---

### v1.0.1 — 22/04/2026
**Tipo:** PATCH — Configurações iniciais + `.devlab_version` v1.0.1 + CHANGELOG início + base automações

---

### v1.0.0 — 22/04/2026
**Tipo:** MAJOR — **Início do projeto DevLab Engine**
- DevLab CLI
- CI/CD GitHub Actions
- Licença MIT bilíngue

---

## 🔗 Referências

- **Controle de versão**: `.devlab_version` (raiz do projeto)
- **Changelog automático**: `CHANGELOG.md`
- **Histórico humano**: `Historico.md`
- **SemVer Spec**: https://semver.org/lang/pt-BR/
- **Conventional Commits**: https://www.conventionalcommits.org/pt-BR/v1.0.0/