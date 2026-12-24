# Registro de Acertos do Projeto

Registro persistente de soluções validadas, ajustes bem-sucedidos, comandos comprovados e padrões que funcionaram no projeto.
Consulte este arquivo junto com `AGENTS.md`, `docs/memoria-projeto.md` e `docs/erros.md` antes de propor mudanças equivalentes.

## Regras de registro
- Registre apenas soluções ou comandos validados em execução real (consolidação padrão via `/chaveiro`).
- Inclua **data**, **contexto/arquivo**, **solução/padrão** e **impacto/verificação**.
- Nunca apague entradas antigas; preserve o histórico.
- Não registre segredos, tokens, senhas, caminhos locais absolutos ou IPs privados.

---

## Histórico de Acertos
- [2026-12-24] **Arquivo/Contexto:** `README.md` | **Solução:** Substituída referência `LICENSES.md` por `LICENSE.md` na estrutura de pastas (linha 38) e na tabela de documentação (linha 199). | **Verificação:** `grep -n 'LICENSE' README.md` → 2 matches a `LICENSE.md`, 0 a `LICENSES.md`; `test -f LICENSE.md` → arquivo existe.
- [2026-11-29] **Arquivo/Contexto:** `CHANGELOG.md`, `devlab_git_manager.sh`, `releases/setup_devlab.sh`, `src/main.sh`, `tests/devlab_engine.sh` | **Solução:** Criação automática de `.gitkeep` nas pastas do projeto, `.gitignore` com regras padrão e `.env.example` como template de variáveis de ambiente. | **Verificação:** `CHANGELOG.md` v1.0.65; `test -f .gitignore` e `test -f .env.example`.
- [2026-11-29] **Arquivo/Contexto:** `devlab_git_manager.sh` | **Solução:** Auto-refresh do token GH CLI com escopo `delete_repo` ao falhar exclusão de repositório no GitHub. | **Verificação:** `CHANGELOG.md` v1.0.65.
- [2026-04-26] **Arquivo/Contexto:** `setup_devlab.sh`, testes | **Solução:** Correção da variável `PROJECT_VERSION` no setup e testes; ajuste na leitura da versão atual; sincronização do `.devlab_version`. | **Verificação:** `CHANGELOG.md` v1.0.56.
- [2026-04-26] **Arquivo/Contexto:** `.devlab_history` | **Solução:** Criação inicial do `.devlab_history` com histórico completo de versões. | **Verificação:** `CHANGELOG.md` v1.0.53; arquivo `.devlab_history` existe.
- [2026-04-25] **Arquivo/Contexto:** `CHANGELOG.md`, `src/main.sh`, `releases/setup_devlab.sh` | **Solução:** Corrigido bloco de geração automática do `CHANGELOG.md`; removidos resíduos de `typeset` inseridos indevidamente. | **Verificação:** `CHANGELOG.md` v1.0.48.
- [2026-04-25] **Arquivo/Contexto:** `update_file_versions()` | **Solução:** Criada função para atualizar apenas arquivos já gerados com versão fixa, com filtro `git diff --name-only` e proteção para arquivos de controle. | **Verificação:** `CHANGELOG.md` v1.0.42.
- [2026-04-25] **Arquivo/Contexto:** Sistema de versionamento automático | **Solução:** Reformulado para registrar histórico completo no `.devlab_version` com hash do commit, descrição e data. | **Verificação:** `CHANGELOG.md` v1.0.40.
- [2026-12-24] **Arquivo/Contexto:** `src/main.sh` | **Solução:** Substituído header estático + `clear` por funções `clear_screen()` (limpa apenas se terminal) e `pause()` (input ENTER). | **Verificação:** `diff src/main_old.sh src/main.sh` → 203 blocos diferentes; `bash -n src/main.sh` → exit 0.
- [2026-12-24] **Arquivo/Contexto:** `src/main.sh` | **Solução:** `ensure_gh_auth()` atualizado com detecção de chave SSH em `~/.ssh/id_*` e fallback para autenticação Web/HTTPS. | **Verificação:** `diff src/main_old.sh src/main.sh` → nova detecção SSH + `gh auth login` com retorno de código.
- [2026-12-24] **Arquivo/Contexto:** `src/main.sh` | **Solução:** Substituído `get_current_version()` + `increment_version()` por `compute_next_version()` + `persist_version_strategy()` + `update_file_versions()`, com suporte a modo estável (patch automático) e inicial (alpha/beta/estável). | **Verificação:** `diff src/main_old.sh src/main.sh` → novas funções de versionamento; `bash -n src/main.sh` → exit 0.
- [2026-12-24] **Arquivo/Contexto:** `src/main.sh` | **Solução:** Adicionado suporte a stacks Ruby, Flutter e Vanilla além das existentes (HTML, CSS, JS, TS, Node, Python, PHP, Java, Go, Rust, C#, Kotlin, Swift, Bash). | **Verificação:** `diff src/main_old.sh src/main.sh` → casos `case` adicionados para Ruby, Flutter, Vanilla.
- [2026-12-24] **Arquivo/Contexto:** `src/main.sh` | **Solução:** Adicionadas funções `create_file_with_header()`, `create_index_with_backup()` e `ensure_agents_gitignore()` para criação de arquivos com header e atualização de `.gitignore` com `.opencode/` e `AGENTS.md`. | **Verificação:** `diff src/main_old.sh src/main.sh` → novas funções; `bash -n src/main.sh` → exit 0.
- [2026-12-24] **Arquivo/Contexto:** `src/main.sh` | **Solução:** Adicionado sistema de templates para geração de `AGENTS.md`, comandos (`/arquiteto`, `/oraculo`, `/escolhido`, `/agente`, `/operador`, `/chaveiro`) e 29 skills em `.opencode/skills/`. | **Verificação:** `diff src/main_old.sh src/main.sh` → funções `write_*_template()` e `write_command_*()` adicionadas.
<!-- Exemplo:
- [AAAA-MM-DD] **Arquivo/Contexto:** ... | **Solução:** ... | **Verificação:** ...
-->
