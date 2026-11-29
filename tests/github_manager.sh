#!/bin/bash

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
BLUE='\033[0;34m'
NC='\033[0m'

FINE_GRAINED_URL="https://github.com/settings/personal-access-tokens/new"

pause() {
    echo
    read -rp "Pressione ENTER para continuar..."
}

open_url() {
    local URL="$1"
    if command -v xdg-open &>/dev/null; then
        xdg-open "$URL" &>/dev/null 2>&1 &
    elif command -v sensible-browser &>/dev/null; then
        sensible-browser "$URL" &>/dev/null 2>&1 &
    fi
    echo -e "${BLUE}🌐 Link para Fine-grained personal access tokens:${NC}"
    echo -e "   ${YELLOW}${URL}${NC}"
}

option_login_github() {
    printf "\033[H\033[J"
    echo -e "${GREEN}=== 1) LOGIN NO GITHUB (SSH) ===${NC}\n"

    if ! command -v gh &>/dev/null; then
        echo -e "${RED}❌ GitHub CLI ('gh') não está instalado.${NC}"
        pause
        return
    fi

    gh config set git_protocol ssh &>/dev/null || true
    echo -e "${BLUE}🔐 Iniciando autenticação via navegador (protocolo SSH)...${NC}\n"
    gh auth login --git-protocol ssh --web

    if gh auth status &>/dev/null; then
        echo -e "\n${GREEN}✅ Login no GitHub concluído com sucesso!${NC}"
    else
        echo -e "\n${RED}❌ Não foi possível concluir o login no GitHub.${NC}"
    fi
    pause
}

option_logout_wipe() {
    printf "\033[H\033[J"
    echo -e "${RED}=== 5) LOGOFF E APAGAR TODOS OS RASTROS ===${NC}\n"
    echo -e "${YELLOW}Isso vai encerrar a sessão do 'gh' e apagar:${NC}"
    echo -e "  • ~/.config/gh"
    echo -e "  • ~/.gitconfig e ~/.git-credentials"
    echo -e "  • ~/.ssh (chaves e known_hosts/config) e chaves do ssh-agent"
    echo -e "  • Tokens/senhas do GitHub no keyring (se houver)"
    echo -e "  • Repositório Git local (.git) do diretório atual\n"

    read -rp "Tem certeza que deseja apagar tudo? (y/n): " CONFIRM
    if [[ ! "$CONFIRM" =~ ^[Yy]$ ]]; then
        echo -e "\n${BLUE}ℹ️ Operação cancelada.${NC}"
        pause
        return
    fi

    if command -v gh &>/dev/null; then
        gh auth logout -h github.com --yes &>/dev/null 2>&1 || gh auth logout -h github.com &>/dev/null 2>&1 || true
    fi

    ssh-add -D &>/dev/null 2>&1 || true
    unset SSH_AUTH_SOCK

    rm -rf "$HOME/.config/gh" "$HOME/.ssh" "$HOME/.gitconfig" "$HOME/.git-credentials"

    # Remove o repositório git local (.git) do diretório atual, se existir
    if [[ -d ".git" ]]; then
        rm -rf ".git"
        echo -e "${YELLOW}🗑️  Repositório Git local (.git) removido do diretório atual.${NC}"
    fi

    # Limpa entradas do GitHub no libsecret / gnome-keyring se disponível
    if command -v secret-tool &>/dev/null; then
        secret-tool clear service github.com &>/dev/null 2>&1 || true
        secret-tool clear host github.com &>/dev/null 2>&1 || true
    fi

    echo -e "\n${GREEN}✅ Logoff realizado e todos os rastros locais removidos!${NC}"
    pause
}

option_check_ssh() {
    printf "\033[H\033[J"
    echo -e "${BLUE}=== 3) VERIFICAÇÃO DO SSH ===${NC}\n"

    mkdir -p "$HOME/.ssh"
    chmod 700 "$HOME/.ssh"

    KEY_PATH=""
    for candidate in "$HOME/.ssh/id_ed25519" "$HOME/.ssh/id_ecdsa" "$HOME/.ssh/id_rsa"; do
        if [[ -f "$candidate" ]]; then
            KEY_PATH="$candidate"
            break
        fi
    done

    if [[ -z "$KEY_PATH" ]]; then
        echo -e "${YELLOW}⚠️ Nenhuma chave SSH privada encontrada em ~/.ssh/.${NC}"
        read -rp "Deseja criar uma nova chave SSH (ed25519) agora? (y/n): " CREATE_KEY
        if [[ "$CREATE_KEY" =~ ^[Yy]$ ]]; then
            read -rp "📧 Digite o e-mail para a chave SSH: " SSH_EMAIL
            SSH_EMAIL="${SSH_EMAIL:-devlab@localhost}"
            KEY_PATH="$HOME/.ssh/id_ed25519"

            ssh-keygen -t ed25519 -C "$SSH_EMAIL" -f "$KEY_PATH"
            chmod 600 "$KEY_PATH"
            [[ -f "${KEY_PATH}.pub" ]] && chmod 644 "${KEY_PATH}.pub"

            echo -e "\n${GREEN}✅ Chave criada em ${KEY_PATH}${NC}"
            if [[ -f "${KEY_PATH}.pub" ]]; then
                echo -e "${YELLOW}📋 Sua chave pública:${NC}"
                cat "${KEY_PATH}.pub"
            fi

            if command -v gh &>/dev/null && gh auth status &>/dev/null; then
                read -rp $'\nDeseja enviar essa chave pública para o GitHub agora? (y/n): ' SEND_KEY
                if [[ "$SEND_KEY" =~ ^[Yy]$ ]]; then
                    read -rp "🏷️ Título da chave no GitHub (ex.: linux-pc): " KEY_TITLE
                    KEY_TITLE="${KEY_TITLE:-linux-devlab}"
                    gh ssh-key add "${KEY_PATH}.pub" --title "$KEY_TITLE" && \
                        echo -e "${GREEN}✅ Chave enviada ao GitHub!${NC}"
                fi
            else
                echo -e "\n${YELLOW}💡 Adicione o conteúdo de ${KEY_PATH}.pub em: GitHub > Settings > SSH and GPG keys${NC}"
            fi
        else
            echo -e "${BLUE}ℹ️ Nenhuma chave criada.${NC}"
            pause
            return
        fi
    fi

    chmod 600 "$KEY_PATH"
    [[ -f "${KEY_PATH}.pub" ]] && chmod 644 "${KEY_PATH}.pub"

    # Evita falha de assinatura de agente travado configurando IdentityAgent none
    cat <<EOF > "$HOME/.ssh/config"
Host github.com
  HostName github.com
  User git
  IdentityFile $KEY_PATH
  IdentitiesOnly yes
  IdentityAgent none
EOF
    chmod 600 "$HOME/.ssh/config"
    unset SSH_AUTH_SOCK

    echo -e "\n${BLUE}🔌 Testando conexão SSH com github.com usando ${KEY_PATH}...${NC}\n"
    SSH_OUT=$(ssh -T git@github.com 2>&1)
    SSH_CODE=$?

    echo "$SSH_OUT"
    if echo "$SSH_OUT" | grep -qi "successfully authenticated"; then
        echo -e "\n${GREEN}✅ Conexão SSH com o GitHub funcionando!${NC}"
    else
        echo -e "\n${RED}❌ Falha na autenticação SSH (código: $SSH_CODE).${NC}"
        echo -e "${YELLOW}Verifique se a chave pública (${KEY_PATH}.pub) está adicionada à sua conta no GitHub.${NC}"
    fi

    pause
}

option_fine_grained_token() {
    printf "\033[H\033[J"
    echo -e "${GREEN}=== 4) FINE-GRAINED PERSONAL ACCESS TOKEN ===${NC}\n"

    HAS_TOKEN=false
    if command -v gh &>/dev/null && gh auth status &>/dev/null; then
        HAS_TOKEN=true
        echo -e "${GREEN}✅ Já existe uma autenticação/token ativo no GitHub CLI ('gh').${NC}"
        gh auth status 2>&1 | sed 's/^/   /'
        echo
        read -rp "Deseja gerar um NOVO Fine-grained personal access token no GitHub? (y/n): " GEN_NEW
        if [[ ! "$GEN_NEW" =~ ^[Yy]$ ]]; then
            pause
            return
        fi
    else
        echo -e "${YELLOW}ℹ️ Nenhum token ativo encontrado no 'gh'.${NC}"
        echo -e "Vamos abrir a página para criar um Fine-grained personal access token.\n"
    fi

    open_url "$FINE_GRAINED_URL"

    echo -e "\n${YELLOW}Na página do GitHub, configure:${NC}"
    echo -e "  • Repository access: All repositories (ou os repositórios desejados)"
    echo -e "  • Permissions -> Administration e Contents: Read and write"

    read -rp $'\nDeseja colar e salvar o token gerado no GitHub CLI agora? (y/n): ' SAVE_TOK
    if [[ "$SAVE_TOK" =~ ^[Yy]$ ]]; then
        read -rs -p "🔑 Cole o Fine-grained token aqui (não aparece na tela) e pressione ENTER: " NEW_TOKEN
        echo
        if [[ -n "$NEW_TOKEN" ]]; then
            if command -v gh &>/dev/null; then
                printf "%s" "$NEW_TOKEN" | gh auth login --git-protocol ssh --with-token && \
                    echo -e "${GREEN}✅ Token salvo com sucesso no GitHub CLI!${NC}" || \
                    echo -e "${RED}❌ Falha ao salvar o token no GitHub CLI.${NC}"
            else
                echo -e "${RED}❌ 'gh' não está instalado para armazenar o token.${NC}"
            fi
        else
            echo -e "${BLUE}ℹ️ Nenhum token informado.${NC}"
        fi
    fi

    pause
}

option_config_git_identity() {
    printf "\033[H\033[J"
    echo -e "${GREEN}=== 5) CONFIGURAR IDENTIDADE DO GIT ===${NC}\n"

    if ! command -v git &>/dev/null; then
        echo -e "${RED}❌ Git não está instalado.${NC}"
        pause
        return
    fi

    CURRENT_NAME=$(git config --global user.name 2>/dev/null || true)
    CURRENT_EMAIL=$(git config --global user.email 2>/dev/null || true)
    echo -e "${BLUE}Configuração atual:${NC}"
    echo -e "  Nome:  ${YELLOW}${CURRENT_NAME:-não configurado}${NC}"
    echo -e "  Email: ${YELLOW}${CURRENT_EMAIL:-não configurado}${NC}\n"

    read -rp "👤 Nome para os commits [${CURRENT_NAME}]: " GIT_NAME
    GIT_NAME="${GIT_NAME:-$CURRENT_NAME}"
    read -rp "📧 E-mail para os commits [${CURRENT_EMAIL}]: " GIT_EMAIL
    GIT_EMAIL="${GIT_EMAIL:-$CURRENT_EMAIL}"

    if [[ -z "$GIT_NAME" || -z "$GIT_EMAIL" ]]; then
        echo -e "\n${RED}❌ Nome e e-mail não podem ficar vazios.${NC}"
        pause
        return
    fi

    git config --global user.name "$GIT_NAME" && \
        git config --global user.email "$GIT_EMAIL"

    if [[ $? -eq 0 ]]; then
        echo -e "\n${GREEN}✅ Identidade global do Git configurada!${NC}"
        echo -e "  Nome:  $(git config --global user.name)"
        echo -e "  Email: $(git config --global user.email)"
    else
        echo -e "\n${RED}❌ Falha ao configurar a identidade do Git.${NC}"
    fi
    pause
}

while true; do
    printf "\033[H\033[J"
    echo -e "${GREEN}┌──────────────────────────────────────────────────────────┐${NC}"
    echo -e "${GREEN}│             🔐 GITHUB & SSH AUTH MANAGER                 │${NC}"
    echo -e "${GREEN}└──────────────────────────────────────────────────────────┘${NC}"
    echo -e "  1) 🔑 Fazer login no GitHub"
    echo -e "  2) 📧 Configurar identidade do Git (nome / e-mail)"
    echo -e "  3) 🛡️ Verificar SSH (conectar ou criar chave)"
    echo -e "  4) 🔗 Token de acesso pessoal (criar / gerar novo)"
    echo -e "  5) 🚨 Fazer logoff e apagar todos os rastros"
    echo -e "\n  0) 👋 Sair"
    echo -e "${GREEN}----------------------------------------------------------${NC}"
    read -rp "👉 Escolha uma opção: " OPT

    case "$OPT" in
        1) option_login_github ;;
        2) option_config_git_identity ;;
        3) option_check_ssh ;;
        4) option_fine_grained_token ;;
        5) option_logout_wipe ;;
        0)
            echo -e "\n${YELLOW}👋 Saindo...${NC}"
            exit 0
            ;;
        *)
            echo -e "\n${RED}❌ Opção inválida.${NC}"
            pause
            ;;
    esac
done
