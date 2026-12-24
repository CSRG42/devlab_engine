#!/bin/bash
# ==============================================================================
# Project: devlab_git_manager
# Stack:   Bash
# Version: 1.0.66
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
VERSION_FILE=".devlab_version"
STACK_FILE=".devlab_stack"
VERSION_MODE_FILE=".devlab_version_mode"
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
# VERSION SYSTEM
# =========================
compute_next_version() {
    local current_ver="$1"
    local mode
    mode=$(tr -d '[:space:]' < "$VERSION_MODE_FILE" 2>/dev/null | tr '[:upper:]' '[:lower:]')
    mode="${mode//á/a}"
    mode="${mode//Á/a}"
    [[ -z "$mode" ]] && mode="estavel"

    local base_ver="${current_ver%%-*}"
    local suffix=""
    [[ "$current_ver" == *-* ]] && suffix="-${current_ver#*-}"

    IFS='.' read -r MAJOR MINOR PATCH <<< "$base_ver"
    MAJOR=${MAJOR:-1}
    MINOR=${MINOR:-0}
    PATCH=${PATCH:-0}

    if [[ "$mode" == "estavel" ]]; then
        PATCH=$((PATCH + 1))
        echo "${MAJOR}.${MINOR}.${PATCH}"
        return
    fi

    echo -e "\n  ${YELLOW}🔖 Tipo de avanço de versão (modo inicial — atual: $current_ver):${NC}" >&2
    echo -e "    1) Próximo patch (${MAJOR}.${MINOR}.$((PATCH + 1)))" >&2
    echo -e "    2) Avançar / iniciar ALPHA" >&2
    echo -e "    3) Avançar / iniciar BETA" >&2
    echo -e "    4) Promover para estável 1.0.0" >&2
    read -rp "    👉 Escolha: " STEP_OPT >&2
    STEP_OPT=${STEP_OPT:-1}

    case "$STEP_OPT" in
        2)
            if [[ "$suffix" =~ ^-alpha\.([0-9]+)$ ]]; then
                local n=$((BASH_REMATCH[1] + 1))
                echo "${base_ver}-alpha.${n}"
            else
                echo "${MAJOR}.${MINOR}.$((PATCH + 1))-alpha.1"
            fi
            ;;
        3)
            if [[ "$suffix" =~ ^-beta\.([0-9]+)$ ]]; then
                local n=$((BASH_REMATCH[1] + 1))
                echo "${base_ver}-beta.${n}"
            else
                echo "${MAJOR}.${MINOR}.$((PATCH + 1))-beta.1"
            fi
            ;;
        4)
            echo "estavel" > "$VERSION_MODE_FILE"
            echo "1.0.0"
            ;;
        *)
            if [[ -n "$suffix" ]]; then
                echo "${base_ver}"
            else
                echo "${MAJOR}.${MINOR}.$((PATCH + 1))"
            fi
            ;;
    esac
}

update_file_versions() {
    local FILE

    for FILE in $(git diff --name-only); do
        [[ ! -f "$FILE" ]] && continue

        if grep -Eq 'Version:[[:space:]]+[0-9]+\.[0-9]+\.[0-9]+(-(alpha|beta)\.[0-9]+)?' "$FILE"; then
            sed -Ei \
            "s/(Version:[[:space:]]+)[0-9]+\.[0-9]+\.[0-9]+(-(alpha|beta)\.[0-9]+)?/\1$PROJECT_VERSION/g" \
            "$FILE"
        fi
    done
}

get_context() {
    REPO_NAME=$(basename "$PWD")
    LOCAL_PATH=$(pwd)

    CURRENT_BRANCH=$(git branch --show-current 2>/dev/null)
    [[ -z "$CURRENT_BRANCH" ]] && CURRENT_BRANCH="main"

    PROJECT_VERSION=$(cat "$VERSION_FILE" 2>/dev/null || echo "1.0.0")
    VERSION="$PROJECT_VERSION"

    STACK_NAME=$(cat "$STACK_FILE" 2>/dev/null || echo "Não Definida")

    REMOTE_URL=$(git remote get-url origin 2>/dev/null)

    if [[ -n "$REMOTE_URL" ]]; then
        DISPLAY_REMOTE="$REMOTE_URL"

        IS_PRIVATE=$(gh repo view --json isPrivate -q .isPrivate 2>/dev/null)
        if [[ "$IS_PRIVATE" == "true" ]]; then
            PRIVACY_STATUS="PRIVADO"
            PRIVACY_LABEL="PRIVADO"
            COLOR="${GREEN}"
        elif [[ "$IS_PRIVATE" == "false" ]]; then
            PRIVACY_STATUS="PÚBLICO"
            PRIVACY_LABEL="PÚBLICO"
            COLOR="${YELLOW}"
        else
            PRIVACY_STATUS="CONECTADO"
            PRIVACY_LABEL="REMOTO"
            COLOR="${GREEN}"
        fi
    else
        DISPLAY_REMOTE="Não Sincronizado"
        REMOTE_URL="Sem Remote"
        PRIVACY_STATUS="Localhost (sem GH)"
        PRIVACY_LABEL="LOCAL"
        COLOR="${YELLOW}"
    fi
}

startup_check() {
    echo -e "  ${BLUE}🔍 Executando verificações iniciais...${NC}"

    if ! git rev-parse --is-inside-work-tree &>/dev/null; then
        echo -e "  ${YELLOW}⚠️  Diretório não é um repositório Git local. Inicializando...${NC}"
        git init -b main &>/dev/null
    fi

    ensure_gh_auth || return 1

    if [ -z "$(git config --global user.email 2>/dev/null)" ]; then
        echo -e "  ${YELLOW}⚙️  Configurando identidade do Git a partir do GitHub...${NC}"
        local GH_NAME GH_EMAIL GH_LOGIN GH_ID

        GH_LOGIN=$(gh api user -q .login 2>/dev/null)
        GH_NAME=$(gh api user -q '.name // .login' 2>/dev/null)
        GH_EMAIL=$(gh api user -q '.email // empty' 2>/dev/null)

        if [ -z "$GH_EMAIL" ]; then
            GH_ID=$(gh api user -q .id 2>/dev/null)
            GH_EMAIL="${GH_ID}+${GH_LOGIN}@users.noreply.github.com"
        fi

        git config --global user.name "$GH_NAME"
        git config --global user.email "$GH_EMAIL"
        echo -e "  ${GREEN}✅ Configurado: $GH_NAME <$GH_EMAIL>${NC}"
    fi

    local REPO_NAME GH_USER CURRENT_BRANCH
    REPO_NAME=$(basename "$PWD")
    GH_USER=$(gh api user -q .login 2>/dev/null)
    CURRENT_BRANCH=$(git branch --show-current 2>/dev/null || echo "main")

    if [[ -z "$GH_USER" ]]; then
        echo -e "  ${RED}❌ Não foi possível identificar seu usuário do GitHub.${NC}"
        return 1
    fi

    if gh repo view "$GH_USER/$REPO_NAME" &>/dev/null; then
        echo -e "  ${GREEN}✅ Repositório encontrado no GitHub!${NC}"

        if ! git remote get-url origin &>/dev/null; then
            echo -e "  ${BLUE}🔗 Vinculando repositório remoto...${NC}"
            if compgen -G "$HOME/.ssh/id_*" > /dev/null 2>&1; then
                git remote add origin "git@github.com:$GH_USER/$REPO_NAME.git"
            else
                git remote add origin "https://github.com/$GH_USER/$REPO_NAME.git"
            fi
        fi
    else
        echo -e "  ${BLUE}ℹ️  Repositório '${REPO_NAME}' não existe no GitHub (apenas local).${NC}"
    fi

    echo -e "  ${GREEN}----------------------------------------------------------${NC}"
    sleep 1
}

try_delete_repo() {
    local repo_full="$1"
    gh repo delete "$repo_full" --yes 2>/dev/null
}

# =========================
# GIT MANAGER
# =========================
run_git_manager() {
    clear_screen
    echo -e "  ${GREEN}┌──────────────────────────────────────────────────────────┐${NC}"
    echo -e "  ${GREEN}│                  🧠 DEVLAB GIT MANAGER                   │${NC}"
    echo -e "  ${GREEN}└──────────────────────────────────────────────────────────┘${NC}"

    startup_check

    while true; do
        clear_screen
        get_context
        COMMIT_HASH=$(git rev-parse --short HEAD 2>/dev/null || echo "N/A")

        echo -e "  ${GREEN}✅ STATUS ATUAL:${NC}"
        echo -e "      📂 Repo:        ${NC}${REPO_NAME}"
        echo -e "      🌿 Branch:      ${NC}${CURRENT_BRANCH}"
        echo -e "      🏷️  Versão:      ${COLOR}${VERSION}${NC} (Commit: ${COMMIT_HASH})"
        echo -e "      🔗 Remote:      ${COLOR}${REMOTE_URL}${NC}"
        echo -e "      🔐 Privacidade: ${COLOR}${PRIVACY_LABEL}${NC}"
        echo -e "  ${GREEN}----------------------------------------------------------${NC}"

        echo -e "\n  ${YELLOW}📦 DEVLAB • GIT MANAGER:${NC}"
        echo -e "    1) 🔄 Sincronizar repositório"
        echo -e "    2) 📝 Commit Salvar alterações"
        echo -e "    3) ⬆️  Push Enviar para repositório"
        echo -e "    4) ⬇️  Pull Atualizar repositório local"
        echo -e "    5) 🧾 Log Histórico de Commits"
        echo -e "    6) 🧹 Limpar Cache/Temp"
        echo -e "    7) ⏪ Reset (Seguro)"
        echo -e "    8) ✏️  Renomear repositório"
        echo -e "    9) 🔐 Privacidade do repositório"
        echo -e "   10) 🗑️  Deletar repositório"
        echo -e "   11) ✏️  Corrigir último commit (texto)"
        echo -e "\n    0) 👋 Sair"
        echo -e "  ${GREEN}----------------------------------------------------------${NC}"

        read -rp "  👉 Escolha: " OPT

        case $OPT in
            1) # SINCRONIZAR REPOSITÓRIO
                clear_screen
                get_context
                ensure_gh_auth

                echo -e "  ${GREEN}┌────────────────────────────────────────────────────────┐${NC}"
                echo -e "  ${GREEN}│              🔄 SINCRONIZAÇÃO INTELIGENTE              │${NC}"
                echo -e "  ${GREEN}└────────────────────────────────────────────────────────┘${NC}"

                GH_USER=$(gh api user -q .login 2>/dev/null)
                CURRENT_BRANCH=$(git branch --show-current 2>/dev/null)
                [[ -z "$CURRENT_BRANCH" ]] && CURRENT_BRANCH="main"

                if git remote | grep -q "origin"; then
                    echo -e "  ${BLUE}📡 Conectando ao GitHub...${NC}"
                    git fetch origin >/dev/null 2>&1

                    if git rev-parse --verify "origin/$CURRENT_BRANCH" &>/dev/null; then
                        if ! git rev-parse --verify HEAD &>/dev/null; then
                            echo -e "  ${BLUE}📥 Pasta local vazia detectada. Baixando arquivos do GitHub...${NC}"
                            git checkout -b "$CURRENT_BRANCH" "origin/$CURRENT_BRANCH" 2>/dev/null || git reset --hard "origin/$CURRENT_BRANCH"
                        else
                            git stash push -u -m "autostash_sync" >/dev/null 2>&1
                            git pull origin "$CURRENT_BRANCH" --rebase
                            git stash pop >/dev/null 2>&1
                        fi
                    fi
                else
                    REPO_EXISTS=$(gh repo view "$GH_USER/$REPO_NAME" --json name -q .name 2>/dev/null)
                    if [[ -n "$REPO_EXISTS" ]]; then
                        echo -e "  ${BLUE}🔗 Vinculando ao repositório existente no GitHub...${NC}"
                        git remote add origin "git@github.com:$GH_USER/$REPO_NAME.git" 2>/dev/null || \
                        git remote add origin "https://github.com/$GH_USER/$REPO_NAME.git"
                        git fetch origin

                        if ! git rev-parse --verify HEAD &>/dev/null; then
                            git checkout -b "$CURRENT_BRANCH" "origin/main" 2>/dev/null || git reset --hard "origin/main"
                        else
                            git reset --mixed "origin/main"
                        fi
                    else
                        echo -e "  ${YELLOW}✨ Criando novo repositório no GitHub...${NC}"
                        gh repo create "$REPO_NAME" --private --source=. --remote=origin
                    fi
                fi

                if [[ -n $(git status --porcelain) ]]; then
                    echo -e "  ${BLUE}📦 Salvando alterações locais...${NC}"
                    git add -A
                    git commit -m "🛠️ chores: sincronização automática de arquivos"
                fi

                git branch -M "$CURRENT_BRANCH"
                if git push -u origin "$CURRENT_BRANCH"; then
                    echo -e "\n  ${GREEN}✅ Repositório local e GitHub sincronizados com sucesso!${NC}"
                else
                    echo -e "\n  ${RED}❌ Falha ao enviar arquivos. Verifique se há conflitos manuais.${NC}"
                fi

                pause
                ;;

            2) # COMMIT PADRONIZADO
                clear_screen
                get_context

                if [[ -z $(git status --porcelain) ]]; then
                    echo -e "  ${GREEN}✨ Tudo atualizado. Nada para commitar.${NC}"
                else
                    ensure_gh_auth

                    MAP_STACKS=""

                    if [[ -d "src" ]]; then
                        FILES=$(find src -type f 2>/dev/null)

                        [[ "$FILES" =~ \.html ]] && MAP_STACKS+="HTML+"
                        [[ "$FILES" =~ \.css ]] && MAP_STACKS+="CSS+"
                        [[ "$FILES" =~ \.js ]] && MAP_STACKS+="JavaScript+"
                        [[ "$FILES" =~ \.ts ]] && MAP_STACKS+="TypeScript+"
                        [[ "$FILES" =~ \.php ]] && MAP_STACKS+="PHP+"
                        [[ "$FILES" =~ \.py ]] && MAP_STACKS+="Python+"
                        [[ "$FILES" =~ \.rb ]] && MAP_STACKS+="Ruby+"
                        [[ "$FILES" =~ \.java ]] && MAP_STACKS+="Java+"
                        [[ "$FILES" =~ \.go ]] && MAP_STACKS+="Go+"
                        [[ "$FILES" =~ \.rs ]] && MAP_STACKS+="Rust+"
                        [[ "$FILES" =~ \.cs ]] && MAP_STACKS+="CSharp+"
                        [[ "$FILES" =~ \.kt ]] && MAP_STACKS+="Kotlin+"
                        [[ "$FILES" =~ \.swift ]] && MAP_STACKS+="Swift+"
                        [[ "$FILES" =~ \.dart ]] && MAP_STACKS+="Flutter+"
                        [[ "$FILES" =~ \.sh ]] && MAP_STACKS+="Bash+"
                        [[ "$FILES" =~ \.sql ]] && MAP_STACKS+="SQL+"
                    fi

                    [[ -f "package.json" ]] && MAP_STACKS+="Node+"
                    [[ -f "composer.json" ]] && MAP_STACKS+="Composer+"
                    [[ -f "requirements.txt" || -f "pyproject.toml" ]] && MAP_STACKS+="PythonEnv+"
                    [[ -f "Dockerfile" || -f "docker-compose.yml" ]] && MAP_STACKS+="Docker+"

                    MAP_STACKS="${MAP_STACKS%+}"

                    STACK_COUNT=$(echo "$MAP_STACKS" | tr -cd '+' | wc -c)
                    [[ -n "$MAP_STACKS" ]] && ((STACK_COUNT++))

                    if [[ $STACK_COUNT -gt 1 ]]; then
                        FINAL_STACK="Multi-Stack"
                    else
                        FINAL_STACK="${MAP_STACKS:-$STACK_NAME}"
                    fi

                    CURRENT_VERSION=$(tail -n 1 "$VERSION_FILE" 2>/dev/null | awk '{print $1}')
                    [[ -z "$CURRENT_VERSION" ]] && CURRENT_VERSION="1.0.0"
                    PROJECT_VERSION=$(compute_next_version "$CURRENT_VERSION")

                    echo -e "  ${GREEN}┌──────────────────────────────────────────────────────────┐${NC}"
                    echo -e "  ${GREEN}│             📝 SELECIONE O TIPO DE COMMIT                │${NC}"
                    echo -e "  ${GREEN}└──────────────────────────────────────────────────────────┘${NC}"
                    echo

                    echo -e "    1) 🚀 Adicionado           2) 🐛 Corrigido"
                    echo -e "    3) 🛠️  Manutenção           4) ♻️  Refatorado"
                    echo -e "    5) ⚡ Performance          6) 🎨 Estilo"
                    echo
                    echo -e "    7) 📝 Documentação         8) 🧪 Testes"
                    echo -e "    9) 🔧 Build                10) ⚙️  CI/CD"
                    echo -e "   11) 🔙 Reversão             12) 🔥 Inicial"
                    echo
                    echo -e "   13) 🔐 Segurança            14) 📦 Dependências"
                    echo -e "   15) 🌐 Traduções            16) 📎 Assets"

                    echo -e "  ${GREEN}----------------------------------------------------------${NC}"

                    read -rp "  👉 Tipo: " T_OPT

                    case $T_OPT in
                        1) TYPE="🚀 feat:"; CAT="### 🚀 Novas Funcionalidades" ;;
                        2) TYPE="🐛 fix:"; CAT="### 🐛 Correções de Bugs" ;;
                        3) TYPE="🛠️ chore:"; CAT="### 🛠️ Manutenção Geral" ;;
                        4) TYPE="♻️ refactor:"; CAT="### ♻️ Refatoração de Código" ;;
                        5) TYPE="⚡ perf:"; CAT="### ⚡ Melhorias de Performance" ;;
                        6) TYPE="🎨 style:"; CAT="### 🎨 Ajustes Visuais" ;;
                        7) TYPE="📝 docs:"; CAT="### 📝 Atualizações de Documentação" ;;
                        8) TYPE="🧪 test:"; CAT="### 🧪 Testes Automatizados" ;;
                        9) TYPE="🔧 build:"; CAT="### 🔧 Sistema de Build" ;;
                        10) TYPE="⚙️ ci:"; CAT="### ⚙️ Integração Contínua" ;;
                        11) TYPE="🔙 revert:"; CAT="### 🔙 Reversão de Alterações" ;;
                        12) TYPE="🔥 init:"; CAT="### 🚀 Inicialização do Projeto" ;;
                        13) TYPE="🔐 security:"; CAT="### 🔐 Atualizações de Segurança" ;;
                        14) TYPE="📦 deps:"; CAT="### 📦 Atualizações de Dependências" ;;
                        15) TYPE="🌐 i18n:"; CAT="### 🌐 Suporte a Idiomas" ;;
                        16) TYPE="📎 assets:"; CAT="### 📎 Atualizações de Recursos" ;;
                        *) TYPE="🛠️ chore:"; CAT="### 🛠️ Manutenção Geral Automática" ;;
                    esac

                    if [[ "$T_OPT" -eq 12 ]]; then
                        DESC="Início de projeto"
                        ITEMS_LIST=("- Início de projeto")
                    else
                        read -rp "  💬 Descrição: " DESC_RAW
                        DESC_CLEAN=$(echo "${DESC_RAW:-Atualização automática}" | xargs)
                        DESC="$(echo "${DESC_CLEAN:0:1}" | tr '[:lower:]' '[:upper:]')${DESC_CLEAN:1}"

                        echo -e "\n  ${YELLOW}✍️  O que foi feito? (Digite um item e pressione ENTER; deixe vazio e pressione ENTER para concluir):${NC}"
                        ITEMS_LIST=()
                        while true; do
                            read -rp "    • Item: " ITEM_RAW
                            ITEM_CLEAN=$(echo "$ITEM_RAW" | xargs)
                            [[ -z "$ITEM_CLEAN" ]] && break
                            ITEM_FMT="$(echo "${ITEM_CLEAN:0:1}" | tr '[:lower:]' '[:upper:]')${ITEM_CLEAN:1}"
                            ITEMS_LIST+=("- $ITEM_FMT")
                        done

                        if [[ ${#ITEMS_LIST[@]} -eq 0 ]]; then
                            ITEMS_LIST+=("- $DESC")
                        fi
                    fi

                    COMMIT_MSG="$TYPE ($REPO_NAME) | $FINAL_STACK | v$PROJECT_VERSION | $DESC"

                    if [[ -f "CHANGELOG.md" ]]; then
                        DATE_NOW=$(date +'%Y-%m-%d')
                        TMP_BLOCK=$(mktemp)
                        {
                            echo "## [$PROJECT_VERSION] - $DATE_NOW"
                            echo "$CAT"
                            for item in "${ITEMS_LIST[@]}"; do
                                echo "$item"
                            done
                            echo ""
                        } > "$TMP_BLOCK"

                        TMP_CL=$(mktemp)
                        awk -v blockfile="$TMP_BLOCK" '
                            NR == 5 {
                                while ((getline line < blockfile) > 0) {
                                    print line
                                }
                                close(blockfile)
                            }
                            { print }
                        ' CHANGELOG.md > "$TMP_CL" && mv "$TMP_CL" CHANGELOG.md
                        rm -f "$TMP_BLOCK"
                    fi

                    echo "$PROJECT_VERSION" > "$VERSION_FILE"
                    update_file_versions
                    git add -A

                    if git commit -m "$COMMIT_MSG"; then
                        COMMIT_DATE=$(date +"%Y-%m-%d %H:%M")
                        RESUMO_ITENS=$(printf "%s; " "${ITEMS_LIST[@]}")
                        RESUMO_ITENS="${RESUMO_ITENS%; }"

                        git add "$VERSION_FILE" CHANGELOG.md 2>/dev/null
                        git commit --amend --no-edit >/dev/null 2>&1
                        COMMIT_HASH=$(git rev-parse --short HEAD)

                        echo "$PROJECT_VERSION - $COMMIT_HASH - $DESC ($RESUMO_ITENS) - $COMMIT_DATE" >> .devlab_history

                        echo -e "\n  ${GREEN}✅ Commit v$PROJECT_VERSION realizado com sucesso!${NC}"

                        if git remote | grep -q "origin"; then
                            echo -e "  ${YELLOW}🚀 Enviando alterações para o GitHub...${NC}"
                            if git push origin "$CURRENT_BRANCH"; then
                                echo -e "  ${GREEN}🚀 Sincronizado com GitHub!${NC}"
                            else
                                echo -e "  ${RED}⚠️  Commit salvo localmente, mas ocorreu um erro no push para o GitHub.${NC}"
                            fi
                        else
                            echo -e "  ${BLUE}ℹ️  Commit salvo apenas localmente. Use a opção 1 para conectar ao GitHub.${NC}"
                        fi
                    fi
                fi

                pause
                ;;

            3) # PUSH
                clear_screen
                get_context

                echo -e "  ${YELLOW}⬆️  PREPARANDO ENVIO PARA GITHUB...${NC}"
                ensure_gh_auth

                if ! git remote | grep -q "origin"; then
                    echo -e "  ${RED}❌ Erro: Nenhum repositório remoto (origin) configurado.${NC}"
                    echo -e "  Use a opção 1 para sincronizar primeiro."
                else
                    CURRENT_BRANCH=$(git branch --show-current 2>/dev/null)
                    [[ -z "$CURRENT_BRANCH" ]] && CURRENT_BRANCH="main"

                    echo -e "  ${BLUE}📦 Verificando alterações locais...${NC}"
                    git add -A

                    if [[ -n $(git status --porcelain) ]]; then
                        echo -e "  ${BLUE}📝 Salvando alterações locais em um commit...${NC}"
                        git commit -m "🛠️ chores: sincronização automática de arquivos"
                    else
                        echo -e "  ${YELLOW}ℹ️  Nenhuma alteração nova detectada na pasta para commitar.${NC}"
                    fi

                    echo -e "  📡 Enviando branch ${GREEN}$CURRENT_BRANCH${NC} para ${GREEN}origin${NC}..."

                    if git push -u origin "$CURRENT_BRANCH"; then
                        echo -e "\n  ${GREEN}┌──────────────────────────────────────────────────────────┐${NC}"
                        echo -e "  ${GREEN}│              🚀 SUCESSO! PROJETO ATUALIZADO              │${NC}"
                        echo -e "  ${GREEN}└──────────────────────────────────────────────────────────┘${NC}"
                        echo -e "  ✨ Seus arquivos já estão seguros no GitHub."
                    else
                        echo -e "\n  ${RED}❌ FALHA NO PUSH!${NC}"
                        echo -e "  Dica: Talvez existam mudanças no GitHub que você não tem localmente."
                        echo -e "  Tente usar a opção ${YELLOW}1) Sincronizar${NC} ou ${YELLOW}4) Pull${NC} antes de tentar o Push novamente."
                    fi
                fi

                pause
                ;;

            4) # PULL
                clear_screen
                get_context

                echo -e "  ${YELLOW}⬇️  BUSCANDO ATUALIZAÇÕES E RECUPERANDO ARQUIVOS DO GITHUB...${NC}"

                if ! git remote | grep -q "origin"; then
                    echo -e "  ${RED}❌ Erro: Remote 'origin' não encontrado.${NC}"
                else
                    CURRENT_BRANCH=$(git branch --show-current 2>/dev/null)
                    [[ -z "$CURRENT_BRANCH" ]] && CURRENT_BRANCH="main"

                    echo -e "  📡 Sincronizando branch ${GREEN}$CURRENT_BRANCH${NC}..."
                    git fetch origin

                    echo -e "  ${YELLOW}Deseja descartar alterações locais e restaurar a pasta exatamente como está no GitHub?${NC}"
                    read -rp "  (Isso recuperará arquivos apagados por engano) [y/n]: " restaurar_tudo

                    if [[ "$restaurar_tudo" =~ ^[Yy]$ ]]; then
                        echo -e "  ${BLUE}🔄 Redefinindo pasta local para o estado exato de origin/$CURRENT_BRANCH...${NC}"
                        git reset --hard "origin/$CURRENT_BRANCH"
                        git clean -fd
                        echo -e "\n  ${GREEN}┌──────────────────────────────────────────────────────────┐${NC}"
                        echo -e "  ${GREEN}│           ✅ PASTA RESTAURADA COM SUCESSO!               │${NC}"
                        echo -e "  ${GREEN}└──────────────────────────────────────────────────────────┘${NC}"
                        echo -e "  ✨ Seus arquivos foram recuperados do GitHub."
                    else
                        if git pull origin "$CURRENT_BRANCH"; then
                            echo -e "\n  ${GREEN}┌──────────────────────────────────────────────────────────┐${NC}"
                            echo -e "  ${GREEN}│                ✅ REPOSITÓRIO ATUALIZADO!                │${NC}"
                            echo -e "  ${GREEN}└──────────────────────────────────────────────────────────┘${NC}"
                            echo -e "  ✨ Seu código local está em sincronia com a nuvem."
                        else
                            echo -e "\n  ${RED}⚠️  ATENÇÃO: CONFLITO DETECTADO!${NC}"
                            echo -e "  Houve divergência entre o seu código e o GitHub."
                            echo -e "  Dica: Se você apagou arquivos por engano, execute a opção 4 novamente e escolha 'y' para restaurar."
                        fi
                    fi
                fi

                pause
                ;;

            5) # LOG
                clear_screen
                get_context

                echo -e "  ${GREEN}┌──────────────────────────────────────────────────────────┐${NC}"
                echo -e "  ${GREEN}│             📜 HISTÓRICO DE COMMITS DEVLAB               │${NC}"
                echo -e "  ${GREEN}└──────────────────────────────────────────────────────────┘${NC}"
                echo -e "  Exibindo os últimos 15 commits do projeto: ${YELLOW}$REPO_NAME${NC}\n"

                git log -n 15 --pretty=format:"  %C(yellow)%h%C(reset) | %s %C(bold green)(%ad)%C(reset) %C(blue)[%an]%C(reset)" --date=format:'%d/%m/%Y %H:%M'

                echo -e "\n\n  ${GREEN}----------------------------------------------------------${NC}"
                echo -e "  ${YELLOW}Dica:${NC} Seus commits seguem o padrão Conventional Commits."

                pause
                ;;

            6) # LIMPAR CACHE / TEMP
                clear_screen
                get_context

                echo -e "  ${YELLOW}🧹 INICIANDO LIMPEZA DO PROJETO: ${NC}$REPO_NAME"
                echo -e "  ${GREEN}----------------------------------------------------------${NC}"

                echo -e "  📦 ${YELLOW}Otimizando banco de dados Git...${NC}"
                git gc --prune=now &>/dev/null

                echo -e "  📁 ${YELLOW}Removendo arquivos temporários e logs...${NC}"
                find . -type f -name "*.log" -delete 2>/dev/null
                find . -type f -name "*~" -delete 2>/dev/null
                find . -type f -name ".DS_Store" -delete 2>/dev/null

                case $STACK_NAME in
                    "Node.js") [ -d "node_modules/.cache" ] && rm -rf node_modules/.cache ;;
                    "Python") find . -type d -name "__pycache__" -exec rm -rf {} + 2>/dev/null ;;
                esac

                echo -e "\n  ${GREEN}┌──────────────────────────────────────────────────────────┐${NC}"
                echo -e "  ${GREEN}│             ✨ LIMPEZA CONCLUÍDA COM SUCESSO!            │${NC}"
                echo -e "  ${GREEN}└──────────────────────────────────────────────────────────┘${NC}"

                pause
                ;;

            7) # RESET
                clear_screen
                get_context

                echo -e "  ${RED}┌──────────────────────────────────────────────────────────┐${NC}"
                echo -e "  ${RED}│                 ⚠️  RESET PARA UM COMMIT                 │${NC}"
                echo -e "  ${RED}└──────────────────────────────────────────────────────────┘${NC}"
                echo -e "  Isso irá reverter a pasta local e os arquivos para um commit específico."
                echo -e "  Qualquer alteração posterior a esse commit será ignorada.\n"

                echo -e "  ${BLUE}📋 Últimos commits do projeto:${NC}"
                git log --oneline -n 10
                echo ""

                read -rp "  👉 Digite o hash (código) do commit para o qual deseja voltar: " COMMIT_HASH

                if [[ -z "$COMMIT_HASH" ]]; then
                    echo -e "\n  ${YELLOW}⚠️  Nenhum commit informado. Operação cancelada.${NC}"
                else
                    echo -e "\n  ${YELLOW}Tem certeza que deseja voltar a pasta para o commit $COMMIT_HASH? (y/n)${NC}"
                    read -rp "  👉 Escolha: " CONFIRM

                    if [[ "$CONFIRM" =~ ^[Yy]$ ]]; then
                        echo -e "\n  ${YELLOW}⏪ Revertendo projeto para o commit $COMMIT_HASH...${NC}"

                        if git reset --hard "$COMMIT_HASH"; then
                            git clean -fd
                            echo -e "\n  ${GREEN}✅ Reset local concluído com sucesso!${NC}"

                            echo -e "\n  ${YELLOW}Deseja tornar essa alteração permanente no GitHub?${NC}"
                            read -rp "  👉 Enviar para o GitHub? (y/n): " PERMANENTE

                            if [[ "$PERMANENTE" =~ ^[Yy]$ ]]; then
                                CURRENT_BRANCH=$(git branch --show-current 2>/dev/null)
                                [[ -z "$CURRENT_BRANCH" ]] && CURRENT_BRANCH="main"

                                echo -e "  ${BLUE}📡 Atualizando o GitHub (push --force)...${NC}"
                                if git push origin "$CURRENT_BRANCH" --force; then
                                    echo -e "\n  ${GREEN}🚀 Sucesso! GitHub atualizado e sincronizado com o commit $COMMIT_HASH.${NC}"
                                else
                                    echo -e "\n  ${RED}❌ Falha ao atualizar o GitHub.${NC}"
                                fi
                            else
                                echo -e "\n  ${BLUE}ℹ️  Operação mantida apenas localmente. O GitHub continua intacto.${NC}"
                                echo -e "  Dica: Se quiser voltar ao normal depois, use a opção 1 ou 4."
                            fi
                        else
                            echo -e "\n  ${RED}❌ Erro: O hash do commit informado parece inválido.${NC}"
                        fi
                    else
                        echo -e "\n  ${BLUE}ℹ️  Operação cancelada pelo usuário.${NC}"
                    fi
                fi

                pause
                ;;

            8) # RENOMEAR REPOSITÓRIO
                clear_screen
                get_context
                ensure_gh_auth

                echo -e "  ${YELLOW}✏️  RENOMEAR PROJETO ATUAL: ${NC}$REPO_NAME"
                echo -e "  ${GREEN}----------------------------------------------------------${NC}"

                read -rp "  👉 Digite o novo nome para o repositório: " NEW_NAME

                if [[ -z "$NEW_NAME" ]]; then
                    echo -e "  ${RED}❌ O nome não pode ser vazio.${NC}"
                else
                    NEW_SAFE_NAME=$(echo "$NEW_NAME" | tr '[:upper:]' '[:lower:]' | tr ' ' '-' | tr -cd '[:alnum:]-')
                    USER_NAME=$(gh api user -q .login)

                    echo -e "\n  ${YELLOW}📡 Enviando solicitação para o GitHub...${NC}"

                    if gh api -X PATCH "repos/$USER_NAME/$REPO_NAME" -f name="$NEW_SAFE_NAME" > /dev/null; then
                        NEW_URL="https://github.com/$USER_NAME/$NEW_SAFE_NAME.git"
                        git remote set-url origin "$NEW_URL" 2>/dev/null

                        echo -e "  ${GREEN}✅ Sucesso no GitHub!${NC}"

                        OLD_NAME="$REPO_NAME"
                        REPO_NAME="$NEW_SAFE_NAME"

                        echo -e "  ${YELLOW}📂 Renomeando pasta local de ${NC}$OLD_NAME ${YELLOW}para ${NC}$NEW_SAFE_NAME..."

                        if cd .. && mv "$OLD_NAME" "$NEW_SAFE_NAME"; then
                            cd "$NEW_SAFE_NAME" || exit 1
                            echo -e "  ${GREEN}✅ Pasta local renomeada e sincronizada!${NC}"
                        else
                            echo -e "  ${RED}⚠️  GitHub alterado, mas não foi possível renomear a pasta local.${NC}"
                            cd "$OLD_NAME" 2>/dev/null || true
                        fi
                    else
                        echo -e "  ${RED}❌ O GitHub recusou a alteração.${NC}"
                    fi
                fi

                pause
                ;;

            9) # PRIVACIDADE DO REPOSITÓRIO
                clear_screen
                get_context
                ensure_gh_auth

                echo -e "  ${GREEN}┌──────────────────────────────────────────────────────────┐${NC}"
                echo -e "  ${GREEN}│                 🔐 GESTÃO DE PRIVACIDADE GH              │${NC}"
                echo -e "  ${GREEN}└──────────────────────────────────────────────────────────┘${NC}"
                echo -e "  Repositório atual: ${YELLOW}$REPO_NAME${NC}"

                USER_NAME=$(gh api user -q .login)
                IS_PRIVATE=$(gh api "repos/$USER_NAME/$REPO_NAME" -q .private 2>/dev/null)

                if [[ "$IS_PRIVATE" == "true" ]]; then
                    echo -e "  Status atual: ${RED}🔒 PRIVADO${NC}"
                else
                    echo -e "  Status atual: ${GREEN}🌐 PÚBLICO${NC}"
                fi

                echo -e "\n  ${YELLOW}ALTERAR PARA:${NC}"
                echo "    1) Tornar PRIVADO"
                echo "    2) Tornar PÚBLICO"
                echo "    0) Cancelar"
                echo -e "  ${GREEN}----------------------------------------------------------${NC}"
                read -rp "  👉 Escolha: " P_OPT

                case $P_OPT in
                    1)
                        echo -e "\n  ${YELLOW}🔒 Alterando para PRIVADO...${NC}"
                        if gh api -X PATCH "repos/$USER_NAME/$REPO_NAME" -f visibility='private' > /dev/null; then
                            echo -e "  ${GREEN}✅ Sucesso! Agora o repositório é PRIVADO.${NC}"
                        else
                            echo -e "  ${RED}❌ Falha ao alterar. Verifique o repositório no GitHub.${NC}"
                        fi
                        ;;
                    2)
                        echo -e "\n  ${YELLOW}🌐 Alterando para PÚBLICO...${NC}"
                        if gh api -X PATCH "repos/$USER_NAME/$REPO_NAME" -f visibility='public' > /dev/null; then
                            echo -e "  ${GREEN}✅ Sucesso! Agora o repositório é PÚBLICO.${NC}"
                        else
                            echo -e "  ${RED}❌ Falha ao alterar. Verifique as permissões.${NC}"
                        fi
                        ;;
                    0) echo -e "\n  ${BLUE}ℹ️  Operação cancelada.${NC}" ;;
                    *) echo -e "\n  ${RED}❌ Opção inválida.${NC}" ;;
                esac

                pause
                ;;

            10) # DELETAR REPOSITÓRIO
                clear_screen
                get_context
                ensure_gh_auth

                echo -e "  ${RED}┌──────────────────────────────────────────────────────────┐${NC}"
                echo -e "  ${RED}│                   🚨 PERIGO: DELETAR REPO                │${NC}"
                echo -e "  ${RED}└──────────────────────────────────────────────────────────┘${NC}"
                echo -e "  Você está prestes a deletar: ${YELLOW}$REPO_NAME${NC}"
                echo -e "  ${RED}Esta ação não pode ser desfeita no GitHub!${NC}"

                echo -e "\n  ${YELLOW}Para confirmar, digite o nome do projeto (${NC}${REPO_NAME}${YELLOW}):${NC}"
                read -rp "  👉 " CONFIRM_NAME

                if [[ "$CONFIRM_NAME" == "$REPO_NAME" ]]; then
                    USER_NAME=$(gh api user -q .login)
                    echo -e "\n  ${RED}💣 Deletando repositório no GitHub...${NC}"


                    if try_delete_repo "$USER_NAME/$REPO_NAME"; then
                        echo -e "  ${GREEN}✅ Repositório deletado do GitHub com sucesso!${NC}"
                        if git remote | grep -q "origin"; then
                            git remote remove origin
                            echo -e "  ${YELLOW}🧹 Vinculação remota (origin) removida do projeto local.${NC}"
                        fi
                    else
                        echo -e "  ${RED}❌ Falha ao deletar repositório.${NC}"
                        echo -e "  ${YELLOW}💡 Causa provável: Token do GH CLI sem permissão 'delete_repo'.${NC}"
                        echo -e "  ${YELLOW}🔧 Tentando corrigir automaticamente...${NC}"
                        echo -e "  ${YELLOW}   Executando: gh auth refresh -h github.com -s delete_repo${NC}"
                        echo -e "  ${BLUE}   (Seu navegador abrirá para autorizar a nova permissão)${NC}"

                        if gh auth refresh -h github.com -s delete_repo; then
                            echo -e "  ${GREEN}✅ Permissão 'delete_repo' concedida! Tentando deletar novamente...${NC}"

                            if try_delete_repo "$USER_NAME/$REPO_NAME"; then
                                echo -e "  ${GREEN}✅ Repositório deletado do GitHub com sucesso!${NC}"
                                if git remote | grep -q "origin"; then
                                    git remote remove origin
                                    echo -e "  ${YELLOW}🧹 Vinculação remota (origin) removida do projeto local.${NC}"
                                fi
                            else
                                echo -e "  ${RED}❌ Falha persistente ao deletar. Verifique manualmente no GitHub.${NC}"
                            fi
                        else
                            echo -e "  ${RED}❌ Falha ao atualizar permissão. Execute manualmente:${NC}"
                            echo -e "  ${YELLOW}   gh auth refresh -h github.com -s delete_repo${NC}"
                        fi
                    fi
                else
                    echo -e "\n  ${BLUE}ℹ️  Confirmação incorreta. Operação cancelada.${NC}"
                fi

                pause
                ;;

            11) # CORRIGIR ÚLTIMO COMMIT
                clear_screen
                get_context

                LAST_MSG=$(git log -1 --pretty=%B 2>/dev/null)

                if [[ -z "$LAST_MSG" ]]; then
                    echo -e "  ${RED}❌ Nenhum commit encontrado neste repositório.${NC}"
                else
                    echo -e "  ${GREEN}┌──────────────────────────────────────────────────────────┐${NC}"
                    echo -e "  ${GREEN}│              ✏️  CORRIGIR MENSAGEM DE COMMIT             │${NC}"
                    echo -e "  ${GREEN}└──────────────────────────────────────────────────────────┘${NC}"
                    echo -e "  Mensagem atual:\n  ${YELLOW}$LAST_MSG${NC}\n"

                    read -rp "  💬 Digite a nova mensagem: " NEW_MSG

                    if [[ -n "$NEW_MSG" ]]; then
                        if git commit --amend -m "$NEW_MSG"; then
                            echo -e "\n  ${GREEN}✅ Mensagem de commit atualizada com sucesso!${NC}"
                            if git remote | grep -q "origin"; then
                                echo -e "  ${YELLOW}⚠️  Caso já tenha feito push anteriormente, será necessário forçar a atualização (push --force-with-lease).${NC}"
                            fi
                        else
                            echo -e "\n  ${RED}❌ Falha ao alterar a mensagem do commit.${NC}"
                        fi
                    else
                        echo -e "\n  ${BLUE}ℹ️  Operação cancelada. Nenhuma mensagem fornecida.${NC}"
                    fi
                fi

                pause
                ;;

            0) # SAIR DO GIT MANAGER
                clear_screen
                echo -e "  ${YELLOW}┌─────────────────────────────────────────────────────────┐${NC}"
                echo -e "  ${YELLOW}│       👋 Atividades encerradas no DevLab Manager!       │${NC}"
                echo -e "  ${YELLOW}└─────────────────────────────────────────────────────────┘${NC}"
                echo
                break
                ;;

            *)
                echo -e "\n  ${RED}❌ Opção inválida. Escolha um número do menu.${NC}"
                pause
                ;;
        esac
    done
}

# =========================
# EXECUÇÃO STANDALONE
# =========================
run_git_manager

