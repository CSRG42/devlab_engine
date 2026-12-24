# Memória do Projeto

Registro persistente de critérios, padrões, preferências visuais e decisões aprovadas ou ajustadas ao longo do desenvolvimento.
Consulte este arquivo junto com `AGENTS.md`, `docs/erros.md` e `docs/acertos.md` (quando existirem) antes de planejar (`/arquiteto`), propor interface (`/oraculo`) ou implementar (`/escolhido`).

## Regras de registro
- Registre apenas critérios explicitamente aprovados ou ajustados pelo usuário no projeto (consolidação padrão via `/chaveiro`).
- Sempre inclua **data**, **decisão/regra** e o **motivo prático** (*porquê*).
- Nunca apague entradas antigas; se um critério mudar, registre a atualização mantendo o histórico.
- Não registre suposições, testes não executados ou dados sensíveis (segredos, caminhos locais absolutos ou IPs privados).

---

## 1. Identidade Visual, UI/UX e Movimento
<!-- Exemplo:
- [AAAA-MM-DD] **Regra:** ... | **Motivo:** ...
-->

## 2. Arquitetura, Stack e Convenções Técnicas
- [2026-12-24] **Regra:** Utilizar exclusivamente `LICENSE.md` como arquivo de licença do projeto; `LICENSES.md` não será mais referenciado. | **Motivo:** Padronizar a documentação com o único arquivo de licença existente no repositório (`LICENSE.md`), evitando referência a arquivo inexistente (`LICENSES.md`).
- [2026-12-24] **Regra:** `src/main.sh` implementa sistema de versionamento com `compute_next_version()`, `persist_version_strategy()` e `update_file_versions()`, suporte a modo estável (patch automático) e inicial (alpha/beta/estável), via `.devlab_version_mode`. | **Motivo:** Permitir avanço de versão controlado por estratégia definida pelo usuário, evitando sobrescrita indevida de headers.
- [2026-12-24] **Regra:** `ensure_gh_auth()` com detecção de chave SSH em `~/.ssh/id_*` e fallback para autenticação Web/HTTPS. | **Motivo:** Suporte a autenticação GitHub em ambientes com e sem chave SSH.
- [2026-12-24] **Regra:** Geração de `AGENTS.md`, comandos (`/arquiteto`, `/oraculo`, `/escolhido`, `/agente`, `/operador`, `/chaveiro`) e 29 skills via funções `write_*_template()` e `write_command_*()` embutidas em `src/main.sh`. | **Motivo:** Padronizar estrutura da equipe de engenharia DevLab Engine e disponibilizar skills prontas para uso.
- [2026-12-24] **Regra:** `create_file_with_header()` e `create_index_with_backup()` para criação de arquivos com header e backup em `src/`. | **Motivo:** Consistência na criação de arquivos com header padronizado e cópia de segurança automática.
- [2026-12-24] **Regra:** `ensure_agents_gitignore()` atualiza `.gitignore` com `.opencode/` e `AGENTS.md`. | **Motivo:** Evitar versionamento de arquivos de contexto do agente e regras da equipe.
<!-- Exemplo:
- [AAAA-MM-DD] **Regra:** ... | **Motivo:** ...
-->

## 3. Fluxo de Trabalho e Restrições Específicas
<!-- Exemplo:
- [AAAA-MM-DD] **Regra:** ... | **Motivo:** ...
-->
