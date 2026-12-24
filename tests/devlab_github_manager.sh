#!/bin/bash
# ==============================================================================
# Project: devlab_github_manager
# Stack:   Bash
# Version: 1.0.0
# Author:  César Godinho (CSRG42)
# License: MIT License
# Created: 24/12/2026 10:05
# ==============================================================================

# ==========================
# AUTO-INSTALAÇÃO E CHECKUP
# ==========================
check_and_install() {
    local CMD=$1
    local PACKAGE=$2

    if ! command -v "$CMD" &>/dev/null; then
        echo -e "  ${YELLOW}🛠️  Instalando $PACKAGE para você...${NC}"
        if [[ ! -f /tmp/.apt_update_cache ]] || [[ $(find /tmp/.apt_update_cache -mmin +60 2>/dev/null | wc -l) -gt 0 ]]; then
            sudo apt update && touch /tmp/.apt_update_cache
        fi
        sudo apt install "$PACKAGE" -y
        if command -v "$CMD" &>/dev/null; then
            echo -e "  ${GREEN}✅ $PACKAGE instalado com sucesso!${NC}"
        else
            echo -e "  ${RED}❌ Falha ao instalar $PACKAGE. Verifique sua conexão.${NC}"
            exit 1
        fi
    else
        echo -e "  ${BLUE}🔄 $PACKAGE já está instalado. Seguindo...${NC}"
    fi
}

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

check_and_install "git" "git"
check_and_install "gh" "gh"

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

ensure_gh_auth() {
    local HAS_SSH=false

    if compgen -G "$HOME/.ssh/id_*" > /dev/null 2>&1; then
        HAS_SSH=true
    fi

    if ! gh auth status &>/dev/null; then
        echo -e "  ${YELLOW}🔐 Login no GitHub necessário...${NC}"

        if [ "$HAS_SSH" = true ]; then
            echo -e "  ${GREEN}🔑 Chave SSH detectada em ~/.ssh/${NC}"
            echo -e "  ${BLUE}Iniciando autenticação... (Escolha SSH no menu a seguir)${NC}\n"
        else
            echo -e "  ${YELLOW}⚠️  Nenhuma chave SSH encontrada em ~/.ssh/${NC}"
            echo -e "  ${BLUE}Iniciando autenticação via Web/HTTPS...${NC}\n"
        fi

        gh auth login || {
            echo -e "  ${RED}❌ Falha na autenticação com o GitHub.${NC}"
            return 1
        }
    fi

    return 0
}

# =========================
# GITHUB MANAGER
# =========================
run_github_manager() {
    ensure_gh_auth || { pause; return 1; }

    local GH_USER
    GH_USER=$(gh api user -q .login 2>/dev/null)
    if [[ -z "$GH_USER" ]]; then
        echo -e "  ${RED}❌ Não foi possível identificar seu usuário no GitHub.${NC}"
        pause
        return 1
    fi

    while true; do
        clear_screen
        echo -e "  ${GREEN}┌──────────────────────────────────────────────────────────┐${NC}"
        echo -e "  ${GREEN}│                 🐙 GITHUB MANAGER (GH)                   │${NC}"
        echo -e "  ${GREEN}└──────────────────────────────────────────────────────────┘${NC}"
        echo -e "  ${BLUE}👤 Conta conectada:${NC} ${YELLOW}${GH_USER}${NC}"
        echo -e "  ${GREEN}----------------------------------------------------------${NC}"
        echo -e "\n  ${YELLOW}Selecione uma ação no GitHub:${NC}"
        echo -e "    1) 📋 Listar repositórios do GitHub"
        echo -e "    2) ➕ Criar novo repositório no GitHub"
        echo -e "    3) 🔗 Vincular repositório do GitHub à pasta atual"
        echo -e "    4) 🔐 Alterar privacidade de um repositório"
        echo -e "    5) ✏️  Renomear um repositório no GitHub"
        echo -e "    6) 🗑️  Deletar um repositório no GitHub"
        echo -e "\n    0) 👋 Sair"
        echo -e "  ${GREEN}----------------------------------------------------------${NC}"
        read -rp "  👉 Escolha: " GH_OPT

        case $GH_OPT in
            1)
                clear_screen
                echo -e "  ${GREEN}┌──────────────────────────────────────────────────────────┐${NC}"
                echo -e "  ${GREEN}│              📋 REPOSITÓRIOS EM ${GH_USER}                   │${NC}"
                echo -e "  ${GREEN}└──────────────────────────────────────────────────────────┘${NC}\n"
                gh repo list "$GH_USER" --limit 50 --json name,isPrivate,updatedAt \
                    --template '{{range .}}  • {{.name}} | {{if .isPrivate}}PRIVADO{{else}}PÚBLICO{{end}} | {{.updatedAt}}{{"\n"}}{{end}}' 2>/dev/null || \
                    gh repo list "$GH_USER" --limit 50
                pause
                ;;
            2)
                clear_screen
                echo -e "  ${YELLOW}➕ CRIAR NOVO REPOSITÓRIO NO GITHUB${NC}"
                echo -e "  ${GREEN}----------------------------------------------------------${NC}"
                read -rp "  📦 Nome do repositório: " NEW_REPO_RAW
                NEW_REPO_SAFE=$(echo "$NEW_REPO_RAW" | tr '[:upper:]' '[:lower:]' | tr ' ' '-' | tr -cd '[:alnum:]-')
                if [[ -z "$NEW_REPO_SAFE" ]]; then
                    echo -e "  ${RED}❌ Nome inválido.${NC}"
                else
                    read -rp "  🔒 Privado? (y/n) [y]: " IS_PRIV_OPT
                    IS_PRIV_OPT=${IS_PRIV_OPT:-y}
                    VIS_FLAG="--private"
                    [[ "$IS_PRIV_OPT" =~ ^[Nn]$ ]] && VIS_FLAG="--public"

                    if gh repo create "$GH_USER/$NEW_REPO_SAFE" $VIS_FLAG; then
                        echo -e "\n  ${GREEN}✅ Repositório '$GH_USER/$NEW_REPO_SAFE' criado com sucesso!${NC}"
                    else
                        echo -e "\n  ${RED}❌ Falha ao criar repositório.${NC}"
                    fi
                fi
                pause
                ;;
            3)
                clear_screen
                echo -e "  ${YELLOW}🔗 VINCULAR REPOSITÓRIO À PASTA ATUAL${NC}"
                echo -e "  ${GREEN}----------------------------------------------------------${NC}"
                echo -e "  📂 Pasta atual: ${YELLOW}$(basename "$PWD")${NC}"
                read -rp "  📦 Nome do repo no GitHub [$(basename "$PWD")]: " TARGET_REPO
                TARGET_REPO=${TARGET_REPO:-$(basename "$PWD")}

                if gh repo view "$GH_USER/$TARGET_REPO" &>/dev/null; then
                    if ! git rev-parse --is-inside-work-tree &>/dev/null; then
                        git init -b main &>/dev/null
                    fi
                    local REMOTE_LINK
                    if compgen -G "$HOME/.ssh/id_*" > /dev/null 2>&1; then
                        REMOTE_LINK="git@github.com:$GH_USER/$TARGET_REPO.git"
                    else
                        REMOTE_LINK="https://github.com/$GH_USER/$TARGET_REPO.git"
                    fi
                    git remote remove origin 2>/dev/null || true
                    git remote add origin "$REMOTE_LINK"
                    echo -e "\n  ${GREEN}✅ Remote 'origin' configurado para: $REMOTE_LINK${NC}"
                else
                    echo -e "\n  ${RED}❌ Repositório '$GH_USER/$TARGET_REPO' não encontrado no GitHub.${NC}"
                fi
                pause
                ;;
            4)
                clear_screen
                echo -e "  ${YELLOW}🔐 ALTERAR PRIVACIDADE DE REPOSITÓRIO${NC}"
                echo -e "  ${GREEN}----------------------------------------------------------${NC}"
                read -rp "  📦 Nome do repositório: " TARGET_REPO
                if [[ -z "$TARGET_REPO" ]]; then
                    echo -e "  ${RED}❌ Nome não informado.${NC}"
                else
                    echo -e "    1) Tornar PRIVADO"
                    echo -e "    2) Tornar PÚBLICO"
                    read -rp "  👉 Escolha: " VIS_CHOICE
                    if [[ "$VIS_CHOICE" == "1" ]]; then
                        gh repo edit "$GH_USER/$TARGET_REPO" --visibility private --accept-visibility-change-consequences && \
                            echo -e "\n  ${GREEN}✅ Agora é PRIVADO.${NC}" || echo -e "\n  ${RED}❌ Falha ao alterar.${NC}"
                    elif [[ "$VIS_CHOICE" == "2" ]]; then
                        gh repo edit "$GH_USER/$TARGET_REPO" --visibility public --accept-visibility-change-consequences && \
                            echo -e "\n  ${GREEN}✅ Agora é PÚBLICO.${NC}" || echo -e "\n  ${RED}❌ Falha ao alterar.${NC}"
                    else
                        echo -e "\n  ${BLUE}ℹ️  Opção inválida.${NC}"
                    fi
                fi
                pause
                ;;
            5)
                clear_screen
                echo -e "  ${YELLOW}✏️  RENOMEAR REPOSITÓRIO NO GITHUB${NC}"
                echo -e "  ${GREEN}----------------------------------------------------------${NC}"
                read -rp "  📦 Nome atual no GitHub: " OLD_GH_REPO
                read -rp "  📝 Novo nome: " NEW_GH_REPO_RAW
                NEW_GH_REPO=$(echo "$NEW_GH_REPO_RAW" | tr '[:upper:]' '[:lower:]' | tr ' ' '-' | tr -cd '[:alnum:]-')

                if [[ -z "$OLD_GH_REPO" || -z "$NEW_GH_REPO" ]]; then
                    echo -e "  ${RED}❌ Informe o nome atual e o novo nome.${NC}"
                else
                    if gh repo rename "$NEW_GH_REPO" --repo "$GH_USER/$OLD_GH_REPO" --yes; then
                        echo -e "\n  ${GREEN}✅ Repositório renomeado para '$GH_USER/$NEW_GH_REPO'!${NC}"
                    else
                        echo -e "\n  ${RED}❌ Falha ao renomear repositório.${NC}"
                    fi
                fi
                pause
                ;;
            6)
                clear_screen
                echo -e "  ${RED}┌──────────────────────────────────────────────────────────┐${NC}"
                echo -e "  ${RED}│              🚨 DELETAR REPOSITÓRIO NO GITHUB              │${NC}"
                echo -e "  ${RED}└──────────────────────────────────────────────────────────┘${NC}"
                read -rp "  📦 Nome do repositório a deletar: " DEL_REPO
                if [[ -z "$DEL_REPO" ]]; then
                    echo -e "  ${YELLOW}⚠️  Nenhum nome informado.${NC}"
                else
                    echo -e "  ${RED}Digite novamente '$DEL_REPO' para confirmar:${NC}"
                    read -rp "  👉 " CONF_DEL
                    if [[ "$CONF_DEL" == "$DEL_REPO" ]]; then
                        if gh repo delete "$GH_USER/$DEL_REPO" --yes 2>/dev/null; then
                            echo -e "\n  ${GREEN}✅ Repositório '$GH_USER/$DEL_REPO' deletado!${NC}"
                        else
                            echo -e "\n  ${YELLOW}🔧 Solicitando permissão 'delete_repo'...${NC}"
                            if gh auth refresh -h github.com -s delete_repo && gh repo delete "$GH_USER/$DEL_REPO" --yes; then
                                echo -e "\n  ${GREEN}✅ Repositório '$GH_USER/$DEL_REPO' deletado!${NC}"
                            else
                                echo -e "\n  ${RED}❌ Falha ao deletar '$GH_USER/$DEL_REPO'.${NC}"
                            fi
                        fi
                    else
                        echo -e "\n  ${BLUE}ℹ️  Confirmação não confere. Cancelado.${NC}"
                    fi
                fi
                pause
                ;;
            0)
                clear_screen
                echo -e "  ${YELLOW}┌──────────────────────────────────────────────────────────┐${NC}"
                echo -e "  ${YELLOW}│       👋 Atividades encerradas no GitHub Manager!        │${NC}"
                echo -e "  ${YELLOW}└──────────────────────────────────────────────────────────┘${NC}"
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
run_github_manager
