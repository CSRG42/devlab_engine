#!/bin/bash
# ==============================================================================
# Project: devlab_logs
# Stack:   Bash
# Version: 1.0.0
# Author:  César Godinho (CSRG42)
# License: MIT License
# Created: 24/12/2026 10:05
# ==============================================================================

# =========================
# CONFIGURAÇÕES
# =========================
AUTHOR_FILE="César Godinho (CSRG42)"
LICENSE_FILE="MIT License"
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
BLUE='\033[0;34m'
NC='\033[0m'

# =========================
# FUNÇÕES DE SUPORTE
# =========================
clear_screen() {
    if [[ -t 1 ]]; then
        printf "\033[H\033[2J\033[3J"
    fi
}

pause() {
    echo
    read -rp "  Pressione ENTER para continuar..."
}

create_file_if_missing() {
    local target_path="$1"
    local writer_fn="$2"
    local label="$3"

    if [[ -e "$target_path" ]]; then
        echo -e "  ${BLUE}ℹ️  Já existe (mantido): ${label}${NC}"
    else
        "$writer_fn" "$target_path"
        echo -e "  ${GREEN}✅ Criado: ${label}${NC}"
    fi
}

# =========================
# TEMPLATES (PT-BR)
# =========================
write_project_memory_template() {
    local dest_file="$1"

    cat <<'EOF' > "$dest_file"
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
<!-- Exemplo:
- [AAAA-MM-DD] **Regra:** ... | **Motivo:** ...
-->

## 3. Fluxo de Trabalho e Restrições Específicas
<!-- Exemplo:
- [AAAA-MM-DD] **Regra:** ... | **Motivo:** ...
-->
EOF
}

write_project_errors_log_template() {
    local dest_file="$1"

    cat <<'EOF' > "$dest_file"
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
<!-- Exemplo:
- [AAAA-MM-DD] **Arquivo/Contexto:** ... | **Erro:** ... | **Causa raiz:** ... | **Correção:** ...
-->
EOF
}

write_project_wins_log_template() {
    local dest_file="$1"

    cat <<'EOF' > "$dest_file"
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
<!-- Exemplo:
- [AAAA-MM-DD] **Arquivo/Contexto:** ... | **Solução:** ... | **Verificação:** ...
-->
EOF
}

# =========================
# 1. PROJECT MEMORY CLI
# =========================
run_project_memory_cli() {
    local target_dir="${1:-$PWD}"
    local mem_file="$target_dir/docs/memoria-projeto.md"

    while true; do
        clear_screen
        echo -e "  ${GREEN}┌──────────────────────────────────────────────────────────┐${NC}"
        echo -e "  ${GREEN}│             🧠 MEMÓRIA DO PROJETO (CLI)                  │${NC}"
        echo -e "  ${GREEN}└──────────────────────────────────────────────────────────┘${NC}"
        echo -e "  ${BLUE}📂 Projeto:${NC} ${YELLOW}$(basename "$target_dir")${NC}"
        echo -e "  ${BLUE}📄 Arquivo:${NC} docs/memoria-projeto.md"
        echo -e "  ${GREEN}----------------------------------------------------------${NC}"
        echo -e "    1) ➕ Registrar nova regra / decisão"
        echo -e "    2) 📖 Ver últimas entradas"
        echo -e "    3) 🔍 Buscar na memória"
        echo -e "    4) 🛠️  Garantir template / arquivo"
        echo -e "\n    0) ↩️  Voltar"
        echo -e "  ${GREEN}----------------------------------------------------------${NC}"
        read -rp "  👉 Escolha: " MEM_OPT

        case "$MEM_OPT" in
            1)
                mkdir -p "$target_dir/docs"
                create_file_if_missing "$mem_file" write_project_memory_template "docs/memoria-projeto.md"

                echo -e "\n  ${YELLOW}Selecione a seção:${NC}"
                echo "    1) Identidade Visual, UI/UX e Movimento"
                echo "    2) Arquitetura, Stack e Convenções Técnicas"
                echo "    3) Fluxo de Trabalho e Restrições Específicas"
                read -rp "  👉 Seção [2]: " SEC_OPT
                SEC_OPT=${SEC_OPT:-2}

                local sec_heading="## 2. Arquitetura, Stack e Convenções Técnicas"
                case "$SEC_OPT" in
                    1) sec_heading="## 1. Identidade Visual, UI/UX e Movimento" ;;
                    3) sec_heading="## 3. Fluxo de Trabalho e Restrições Específicas" ;;
                esac

                local today
                today=$(date +'%Y-%m-%d')
                read -rp "  📌 Regra / decisão: " rule_txt
                read -rp "  💡 Motivo prático: " reason_txt

                if [[ -z "$rule_txt" || -z "$reason_txt" ]]; then
                    echo -e "  ${RED}❌ Regra e motivo são obrigatórios.${NC}"
                else
                    local entry="- [${today}] **Regra:** ${rule_txt} | **Motivo:** ${reason_txt}"
                    local tmp_file
                    tmp_file=$(mktemp)
                    awk -v heading="$sec_heading" -v entry="$entry" '
                        BEGIN { inserted=0 }
                        {
                            print $0
                            if ($0 == heading && inserted == 0) {
                                print entry
                                inserted=1
                            }
                        }
                        END {
                            if (inserted == 0) {
                                print ""
                                print heading
                                print entry
                            }
                        }
                    ' "$mem_file" > "$tmp_file" && mv "$tmp_file" "$mem_file"
                    echo -e "  ${GREEN}✅ Entrada registrada em docs/memoria-projeto.md.${NC}"
                fi
                pause
                ;;
            2)
                if [[ -f "$mem_file" ]]; then
                    echo ""
                    grep -E '^- \[[0-9]{4}-[0-9]{2}-[0-9]{2}\]' "$mem_file" | tail -n 15 || echo "  (Nenhuma entrada registrada ainda.)"
                else
                    echo -e "\n  ${YELLOW}⚠️  docs/memoria-projeto.md ainda não existe.${NC}"
                fi
                pause
                ;;
            3)
                if [[ -f "$mem_file" ]]; then
                    read -rp "  🔍 Termo de busca: " q_txt
                    if [[ -n "$q_txt" ]]; then
                        echo ""
                        grep -in -- "$q_txt" "$mem_file" || echo "  (Nenhuma correspondência.)"
                    fi
                else
                    echo -e "\n  ${YELLOW}⚠️  docs/memoria-projeto.md ainda não existe.${NC}"
                fi
                pause
                ;;
            4)
                mkdir -p "$target_dir/docs"
                create_file_if_missing "$mem_file" write_project_memory_template "docs/memoria-projeto.md"
                pause
                ;;
            0)
                return 0
                ;;
            *)
                echo -e "\n  ${RED}❌ Opção inválida.${NC}"
                pause
                ;;
        esac
    done
}

# =========================
# 2. PROJECT ERRORS LOG CLI
# =========================
run_project_errors_log_cli() {
    local target_dir="${1:-$PWD}"
    local err_file="$target_dir/docs/erros.md"

    while true; do
        clear_screen
        echo -e "  ${GREEN}┌──────────────────────────────────────────────────────────┐${NC}"
        echo -e "  ${GREEN}│             🐛 REGISTRO DE ERROS (CLI)                   │${NC}"
        echo -e "  ${GREEN}└──────────────────────────────────────────────────────────┘${NC}"
        echo -e "  ${BLUE}📂 Projeto:${NC} ${YELLOW}$(basename "$target_dir")${NC}"
        echo -e "  ${BLUE}📄 Arquivo:${NC} docs/erros.md"
        echo -e "  ${GREEN}----------------------------------------------------------${NC}"
        echo -e "    1) ➕ Registrar erro real resolvido"
        echo -e "    2) 📖 Ver últimos erros"
        echo -e "    3) 🔍 Buscar erro"
        echo -e "    4) 🛠️  Garantir template / arquivo"
        echo -e "\n    0) ↩️  Voltar"
        echo -e "  ${GREEN}----------------------------------------------------------${NC}"
        read -rp "  👉 Escolha: " ERR_OPT

        case "$ERR_OPT" in
            1)
                mkdir -p "$target_dir/docs"
                create_file_if_missing "$err_file" write_project_errors_log_template "docs/erros.md"

                local today
                today=$(date +'%Y-%m-%d')
                read -rp "  📁 Arquivo/Contexto: " ctx_txt
                read -rp "  💥 Sintoma/Erro: " err_txt
                read -rp "  🔎 Causa raiz: " cause_txt
                read -rp "  🔧 Correção aplicada: " fix_txt

                if [[ -z "$ctx_txt" || -z "$err_txt" || -z "$cause_txt" || -z "$fix_txt" ]]; then
                    echo -e "  ${RED}❌ Todos os campos são obrigatórios.${NC}"
                else
                    local entry="- [${today}] **Arquivo/Contexto:** ${ctx_txt} | **Erro:** ${err_txt} | **Causa raiz:** ${cause_txt} | **Correção:** ${fix_txt}"
                    echo "$entry" >> "$err_file"
                    echo -e "  ${GREEN}✅ Erro registrado em docs/erros.md.${NC}"
                fi
                pause
                ;;
            2)
                if [[ -f "$err_file" ]]; then
                    echo ""
                    grep -E '^- \[[0-9]{4}-[0-9]{2}-[0-9]{2}\]' "$err_file" | tail -n 15 || echo "  (Nenhum erro registrado ainda.)"
                else
                    echo -e "\n  ${YELLOW}⚠️  docs/erros.md ainda não existe.${NC}"
                fi
                pause
                ;;
            3)
                if [[ -f "$err_file" ]]; then
                    read -rp "  🔍 Termo de busca: " q_txt
                    if [[ -n "$q_txt" ]]; then
                        echo ""
                        grep -in -- "$q_txt" "$err_file" || echo "  (Nenhuma correspondência.)"
                    fi
                else
                    echo -e "\n  ${YELLOW}⚠️  docs/erros.md ainda não existe.${NC}"
                fi
                pause
                ;;
            4)
                mkdir -p "$target_dir/docs"
                create_file_if_missing "$err_file" write_project_errors_log_template "docs/erros.md"
                pause
                ;;
            0)
                return 0
                ;;
            *)
                echo -e "\n  ${RED}❌ Opção inválida.${NC}"
                pause
                ;;
        esac
    done
}

# =========================
# 3. PROJECT WINS LOG CLI
# =========================
run_project_wins_log_cli() {
    local target_dir="${1:-$PWD}"
    local win_file="$target_dir/docs/acertos.md"

    while true; do
        clear_screen
        echo -e "  ${GREEN}┌──────────────────────────────────────────────────────────┐${NC}"
        echo -e "  ${GREEN}│             ✅ REGISTRO DE ACERTOS (CLI)                  │${NC}"
        echo -e "  ${GREEN}└──────────────────────────────────────────────────────────┘${NC}"
        echo -e "  ${BLUE}📂 Projeto:${NC} ${YELLOW}$(basename "$target_dir")${NC}"
        echo -e "  ${BLUE}📄 Arquivo:${NC} docs/acertos.md"
        echo -e "  ${GREEN}----------------------------------------------------------${NC}"
        echo -e "    1) ➕ Registrar acerto / solução validada"
        echo -e "    2) 📖 Ver últimos acertos"
        echo -e "    3) 🔍 Buscar acerto"
        echo -e "    4) 🛠️  Garantir template / arquivo"
        echo -e "\n    0) ↩️  Voltar"
        echo -e "  ${GREEN}----------------------------------------------------------${NC}"
        read -rp "  👉 Escolha: " WIN_OPT

        case "$WIN_OPT" in
            1)
                mkdir -p "$target_dir/docs"
                create_file_if_missing "$win_file" write_project_wins_log_template "docs/acertos.md"

                local today
                today=$(date +'%Y-%m-%d')
                read -rp "  📁 Arquivo/Contexto: " ctx_txt
                read -rp "  ✨ Solução/Padrão: " win_txt
                read -rp "  🧪 Verificação/Impacto: " verify_txt

                if [[ -z "$ctx_txt" || -z "$win_txt" || -z "$verify_txt" ]]; then
                    echo -e "  ${RED}❌ Todos os campos são obrigatórios.${NC}"
                else
                    local entry="- [${today}] **Arquivo/Contexto:** ${ctx_txt} | **Solução:** ${win_txt} | **Verificação:** ${verify_txt}"
                    echo "$entry" >> "$win_file"
                    echo -e "  ${GREEN}✅ Acerto registrado em docs/acertos.md.${NC}"
                fi
                pause
                ;;
            2)
                if [[ -f "$win_file" ]]; then
                    echo ""
                    grep -E '^- \[[0-9]{4}-[0-9]{2}-[0-9]{2}\]' "$win_file" | tail -n 15 || echo "  (Nenhum acerto registrado ainda.)"
                else
                    echo -e "\n  ${YELLOW}⚠️  docs/acertos.md ainda não existe.${NC}"
                fi
                pause
                ;;
            3)
                if [[ -f "$win_file" ]]; then
                    read -rp "  🔍 Termo de busca: " q_txt
                    if [[ -n "$q_txt" ]]; then
                        echo ""
                        grep -in -- "$q_txt" "$win_file" || echo "  (Nenhuma correspondência.)"
                    fi
                else
                    echo -e "\n  ${YELLOW}⚠️  docs/acertos.md ainda não existe.${NC}"
                fi
                pause
                ;;
            4)
                mkdir -p "$target_dir/docs"
                create_file_if_missing "$win_file" write_project_wins_log_template "docs/acertos.md"
                pause
                ;;
            0)
                return 0
                ;;
            *)
                echo -e "\n  ${RED}❌ Opção inválida.${NC}"
                pause
                ;;
        esac
    done
}

# =========================
# MENU PRINCIPAL (LOGS)
# =========================
run_logs_hub() {
    local target_dir="${1:-$PWD}"

    while true; do
        clear_screen
        echo -e "  ${GREEN}┌──────────────────────────────────────────────────────────┐${NC}"
        echo -e "  ${GREEN}│              📚 DEVLAB • LOGS & MEMÓRIA                  │${NC}"
        echo -e "  ${GREEN}└──────────────────────────────────────────────────────────┘${NC}"
        echo -e "  ${BLUE}📂 Projeto:${NC} ${YELLOW}$(basename "$target_dir")${NC}"
        echo -e "  ${GREEN}----------------------------------------------------------${NC}"
        echo -e "    1) 🧠 Memória do Projeto (docs/memoria-projeto.md)"
        echo -e "    2) ✅ Registro de Acertos (docs/acertos.md)"
        echo -e "    3) 🐛 Registro de Erros (docs/erros.md)"
        echo -e "    4) 🛠️  Inicializar os 3 arquivos em docs/"
        echo -e "\n    0) 👋 Sair"
        echo -e "  ${GREEN}----------------------------------------------------------${NC}"
        read -rp "  👉 Escolha: " LOG_OPT

        case "$LOG_OPT" in
            1) run_project_memory_cli "$target_dir" ;;
            2) run_project_wins_log_cli "$target_dir" ;;
            3) run_project_errors_log_cli "$target_dir" ;;
            4)
                mkdir -p "$target_dir/docs"
                create_file_if_missing "$target_dir/docs/memoria-projeto.md" write_project_memory_template "docs/memoria-projeto.md"
                create_file_if_missing "$target_dir/docs/acertos.md" write_project_wins_log_template "docs/acertos.md"
                create_file_if_missing "$target_dir/docs/erros.md" write_project_errors_log_template "docs/erros.md"
                pause
                ;;
            0)
                clear_screen
                echo -e "  ${YELLOW}┌─────────────────────────────────────────────────────────┐${NC}"
                echo -e "  ${YELLOW}│       👋 Atividades encerradas no DevLab Logs!           │${NC}"
                echo -e "  ${YELLOW}└─────────────────────────────────────────────────────────┘${NC}"
                echo
                read -rp "  Pressione ENTER para fechar o terminal..."
                exit 0
                ;;
            *)
                echo -e "\n  ${RED}❌ Opção inválida.${NC}"
                pause
                ;;
        esac
    done
}

# =========================
# EXECUÇÃO STANDALONE
# =========================
run_logs_hub "${1:-$PWD}"
