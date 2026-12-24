#!/bin/bash
# ==============================================================================
# Project: devlab_engine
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
BASE_DIR="Core"
VERSION_FILE=".devlab_version"
STACK_FILE=".devlab_stack"
VERSION_MODE_FILE=".devlab_version_mode"
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
BLUE='\033[0;34m'
NC='\033[0m'

ROOT_DIR="$(pwd)"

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

install_gh() {
    echo -e "  ${YELLOW}📦 GitHub CLI não encontrado. Tentando instalação automática...${NC}"
    if command -v apt &>/dev/null; then
        if [[ ! -f /tmp/.apt_update_cache ]] || [[ $(find /tmp/.apt_update_cache -mmin +60 2>/dev/null | wc -l) -gt 0 ]]; then
            sudo apt update && touch /tmp/.apt_update_cache
        fi
        sudo apt install gh -y
    elif command -v dnf &>/dev/null; then
        sudo dnf install gh -y
    elif command -v pacman &>/dev/null; then
        sudo pacman -S --noconfirm github-cli
    elif command -v brew &>/dev/null; then
        brew install gh
    else
        echo -e "  ${RED}❌ Sistema não suportado para auto-instalação.${NC}"
        exit 1
    fi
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
# GERADOR DE HEADER
# =========================
generate_header() {
    case $STACK_NAME in
    "Python"|"Bash"|"Ruby")
        cat <<EOF

# ==============================================================================
# Project: $PROJECT_SAFE_NAME
# Stack:   $STACK_NAME
# Version: $PROJECT_VERSION
# Author:  $AUTHOR_FILE
# License: $LICENSE_FILE
# Created: $(date +'%d/%m/%Y %H:%M')
# ==============================================================================
EOF
        ;;
    "JavaScript"|"TypeScript"|"Node.js"|"Java"|"CSharp"|"Go"|"Rust"|"Kotlin"|"Swift"|"PHP"|"Flutter"|"Vanilla")
        cat <<EOF
// ==============================================================================
// Project: $PROJECT_SAFE_NAME
// Stack:   $STACK_NAME
// Version: $PROJECT_VERSION
// Author:  $AUTHOR_FILE
// License: $LICENSE_FILE
// Created: $(date +'%d/%m/%Y %H:%M')
// ==============================================================================
EOF
        ;;
    "HTML")
        cat <<EOF
<!-- ==============================================================================
Project: $PROJECT_SAFE_NAME
Stack:   $STACK_NAME
Version: $PROJECT_VERSION
Author:  $AUTHOR_FILE
License: $LICENSE_FILE
Created: $(date +'%d/%m/%Y %H:%M')
============================================================================== -->
EOF
        ;;
    "CSS")
        cat <<EOF
/* ==============================================================================
   Project: $PROJECT_SAFE_NAME
   Stack:   $STACK_NAME
   Version: $PROJECT_VERSION
   Author:  $AUTHOR_FILE
   License: $LICENSE_FILE
   Created: $(date +'%d/%m/%Y %H:%M')
============================================================================== */
EOF
        ;;
    esac
}

create_file_with_header() {
    local file="$1"
    shift
    local content=("$@")

    if [ -f "$file" ]; then
        return
    fi

    if [[ "${content[0]}" =~ ^#! ]]; then
        echo "${content[0]}" > "$file"
        generate_header >> "$file"
        echo "" >> "$file"

        for (( i=1; i<${#content[@]}; i++ )); do
            echo "${content[$i]}" >> "$file"
        done
    else
        generate_header > "$file"
        echo "" >> "$file"

        for line in "${content[@]}"; do
            echo "$line" >> "$file"
        done
    fi
}

create_index_with_backup() {
    local root_file="$1"
    local backup_file="src/$1"
    shift
    create_file_with_header "$root_file" "$@"
    cp -f "$root_file" "$backup_file"
}

# =========================
# VERSION SYSTEM
# =========================
choose_version_strategy() {
    echo -e "\n  ${YELLOW}🏷️  ESTRATÉGIA DE VERSIONAMENTO:${NC}"
    echo -e "    1) Estável (1.0.0)"
    echo -e "    2) Inicial (0.0.1)"
    read -rp "    👉 Escolha: " V_MODE_OPT
    V_MODE_OPT=${V_MODE_OPT:-1}

    if [[ "$V_MODE_OPT" == "2" ]]; then
        SELECTED_VERSION_MODE="Inicial"
        PROJECT_VERSION="0.0.1"
    else
        SELECTED_VERSION_MODE="Estável"
        PROJECT_VERSION="1.0.0"
    fi
}

persist_version_strategy() {
    echo "$SELECTED_VERSION_MODE" > "$VERSION_MODE_FILE"
    echo "$PROJECT_VERSION" > "$VERSION_FILE"
}

# =========================
# TEMPLATES DE MEMÓRIA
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

# =========================
# CRIAÇÃO DE PROJETO
# =========================
run_project_engine() {
    PROJECT_VERSION="1.0.0"
    SELECTED_VERSION_MODE="Estável"

    while true; do
        cd "$ROOT_DIR" || exit 1
        clear_screen

        echo -e "  ${GREEN}┌──────────────────────────────────────────────────────────┐${NC}"
        echo -e "  ${GREEN}│                     🚀 DEVLAB ENGINE                     │${NC}"
        echo -e "  ${GREEN}└──────────────────────────────────────────────────────────┘${NC}"

        echo -e "\n  ${YELLOW}📋 CONFIGURAÇÃO INICIAL${NC}"
        read -rp "      📦 Nome do projeto: " INPUT_NAME
        PROJECT_NAME=${INPUT_NAME:-"DevLab_Project"}

        PROJECT_SAFE_NAME=$(echo "$PROJECT_NAME" | tr '[:upper:]' '[:lower:]' | tr ' ' '_' | tr -cd '[:alnum:]_')

        mkdir -p "$BASE_DIR"
        PROJECT_PATH="$BASE_DIR/$PROJECT_SAFE_NAME"

        if [ -d "$PROJECT_PATH" ]; then
            i=2
            while [ -d "${PROJECT_PATH}_${i}" ]; do ((i++)); done
            PROJECT_SAFE_NAME="${PROJECT_SAFE_NAME}_${i}"
            PROJECT_PATH="${BASE_DIR}/${PROJECT_SAFE_NAME}"
        fi

        clear_screen
        choose_version_strategy

        echo -e "\n  ${GREEN}✅ Identidade definida:${NC}"
        echo -e "      📂 Pasta:      ${NC}$PROJECT_SAFE_NAME"
        echo -e "      🏷️  Estratégia: ${NC}$SELECTED_VERSION_MODE"
        echo -e "      📌 Versão:     ${NC}$PROJECT_VERSION"
        echo -e "  ${GREEN}----------------------------------------------------------${NC}"

        clear_screen
        echo -e "  ${YELLOW}┌──────────────────────────────────────────────────────────┐${NC}"
        echo -e "  ${YELLOW}│                 🧠 SELECIONE A TECNOLOGIA                │${NC}"
        echo -e "  ${YELLOW}└──────────────────────────────────────────────────────────┘${NC}"
        echo -e "    1) HTML      2) CSS       3) JavaScript     4) TypeScript"
        echo -e "    5) Node.js   6) Python    7) PHP            8) Ruby"
        echo -e "    9) Java      10) Go       11) Rust          12) C#"
        echo -e "   13) Flutter   14) Kotlin   15) Swift         16) Bash"
        echo -e "  ${YELLOW}----------------------------------------------------------${NC}"
        read -rp "    👉 Escolha: " STACK_OPT
        STACK_OPT=${STACK_OPT:-16}

        mkdir -p "$PROJECT_PATH"/{src,docs,tests,logs,assets,build,releases}
        cd "$PROJECT_PATH" || exit 1

        for dir in src docs tests logs assets build releases; do
            touch "$dir/.gitkeep"
        done
        create_file_if_missing "docs/memoria-projeto.md" write_project_memory_template "docs/memoria-projeto.md"

        cat <<'EOF' > .gitignore
# Dependencies
node_modules/
vendor/
venv/
.env
.env.local
.env.*.local

# Backups locais
.backups
/.backups/

# Caminhos e referencias de usuario/sistema
home/
users/
Home/
Users/

# Build outputs
build/
dist/
*.o
*.so
*.dylib
*.dll
*.exe
*.class
*.jar
*.war
*.ear

# IDE/Editor
.vscode/
.idea/
*.swp
*.swo
*~
.DS_Store
Thumbs.db

# Logs
logs/
*.log
npm-debug.log*
yarn-debug.log*
yarn-error.log*

# Test coverage
coverage/
.nyc_output/

# OS
.DS_Store
Thumbs.db

# Releases
releases/
*.deb
*.rpm
*.zip
*.tar.gz

# Temp files
tmp/
temp/
*.tmp
*.temp

# Cache
.cache/
*.cache
EOF

        cat <<'EOF' > .env.example
# Exemplo de variáveis de ambiente
# Copie este arquivo para .env e preencha os valores
# NUNCA versionar o arquivo .env real!

# APP_ENV=development
# APP_DEBUG=true
# APP_KEY=

# DATABASE_URL=postgresql://user:pass@localhost:5432/dbname
# REDIS_URL=redis://localhost:6379

# API_KEYS=
# SECRET_KEY=
EOF

        case $STACK_OPT in
            1) STACK_NAME="HTML"; TEST_CMD="echo 'HTML Lint'" ;;
            2) STACK_NAME="CSS"; TEST_CMD="echo 'CSS Lint'" ;;
            3) STACK_NAME="JavaScript"; TEST_CMD="npm test" ;;
            4) STACK_NAME="TypeScript"; TEST_CMD="npm test" ;;
            5) STACK_NAME="Node.js"; TEST_CMD="npm install && npm test" ;;
            6) STACK_NAME="Python"; TEST_CMD="python -m unittest discover" ;;
            7) STACK_NAME="PHP"; TEST_CMD="find . -maxdepth 2 -name '*.php' -exec php -l {} +" ;;
            8) STACK_NAME="Ruby"; TEST_CMD="ruby -c src/*.rb" ;;
            9) STACK_NAME="Java"; TEST_CMD="javac src/*.java" ;;
            10) STACK_NAME="Go"; TEST_CMD="go test ./..." ;;
            11) STACK_NAME="Rust"; TEST_CMD="[ -f Cargo.toml ] && cargo test || echo 'Aviso: Cargo.toml não encontrado.'" ;;
            12) STACK_NAME="CSharp"; TEST_CMD="dotnet test" ;;
            13) STACK_NAME="Flutter"; TEST_CMD="flutter test" ;;
            14) STACK_NAME="Kotlin"; TEST_CMD="kotlinc src/*.kt" ;;
            15) STACK_NAME="Swift"; TEST_CMD="swift test" ;;
            16) STACK_NAME="Bash"; TEST_CMD="shellcheck src/*.sh" ;;
            *) STACK_NAME="Vanilla"; TEST_CMD="echo 'No tests defined'" ;;
        esac

        echo "$STACK_NAME" > "$STACK_FILE"
        persist_version_strategy

        case $STACK_OPT in
            1)
                create_index_with_backup "index.html" "<!DOCTYPE html>" "<html>" "<head>" "    <title>$PROJECT_SAFE_NAME</title>" "</head>" "<body>" "    <h1>🚀 $PROJECT_SAFE_NAME</h1>" "</body>" "</html>"
                ;;
            2)
                create_file_with_header "src/style.css" "body { font-family: Arial; }"
                ;;
            3)
                create_index_with_backup "index.js" "console.log('🚀 $PROJECT_SAFE_NAME');"
                ;;
            4)
                create_index_with_backup "index.ts" "console.log('🚀 $PROJECT_SAFE_NAME');"
                ;;
            5)
                create_index_with_backup "index.js" "#!/usr/bin/env node" "console.log('🚀 $PROJECT_SAFE_NAME');"
                chmod +x index.js src/index.js
                cat <<'EOF' > package.json
{
  "name": "devlab-project",
  "version": "1.0.0",
  "scripts": {
    "test": "node --check index.js && node --check src/index.js"
  }
}
EOF
                ;;
            6)
                create_file_with_header "src/main.py" "#!/usr/bin/env python3" "print('🚀 $PROJECT_SAFE_NAME')"
                chmod +x src/main.py
                ;;
            7)
                create_index_with_backup "index.php" "<?php" "echo '🚀 $PROJECT_SAFE_NAME';" "?>"
                ;;
            8)
                create_file_with_header "src/main.rb" "#!/usr/bin/env ruby" "puts '🚀 $PROJECT_SAFE_NAME'"
                chmod +x src/main.rb
                ;;
            9)
                create_file_with_header "src/Main.java" "public class Main {" "    public static void main(String[] args) {" "        System.out.println(\"🚀 $PROJECT_SAFE_NAME\");" "    }" "}"
                ;;
            10)
                create_file_with_header "src/main.go" "package main" "" "import \"fmt\"" "" "func main() {" "    fmt.Println(\"🚀 $PROJECT_SAFE_NAME\")" "}"
                ;;
            11)
                cat <<EOF > Cargo.toml
[package]
name = "$PROJECT_SAFE_NAME"
version = "$PROJECT_VERSION"
authors = ["$AUTHOR_FILE"]
edition = "2021"

[dependencies]
EOF
                create_file_with_header "src/main.rs" "fn main() {" "    println!(\"🚀 $PROJECT_SAFE_NAME\");" "}"
                ;;
            12)
                create_file_with_header "src/Program.cs" "using System;" "" "class Program {" "    static void Main() {" "        Console.WriteLine(\"🚀 $PROJECT_SAFE_NAME\");" "    }" "}"
                ;;
            13)
                mkdir -p lib
                create_file_with_header "lib/main.dart" "void main() {" "  print('🚀 $PROJECT_SAFE_NAME');" "}"
                ;;
            14)
                create_file_with_header "src/main.kt" "fun main() {" "    println(\"🚀 $PROJECT_SAFE_NAME\")" "}"
                ;;
            15)
                create_file_with_header "src/main.swift" "print(\"🚀 $PROJECT_SAFE_NAME\")"
                ;;
            16)
                create_file_with_header "src/main.sh" "#!/bin/bash" "echo '🚀 $PROJECT_SAFE_NAME'"
                chmod +x src/main.sh
                ;;
        esac

        YEAR="$(date +'%Y')"
        cat <<EOF > LICENSE.md
MIT License (English Version)
(Binding / Reference text)

Copyright (c) ${YEAR} ${AUTHOR_FILE}

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.

------------------------------------------------------------------------------

Licença MIT (Versão em Português)
(Tradução não vinculante para referência)

Copyright (c) ${YEAR} ${AUTHOR_FILE}

A permissão é concedida, gratuitamente, a qualquer pessoa que obtenha uma cópia
deste software e dos arquivos de documentação associados (o "Software"), para
tratar o Software sem restrição, incluindo, sem limitação, os direitos de usar,
copiar, modificar, mesclar, publicar, distribuir, sublicenciar e/ou vender
cópias do Software, e permitir que as pessoas a quem o Software é fornecido o
façam, mediante as seguintes condições:

O aviso de copyright acima e este aviso de permissão devem ser incluídos em
todas as cópias ou partes substanciais do Software.

O SOFTWARE É FORNECIDO "COMO ESTÁ", SEM GARANTIA DE QUALQUER TIPO, EXPRESSA OU
IMPLÍCITA, INCLUINDO, MAS NÃO SE LIMITANDO ÀS GARANTIAS DE COMERCIALIZAÇÃO,
ADEQUAÇÃO A UM DETERMINADO FIM E NÃO INFRAÇÃO. EM NENHUM CASO OS AUTORES OU
TITULARES DE COPYRIGHT SERÃO RESPONSÁVEIS POR QUALQUER RECLAMAÇÃO, DANOS OU
OUTRA RESPONSABILIDADE, SEJA EM AÇÃO DE CONTRATO, DELITO OU DE OUTRA FORMA,
DECORRENTE DE, FORA DE OU EM CONEXÃO COM O SOFTWARE OU COM O USO OU OUTRAS
NEGOCIAÇÕES NO SOFTWARE.
EOF

        cat <<EOF > CONTRIBUTING.md
# 🤝 Contribuindo para $PROJECT_SAFE_NAME

Primeiramente, obrigado por se interessar em contribuir!

## 📋 Regras de Ouro
1. **Branches:** Crie uma branch para sua feature (\`git checkout -b feature/minha-feature\`).
2. **Commits:** Siga o padrão de [Conventional Commits](https://www.conventionalcommits.org/en/v1.0.0/).
3. **Pull Requests:** Abra um PR descrevendo suas mudanças detalhadamente.

## 🚀 Processo
- Faça o Fork do projeto
- Commit suas mudanças
- Push para a Branch
- Abra um Pull Request
EOF

        cat <<EOF > CODE_OF_CONDUCT.md
# Código de Conduta

## Nosso Compromisso
Nós, como membros, contribuintes e líderes, nos comprometemos a tornar a participação em nosso projeto e nossa comunidade uma experiência livre de assédio para todos.

## Nossos Padrões
- Use linguagem acolhedora e inclusiva.
- Respeite pontos de vista diferentes.
- Aceite críticas construtivas com elegância.
- Foque no que é melhor para a comunidade.

*Para mais detalhes, consulte o [Contributor Covenant](https://www.contributor-covenant.org/).*
EOF

        cat <<EOF > CHANGELOG.md
# 📜 Changelog

Todas as mudanças notáveis neste projeto serão documentadas neste arquivo.


## [$PROJECT_VERSION] - $(date +'%Y-%m-%d')
### 🚀 Inicial
- Início de projeto
- Estrutura inicial do projeto $PROJECT_SAFE_NAME com o DevLab Engine.
- Configuração de CI/CD (GitHub Actions).
- Headers de licença MIT e bilingue.

### 🛠️ Alterado
- Stack definida para: $STACK_NAME.
EOF

        cat <<EOF > README.md
# 🚀 $PROJECT_SAFE_NAME

> **Stack:** $STACK_NAME | **Versão:** $PROJECT_VERSION | **Licença:** $LICENSE_FILE

O **$PROJECT_SAFE_NAME** foi estruturado automaticamente pelo **DevLab Engine** para padronizar diretórios, manter organização modular e automatizar o ciclo de vida do Git com mais agilidade.

---
EOF

        cat <<'EOF' >> README.md

## 📁 Estrutura de Pastas Gerada

O **DevLab Engine** organiza seu projeto seguindo padrões de mercado para garantir escalabilidade e organização:

```
meu-projeto/
├── assets/          # Recursos estáticos (imagens, ícones, fontes)
├── build/           # Arquivos temporários de compilação/transpilação
├── docs/            # Documentação técnica e manuais do usuário
├── logs/            # Registros de execução (inclui .gitkeep)
├── releases/        # Binários e pacotes prontos para distribuição (ex: .deb, .zip)
├── src/             # Código-fonte principal do projeto
├── tests/           # Scripts de testes unitários e de integração
├── .devlab_stack    # Identificador da stack tecnológica utilizada
├── .devlab_version  # Controle de versão semântica do projeto
├── .gitignore       # Regras para ignorar arquivos (build, releases, node_modules, .env, etc.)
├── .env.example     # Template de variáveis de ambiente (copie para .env)
├── LICENSE.md          # Licença MIT (bilingue)
├── CONTRIBUTING.md  # Guia de contribuição
├── CODE_OF_CONDUCT.md # Código de conduta
├── CHANGELOG.md     # Histórico de mudanças
├── docs/memoria-projeto.md  # Memória persistente de critérios e decisões
├── docs/erros.md    # Registro de bugs, falhas e correções
├── docs/acertos.md  # Registro de soluções validadas e boas práticas
└── README.md        # Guia rápido e visão geral do projeto
```
---

| Pasta/Arquivo  | Função           | Descrição                                               |
| :------------- | :--------------- | :------------------------------------------------------ |
| `src/`         | **Source**       | Onde fica o código principal e os scripts de execução.  |
| `docs/`        | **Documentação** | Manuais, guias e referências do projeto.                |
| `tests/`       | **Testes**       | Scripts de validação e unit tests.                      |
| `logs/`        | **Registros**    | Logs de execução, erros e depuração (inclui .gitkeep).  |
| `assets/`      | **Recursos**     | Arquivos estáticos (imagens, CSS, ícones).              |
| `build/`       | **Build**        | Código compilado ou minificado para produção.           |
| `releases/`    | **Releases**     | Versões finais empacotadas para distribuição.           |
| `.gitignore`   | **Git Ignore**   | Regras para ignorar arquivos (build, deps, .env, IDE).  |
| `.env.example` | **Env Template** | Template de variáveis de ambiente (copie para .env).    |
| `.gitkeep`     | **Git Keep**     | Mantém pastas vazias versionadas (em logs, build, etc). |

---

## 🧠 Setores da Equipe de Engenharia

| Comando      | Responsabilidade                                                                                                                                                     |
| ------------ | -------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `/arquiteto` | Inspeciona o projeto, define plano técnico, etapas, riscos e arquivos afetados; não implementa sozinho.                                                              |
| `/oraculo`   | Define interface, comportamento e UX quando aplicável; não implementa código de aplicação.                                                                           |
| `/escolhido` | Implementa exclusivamente o escopo aprovado, seguindo as leis invioláveis e a verificação real.                                                                      |
| `/agente`    | Audita mudanças, testa cenários e aponta falhas ou riscos em modo somente leitura; não edita código de produção.                                                     |
| `/operador`  | Cuida de ambiente, build, automação, CI e deploy dentro da autorização explícita.                                                                                    |
| `/chaveiro`  | Consolida o ciclo, verifica documentação pertinente (incluindo `docs/erros.md` e `docs/acertos.md`) e apresenta resumo final sem executar ações Git não autorizadas. |

## 🎨 Padronização de Commits (Conventional Commits)

Este projeto utiliza emojis e prefixos padronizados para manter um histórico de alterações legível e organizado:

| Tipo                | Descrição                         | Tipo                | Descrição                         |
| :------------------ | :-------------------------------- | :------------------ | :-------------------------------- |
| 🚀 **Adicionado**   | Nova funcionalidade/recurso       | 🐛 **Corrigido**    | Correção de bugs ou erros         |
| 🛠️ **Manutenção**  | Manutenção geral e chores         | ♻️ **Refatorado**   | Melhorias no código existente     |
| ⚡ **Performance**   | Otimização de velocidade/recursos | 🎨 **Estilo**       | Formatação e ajustes visuais      |
| 📝 **Documentação** | Atualizações no README ou docs    | 🧪 **Testes**       | Criação ou ajuste de testes       |
| 🔧 **Build**        | Mudanças no sistema de build      | ⚙️ **CI/CD**        | Workflows e integração contínua   |
| 🔙 **Reversão**     | Reverter commits anteriores       | 🔥 **Inicial**      | Início do projeto/First commit    |
| 🔐 **Segurança**    | Patches e chaves de segurança     | 📦 **Dependências** | Atualização de pacotes/libs       |
| 🌐 **Traduções**    | Localização e idiomas             | 📎 **Assets**       | Manipulação de arquivos estáticos |

---
EOF

        cat <<EOF >> README.md

## 🛠️ Tecnologias e Ferramentas

- **Linguagem Base:** $STACK_NAME
- **Gerenciador de Versão:** DevLab Version System
- **CI/CD:** GitHub Actions
- **Git Flow:** Integrado com GitHub CLI

---

## 🚀 Como usar

1. Clone o repositório
2. Instale as dependências se houver
3. Execute o projeto via src/

---

## 👨‍💻 Developed by
**$AUTHOR_FILE**

## 🌐 Links
- [GitHub](https://github.com/#)
- [Instagram](https://instagram.com/#/)
- [YouTube](https://youtube.com/#)

---

*Criado em: $(date +'%d/%m/%Y %H:%M')*
EOF

        mkdir -p .github/workflows
        cat <<EOF > .github/workflows/ci.yml
name: CI - $PROJECT_SAFE_NAME
on:
  push:
    branches: [ "main" ]
jobs:
  build:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - run: $TEST_CMD
EOF

        clear_screen
        echo -e "  ${YELLOW}⚙️  CONFIGURAÇÕES DE DEPLOY:${NC}"
        read -rp "      > Criar no GitHub? (y/n): " CREATE_GH

        if [[ "$CREATE_GH" =~ ^[Yy]$ ]]; then
            GIT_USER=$(git config --global user.name)
            GIT_EMAIL=$(git config --global user.email)

            if [[ -z "$GIT_USER" || -z "$GIT_EMAIL" ]]; then
                echo -e "\n  ${YELLOW}👤 Identidade Git não encontrada! Necessário para o GitHub.${NC}"
                read -rp "      📧 E-mail do GitHub: " NEW_EMAIL
                read -rp "      👤 Nome de Usuário: " NEW_NAME
                git config --global user.email "$NEW_EMAIL"
                git config --global user.name "$NEW_NAME"
            fi

            ensure_gh_auth
        fi

        git init &>/dev/null
        git branch -M main &>/dev/null
        git add .
        git commit -m "🔥 init: ($PROJECT_SAFE_NAME) | $STACK_NAME | v$PROJECT_VERSION | Início de projeto" &>/dev/null

        if [[ "$CREATE_GH" =~ ^[Yy]$ ]]; then
            echo -e "  ${YELLOW}🌐 Verificando repositório remoto...${NC}"

            if gh repo create "$PROJECT_SAFE_NAME" --private --source=. --remote=origin &>/dev/null; then
                git push -u origin main &>/dev/null
                echo -e "  ${GREEN}✅ Repositório criado e sincronizado!${NC}"
            else
                echo -e "  ${YELLOW}⚠️  Repo já existe. Sincronizando com cautela...${NC}"
                GH_USER=$(gh api user -q .login)
                git remote add origin "https://github.com/$GH_USER/$PROJECT_SAFE_NAME.git" 2>/dev/null
                git fetch origin main &>/dev/null
                git merge origin/main --allow-unrelated-histories -X ours -m "📡 integração: Repositório local e remoto sincronizados" &>/dev/null
                git push -u origin main &>/dev/null
                echo -e "  ${GREEN}✅ Vinculado e protegido contra conflitos!${NC}"
            fi
        fi

        clear_screen
        echo -e "    ${GREEN}┌──────────────────────────────────────────────────────────┐${NC}"
        echo -e "    ${GREEN}│             🚀 DEVLAB FINALIZADO COM SUCESSO!            │${NC}"
        echo -e "    ${GREEN}└──────────────────────────────────────────────────────────┘${NC}"
        echo -e "    📍 LOCAL:    ${NC}$PROJECT_PATH"
        echo -e "    📌 VERSÃO:   ${NC}$PROJECT_VERSION"
        echo -e "    🏷️  MODO:     ${NC}$SELECTED_VERSION_MODE"
        echo -e "    🧠 STACK:    ${NC}$STACK_NAME"
        echo -e "  ${GREEN}----------------------------------------------------------${NC}"
        echo -e "\n  ${GREEN}🎉 Projeto '$PROJECT_SAFE_NAME' criado com sucesso em '$PROJECT_PATH'!${NC}"
        echo -e "  ${GREEN}----------------------------------------------------------${NC}"

        echo
        read -rp "  Deseja criar outro projeto? (y/n): " CONTINUE_CHOICE
        if [[ ! "$CONTINUE_CHOICE" =~ ^[Yy]$ ]]; then
            break
        fi
    done
}

# =========================
# EXECUÇÃO STANDALONE
# =========================
run_project_engine
