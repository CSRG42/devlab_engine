# Registro de Erros do Projeto

Registro persistente de bugs, falhas de compilação, regressões e erros reais encontrados e resolvidos ao longo do desenvolvimento.
Consulte este arquivo junto com `AGENTS.md`, `docs/memoria-projeto.md` e `docs/acertos.md` antes de planejar (`/arquiteto`), depurar ou implementar (`/escolhido`).

## Regras de registro
- Registre apenas erros reais reproduzidos ou observados (consolidação padrão via `/chaveiro`).
- Inclua **data**, **contexto/arquivo**, **sintoma/erro**, **causa raiz** e **correção aplicada**.
- Nunca apague entradas antigas; preserve o histórico.
- Não registre segredos, tokens, senhas, caminhos locais absolutos ou IPs privados.

---

## Histórico de Erros
- [2026-12-24] **Arquivo/Contexto:** `CHANGELOG.md` | **Erro:** Entrada da versão 1.0.65 (29/11/2026) removida; data da versão alterada para 28/11/2026, regredindo o histórico. | **Causa raiz:** Reescrita/regeneração do changelog durante atualização automática removeu a entrada mais recente. | **Correção:** Pendente — restaurar entrada `[1.0.65] - 2026-11-29` no `CHANGELOG.md`.
- [2026-12-24] **Arquivo/Contexto:** `tests/*.sh` | **Erro:** Testes unitários não possuem asserções (`assert`/`PASS`/`FAIL` = 0 em todos os 5 arquivos de teste). | **Causa raiz:** Scripts de teste são menus interativos espelhando código de produção, sem validação de comportamento. | **Correção:** Pendente — implementar testes com asserções reais.
- [2026-04-25] **Arquivo/Contexto:** `src/main.sh`, `releases/setup_devlab.sh` | **Erro:** Contaminação de stage com multiplicação massiva de `typeset`. | **Causa raiz:** Regressão severa de contaminação de stage durante execuções de testes automatizados. | **Correção:** Removidos resíduos de `typeset` na v1.0.48.
- [2026-04-25] **Arquivo/Contexto:** `setup_devlab.sh`, `src/main.sh` | **Erro:** Contaminação com múltiplas inserções de `typeset`. | **Causa raiz:** Remoção de proteções reabre risco de alterar arquivos críticos de template e release. | **Correção:** Pendente — eliminar uso permissivo de `git add .`.
- [2026-04-25] **Arquivo/Contexto:** arquivos de release/template | **Erro:** Contaminação de stage. | **Causa raiz:** Filtro ainda precisa excluir com mais precisão arquivos de release/template. | **Correção:** Pendente — ajustar filtro de versionamento.
- [2026-04-25] **Arquivo/Contexto:** `src/main.sh`, `releases/setup_devlab.sh` | **Erro:** Inserção repetida de `typeset`. | **Causa raiz:** Vazamento de estado do shell durante o processo de commit. | **Correção:** Pendente — controle mais rígido sobre `git add`.
- [2026-12-24] **Arquivo/Contexto:** `src/main.sh` | **Erro:** `update_file_versions()` usa `git diff --name-only` e pode alterar arquivos não intencionais se houver mudanças pré-existentes no working tree. | **Causa raiz:** O filtro processa todos os arquivos modificados no diff, não apenas os do escopo da alteração. | **Correção:** Pendente — limitar escopo do `sed -Ei` aos arquivos da tarefa aprovada.
- [2026-12-24] **Arquivo/Contexto:** `src/main.sh` | **Erro:** `clear_screen()` só limpa o terminal se `[[ -t 1 ]]` (é um terminal interativo); em CI ou execução não interativa pode deixar resíduos de saída. | **Causa raiz:** Condição `[[ -t 1 ]]` impede limpeza em ambientes não-TTY. | **Correção:** Pendente — avaliar comportamento em CI/cron.
- [2026-12-24] **Arquivo/Contexto:** `ensure_gh_auth()` com detecção de SSH pode falhar em ambientes sem chave SSH e sem `gh` autenticado. | **Causa raiz:** Dependência de `gh auth login` interativo em ambientes não interativos. | **Correção:** Pendente — suporte a token não interativo ou variável de ambiente.
- [2026-12-24] **Arquivo/Contexto:** `src/main.sh`, `devlab_git_manager.sh` | **Erro:** CI falhou com `shellcheck SC2034` — variáveis `LOCAL_PATH`, `DISPLAY_REMOTE` e `PRIVACY_STATUS` declaradas mas não utilizadas na função `get_context()`. | **Causa raiz:** Variáveis atribuídas mas nunca lidas após a atribuição. | **Correção:** Removidas as 3 variáveis não utilizadas de ambos os arquivos; `bash -n` válido em ambos (exit 0); `grep` confirma ausência completa das variáveis.
<!-- Exemplo:
- [AAAA-MM-DD] **Arquivo/Contexto:** ... | **Erro:** ... | **Causa raiz:** ... | **Correção:** ...
-->
