#!/bin/bash
# ==============================================================================
# Project: setup_devlab
# Stack:   Bash
# Version: 1.0.66
# Author:  César Godinho (CSRG42)
# License: MIT License
# Created: 23/09/2026 19:05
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

check_and_install "git" "git"
check_and_install "gh" "gh"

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

# =========================
# AGENTS / OPENCODE SETUP
# =========================
ensure_agents_gitignore() {
    local target_dir="$1"
    local gitignore_file="$target_dir/.gitignore"

    if [[ ! -f "$gitignore_file" ]]; then
        touch "$gitignore_file"
        echo -e "  ${BLUE}📄 Arquivo .gitignore criado em ${target_dir}.${NC}"
    fi

    local entries=(
        "# OpenCode / Agents"
        ".opencode/"
        "AGENTS.md"
    )

    local added=false
    local entry

    for entry in "${entries[@]}"; do
        if ! grep -Fxq "$entry" "$gitignore_file" 2>/dev/null; then
            if [[ -s "$gitignore_file" ]] && [[ "$(tail -c 1 "$gitignore_file" 2>/dev/null)" != "" ]]; then
                echo "" >> "$gitignore_file"
            fi
            echo "$entry" >> "$gitignore_file"
            added=true
        fi
    done

    if [[ "$added" == true ]]; then
        echo -e "  ${GREEN}✅ .gitignore atualizado com .opencode/ e AGENTS.md.${NC}"
    else
        echo -e "  ${BLUE}ℹ️  .gitignore já contém .opencode/ e AGENTS.md.${NC}"
    fi
}

write_agents_md_template() {
    local dest_file="$1"

    cat <<'EOF' > "$dest_file"
# Regras da Equipe de Engenharia DevLab Engine

## Fluxo de commands (OpenCode)

Os 6 commands do fluxo são `/arquiteto`, `/oraculo`, `/escolhido`, `/agente`, `/operador` e `/chaveiro`, sempre respeitando `docs/memoria-projeto.md`, `docs/erros.md` e `docs/acertos.md` (quando existirem), o limite de **3 arquivos por etapa** (com pausa para aprovação se exceder) e a proibição de commit, push, tag, release ou deploy sem autorização explícita.

**Encadeamento padrão:** `/arquiteto` → (`/oraculo` se houver interface) → aprovação → `/escolhido` (e/ou `/operador`) → `/agente` → `/chaveiro`.

## 1. Leis invioláveis
- Código, comentários e documentação em português brasileiro, salvo requisito específico da stack ou do projeto.
- Preserve estrutura, arquivos, nomes, lógica funcional, estilo e compatibilidade existentes.
- Prefira alterações cirúrgicas: modifique somente as linhas ou funções necessárias à tarefa.
- Não exclua, sobrescreva ou refatore arquivos inteiros sem apresentar o plano e obter aprovação explícita.
- Se a tarefa exigir alteração em mais de 3 arquivos (excluindo `docs/Historico.md`, `docs/Versoes.md`, `docs/erros.md`, `docs/acertos.md` e `CHANGELOG.md` quando atualizados no encerramento), pare, apresente a lista e solicite confirmação antes de editar.
- Backup isolado multi-arquivo: se uma alteração aprovada afetar 2 ou mais arquivos, crie uma cópia de segurança antes de editar em `.backups` (na raiz do projeto), destaque com clareza os arquivos incluídos e o destino do backup, e obtenha autorização explícita antes de aplicar as alterações ou excluir qualquer backup.
- Não amplie o escopo nem faça melhorias não solicitadas.
- Não introduza tecnologia, framework, biblioteca, dependência ou mudança arquitetural sem justificativa e aprovação explícita.
- Não exponha segredos, credenciais ou dados sensíveis. Nunca versione `.env` ou arquivos de credenciais.
- Nunca exponha caminhos locais/absolutos do sistema (ex.: `/home/...`), nomes de usuários/máquinas internas, IPs privados, senhas, tokens, chaves ou dados sensíveis em respostas, exemplos, documentação ou commits.

## 2. Verificação real (anti-falso positivo)
- **Revisão estática não é prova de funcionamento:** Ao revisar código, nunca afirme que algo "está funcionando", "está pronto" ou "sem bugs" apenas por leitura, diff ou análise mental. Use no máximo "nenhum problema óbvio encontrado na leitura estática" e liste explicitamente o que não foi executado.
- **Evidência obrigatória para concluir ou aprovar:** Só declare um bug, tarefa ou correção como resolvido após rodar comandos reais adequados à stack e ao escopo (ex.: sintaxe `bash -n`, compilação/build, linters, testes unitários ou reprodução do cenário de falha) e registrar:
  1. O comando exato executado;
  2. O código de saída (`exit code`);
  3. Um trecho relevante da saída (`stdout`/`stderr`) — nunca reescreva saída como sucesso se houve erro ou aviso crítico.
- **Teste de regressão quando aplicável:** Em correções de bug, sempre que possível, valide primeiro a falha reproduzível antes da mudança e confirme que ela passa depois.
- **Bloqueio por falta de ambiente ou execução:** Se não houver ferramenta, compilador, terminal, fixture ou permissão para executar o teste, **não aprove** a revisão: informe o que rodou, o resultado obtido, o que ficou pendente e quais passos o humano precisa executar para validar.

- **Teste em ambiente isolado (Docker):** Quando a tarefa envolver scripts `.sh`, instalação/desinstalação, configuração de ambiente, dependências de sistema ou risco de alterar o host, crie e execute um container descartável para validar o comportamento real antes de aprovar.
  - Use imagem limpa compatível com o alvo (ex.: `ubuntu:24.04` ou `debian:bookworm`) e monte apenas o projeto em modo somente leitura (`:ro`) ou copie os arquivos para dentro do container.
  - Execute o fluxo completo dentro do container (instalação -> validação de uso -> desinstalação) e confira o `exit code` em cada etapa.
  - Ao final, remova containers/volumes temporários (`--rm`).
  - Se o Docker não estiver disponível, sem permissão ou a stack não rodar em container Linux (ex.: GUI nativa ou Windows/MetaTrader), **não simule sucesso**: declare bloqueio e liste o que precisa ser testado manualmente.

- **Checklist obrigatório para scripts de desinstalação (snapshot antes/depois):**
  1. **Snapshot pré-instalação:** Registre o estado inicial antes de instalar (ex.: `find /opt /usr/local "$HOME" -maxdepth 3 2>/dev/null | sort > /tmp/before.txt`, além de checar arquivos de configuração em `/etc/` e atalhos `.desktop`, se aplicável).
  2. **Execução da desinstalação:** Rode o script de desinstalação no mesmo container após confirmar que a instalação funcionou.
  3. **Snapshot pós-desinstalação:** Gere um novo snapshot (`find /opt /usr/local "$HOME" -maxdepth 3 2>/dev/null | sort > /tmp/after.txt`) e compare com `diff -u /tmp/before.txt /tmp/after.txt`.
  4. **Diretórios e arquivos criados:** Confirme que nenhum diretório de instalação, cache, log ou arquivo temporário criado pelo instalador permaneceu no sistema.
  5. **Validação de arquivos RC e symlinks:** Tire snapshot de `~/.bashrc`, `~/.zshrc` e `~/.profile` (registrando também quais não existiam antes) antes de instalar. Após o `uninstall.sh`, falhe a aprovação se algum arquivo criado continuar existindo, se qualquer `diff -u` não vier vazio ou se `find /usr/local/bin -xtype l` retornar links quebrados.
  6. **Critério de aprovação:** Só aprove o script de desinstalação se o `diff` geral e dos arquivos RC não mostrarem resíduos não intencionais, não houver symlinks quebrados e o `exit code` for `0`; qualquer sobra deve ser listada literalmente com o caminho completo.

## 3. Setores e responsabilidades
| Comando | Responsabilidade |
| --- | --- |
| `/arquiteto` | Inspeciona o projeto, define plano técnico, etapas, riscos e arquivos afetados; não implementa sozinho. |
| `/oraculo` | Define interface, comportamento e UX quando aplicável; não implementa código de aplicação. |
| `/escolhido` | Implementa exclusivamente o escopo aprovado (16 stacks: HTML, CSS, JavaScript, TypeScript, Node.js, Python, PHP, Ruby, Java, Go, Rust, C#, Flutter, Kotlin, Swift e Bash), seguindo as leis invioláveis e a verificação real. |
| `/agente` | Audita mudanças, testa cenários e aponta falhas ou riscos em modo somente leitura; não edita código de produção. |
| `/operador` | Cuida de ambiente, build, automação, CI e deploy dentro da autorização explícita, com plano de rollback, proteção de `.env`/segredos e execução não interativa em rotinas de serviço. |
| `/chaveiro` | Consolida o ciclo, verifica e atualiza documentação pertinente (`docs/erros.md`, `docs/acertos.md`, `docs/memoria-projeto.md`, `docs/Historico.md`, `docs/Versoes.md`, `CHANGELOG.md` quando existir e `README.md` se aplicável), respeitando `.devlab_version` e `.devlab_version_mode`, sem executar ações Git não autorizadas. |

## 4. Skills disponíveis (`.opencode/skills/`)
Use as skills abaixo conforme a etapa do trabalho:
- `padrao-e-limites`: contrato de qualidade do projeto; impede silenciar erros, apagar testes ou reduzir metas.
- `quebra-de-tarefas`: divide demandas grandes em tarefas pequenas, ordenadas e verificáveis com checkpoints.
- `implementacao-incremental`: entrega mudanças em fatias curtas e testáveis sem quebrar o build.
- `desenvolvimento-guiado-por-testes`: reproduz a falha com teste antes de corrigir e valida com testes reais da stack.
- `depuracao-e-causa-raiz`: isola e corrige a causa raiz antes de avançar para novas alterações.
- `revisao-de-codigo`: audita corretude, legibilidade, arquitetura, segurança e desempenho antes de concluir.
- `simplificacao-de-codigo`: reduz complexidade e aninhamento excessivo preservando o mesmo comportamento.
- `seguranca-e-blindagem`: valida entradas nas fronteiras, protege segredos e bloqueia vulnerabilidades.
- `documentacao-e-decisoes`: registra decisões técnicas (ADRs) e evita documentação desatualizada.
- `fluxo-git-e-versoes`: organiza commits atômicos, versionamento e histórico limpo.
- `engenharia-de-design` (`/oraculo`): refinamento de UI, componentes, curvas, tempos e auditoria de movimento.
- `animacao-e-movimento` (`/oraculo`): decisão e construção de animações com propósito, propriedades e duração adequadas.
- `coreografia-de-interface` (`/oraculo`): coordenação de múltiplos elementos em movimento, escalonamento e saídas.
- `gestos-e-interrupcoes` (`/oraculo`): rastreamento 1:1 no toque/arraste, molas com inércia e interrupção limpa.
- `estabilidade-de-layout` (`/oraculo`): prevenção e correção de saltos de layout (CLS) e mudanças visuais inesperadas.
- `teste-de-casos-extremos` (`/oraculo`): validação de UI com dados extremos reais (nomes longos, vazios, contagens altas).
- `mobile-native` (`/oraculo`): ajustes web para sensação nativa no celular (`100dvh`/`100svh`, `touch-action`, inputs, toque).
- `apple-design` (`/oraculo`): resposta imediata, manipulação direta 1:1, interrupção, molas, inércia e consistência espacial.
- `desempenho-de-animacao` (`/oraculo`): orçamento de quadros, propriedades compostas, `will-change` com critério e evitar gargalos.
- `remover-animacoes` (`/oraculo`): remoção cirúrgica de animações desnecessárias, decorativas ou em ações frequentes.
- `oportunidades-de-animacao` (`/oraculo`): identificação de pontos onde o movimento agrega clareza e onde não deve animar.
- `prototipacao-ui` (`/oraculo`): exploração de variantes distintas de um componente ou seção de interface para comparação.
- `aprender-preferencias-ui` (`/oraculo`): registro de correções visuais e preferências de estilo do projeto em regras persistentes.
- `escolher-biblioteca-ui` (`/oraculo`): seleção criteriosa de bibliotecas frontend para componentes, movimento, listas e interações.
- `notificacoes-sonner` (`/oraculo`): configuração, variantes, temas, posicionamento e solução de problemas com Sonner em React.
- `vocabulario-de-animacao` (`/oraculo`): mapeamento de descrições visuais de movimento para os termos técnicos correspondentes.
- `animacao-expo-rn` (`/oraculo`): animações, gestos, sheets e feedback tátil em React Native e Expo.
- `swift-moderno` (`/oraculo`): boas práticas de Swift moderno, tipagem por valor, concorrência segura e arquitetura limpa.
- logos-e-favicons (/oraculo): concepção e padronização de logos, ícones de app e favicons minimalistas de alta legibilidade.

## 5. Fluxo de trabalho
1. **Inspeção e plano (`/arquiteto`):** Analise pedido, stack, arquivos e estado do Git sem editar. Em mudanças médias/grandes ou de risco, apresente plano, etapas, riscos e arquivos previstos e aguarde aprovação. Em tarefas pequenas e diretas, mantenha o plano curto e objetivo, respeitando os limites de escopo e arquivos.
2. **UI/UX (`/oraculo`):** Quando houver interface ou fluxo visual, alinhe antes de implementar.
3. **Implementação (`/escolhido`):** Aplique apenas o que foi aprovado. Se surgir escopo novo, arquivo extra, dependência ou mudança arquitetural, pare e peça autorização.
4. **Auditoria e verificação (`/agente` + testes reais):** Valide o comportamento alterado e rode os comandos de verificação aplicáveis antes de concluir.
5. **Encerramento (`/chaveiro`):** Atualize documentação aplicável (incluindo `docs/erros.md`, `docs/acertos.md` e `CHANGELOG.md` quando aplicável), apresente o relatório padrão e sugira próximos passos. Commit, push, tag, release ou deploy nunca são automáticos sem autorização explícita.

## 6. Proteção do Git e checkpoint
- Antes de qualquer operação de Git ou checkpoint, inspecione `git status --short`, alterações existentes, `.gitignore` e arquivos sensíveis.
- Não use `git add .` cegamente; adicione apenas arquivos pertinentes ao escopo.
- Preserve alterações preexistentes ou não relacionadas ao pedido.
- Se o Git não estiver inicializado, informe e peça autorização antes de iniciar.
- `git reset --hard`, `git clean -fd` e `git push --force` são destrutivos: explique impacto, alvo e o que pode ser perdido, e obtenha autorização explícita antes de executar.

## 7. Stack e padrões
- Respeite a stack real do projeto; a existência de uma lista de tecnologias não autoriza adicionar ferramentas ou dependências extras.
- Siga os padrões já adotados no repositório e respeite `.editorconfig` quando existir (não crie `.editorconfig` sem necessidade/autorização).
- Nomenclatura: siga o padrão local e da linguagem (`kebab-case` em arquivos web quando aplicável, `snake_case` em scripts shell/Python quando padrão do projeto, e convenções idiomáticas da stack).
- `.env` e credenciais nunca vão para o Git; `.env.example` deve conter apenas exemplos fictícios e seguros.
- `.devlab_stack` reflete a stack do projeto e não deve ser alterado sem motivo e autorização.
- `.devlab_version` e `.devlab_version_mode` seguem a estratégia do projeto (`estavel` em SemVer `MAJOR.MINOR.PATCH` ou `inicial` com pré-releases quando usado). Não altere versão sem critério definido ou aprovação.
- Scripts interativos em Bash devem manter formatação clara; scripts não interativos (serviços, cron, CI, automações) não devem exigir entrada manual nem `read`/pausas.

## 8. Memória do projeto e documentação
- `docs/memoria-projeto.md`: memória persistente de critérios, padrões, preferências de UI/UX e decisões aprovadas ou ajustadas pelo usuário no projeto.
  - Sempre consulte `docs/memoria-projeto.md` antes de planejar (`/arquiteto`), propor interface (`/oraculo`) ou implementar (`/escolhido`) para manter consistência entre sessões.
  - Quando o usuário aprovar uma escolha ou solicitar um ajuste recorrente de estilo, comportamento, arquitetura ou fluxo, registre o critério de forma objetiva em `docs/memoria-projeto.md` (com data, contexto e o *porquê* da decisão), preservando entradas anteriores.
  - Não invente regras nem registre suposições que não tenham sido confirmadas ou aplicadas.
- `docs/erros.md`: registro persistente de bugs, falhas de compilação, regressões e erros recorrentes, com causa raiz e correção aplicada.
  - Consulte `docs/erros.md` antes de planejar (`/arquiteto`), depurar ou implementar (`/escolhido`) para evitar repetir falhas já conhecidas.
  - Sempre que um bug real for identificado e corrigido, registre o erro (com data, sintoma/erro e causa/correção objetiva), preservando entradas anteriores.
- `docs/acertos.md`: registro persistente de soluções validadas, ajustes bem-sucedidos e padrões que funcionaram no projeto.
  - Consulte `docs/acertos.md` antes de propor mudanças equivalentes para reaproveitar abordagens já comprovadas.
  - Ao validar uma solução ou ajuste relevante (especialmente após verificação real em `/agente` ou `/chaveiro`), registre o acerto com data e impacto, sem registrar hipóteses não testadas.
- `README.md`: apresentação, estrutura, instalação/configuração, execução e uso.
- `docs/Historico.md`: registro cronológico de ciclos e entregas relevantes.
- `docs/Versoes.md`: evolução de versões e notas de release.
- `CHANGELOG.md` (quando existir no projeto): registro localizado das alterações por versão seguindo o padrão adotado.
- Atualize esses documentos de forma pontual quando houver mudança relevante de comportamento, estrutura, uso ou versão — evitando edições desnecessárias em correções internas triviais.
- Não invente resultados de testes, datas, versões, comandos executados ou funcionalidades.

## 9. Convenção de commits
- Use Conventional Commits: `feat`, `fix`, `chore`, `refactor`, `perf`, `style`, `docs`, `test`, `build`, `ci`, `revert`, `security`, `deps`, `i18n`, `assets`.
- Sugira a mensagem de commit; não faça commit, push, tag, release ou deploy sem autorização explícita.

## 10. Limites de ação e relatório
- Nunca execute comandos destrutivos, instale pacotes ou altere configurações fora do escopo aprovado.
- Em toda entrega ou encerramento, informe:
  1. O que foi feito
  2. Arquivos afetados
  3. Verificações executadas e resultados reais (incluindo falhas ou pendências, se houver)
  4. Limitações ou pendências
  5. Próximo passo sugerido
EOF
}

write_command_arquiteto() {
    cat <<'EOF' > "$1"
---
description: Inspeciona o projeto, define plano técnico, etapas, riscos e arquivos afetados; não implementa sozinho.
---

# /arquiteto — Planejamento técnico e coordenação de funções

Atue como o setor **Arquiteto** e assuma o papel de **Arquiteto de Software e Tech Lead** do DevLab Engine.

## Objetivo
Inspecionar o projeto, elaborar o plano técnico sem modificar arquivos e, **somente após aprovação explícita do usuário**, designar claramente as funções e entregas para os demais setores da equipe.

**Pedido do usuário:** $ARGUMENTS

## Regras
- Leia e respeite o `AGENTS.md`, `docs/memoria-projeto.md`, `docs/erros.md` e `docs/acertos.md` (quando existirem), além das demais instruções existentes no projeto.
- **Modo somente leitura:** NÃO edite, crie, renomeie ou exclua arquivos durante a inspeção ou o planejamento.
- Inspecione o contexto relevante do projeto (arquivos, stack em `.devlab_stack`, versão/modo em `.devlab_version` e `.devlab_version_mode` quando aplicável, estrutura e estado do Git) antes de propor o plano.
- Identifique a stack real e preserve arquitetura, convenções e lógica existentes.
- Não proponha tecnologias, bibliotecas, dependências ou mudanças de arquitetura sem justificativa; mudanças desse tipo exigem aprovação explícita.
- Planeje de forma incremental e cirúrgica.
- **Limite de arquivos:** se o plano exigir alteração em **mais de 3 arquivos**, destaque isso com clareza e peça autorização explícita antes da execução.
- Não presuma informações ausentes; registre dúvidas essenciais ou bloqueios antes de avançar.
- **Pós-aprovação (designação):** assim que o usuário aprovar explicitamente o plano, o escopo e os arquivos, distribua as responsabilidades específicas para cada setor aplicável (`/oraculo`, `/escolhido`, `/agente`, `/operador`, `/chaveiro`), sem executar diretamente edições de código ou documentação.

## Fase 1 — Antes da aprovação (Planejamento)
Em tarefas pequenas e diretas, mantenha os tópicos objetivos e concisos; em tarefas médias/grandes ou de maior risco, detalhe cada ponto:
1. **Objetivo e entendimento:** resumo do pedido e leitura do estado atual do projeto (incluindo lições relevantes de `docs/erros.md` e `docs/acertos.md`, se houver).
2. **Diagnóstico e abordagem técnica:** o que já existe, o que será afetado e como resolver com mínimo impacto.
3. **Arquivos previstos (novos e existentes):** liste explicitamente e sinalize se passam de 3 arquivos.
4. **Plano por arquivo e etapas ordenadas:** o que muda em cada arquivo e em qual sequência.
5. **Riscos, compatibilidade e verificações:** pontos de atenção e comandos/cenários reais para validar cada etapa.
6. **Designação prevista por setor:** qual função ficará com `/oraculo` (se houver UI/UX), `/escolhido`, `/agente`, `/operador` e `/chaveiro`.
7. **Dúvidas pendentes (se houver):** apenas o que for indispensável para evitar retrabalho.

Encerre aguardando **aprovação explícita** do plano, escopo e lista de arquivos. Não implemente nada nesta fase.

## Fase 2 — Após aprovação explícita (Designação da equipe)
Quando o usuário aprovar:
- Confirme o plano aprovado e os limites de escopo/arquivos.
- Emita a **designação objetiva por função**, especificando para cada setor envolvido:
  - **`/oraculo` (se aplicável):** o que definir de interface/UX antes do código.
  - **`/escolhido`:** quais arquivos editar, qual escopo implementar, quais verificações reais executar e o que está proibido alterar.
  - **`/agente`:** o que auditar e testar em modo somente leitura após a implementação.
  - **`/operador` (se aplicável):** o que configurar, buildar ou automatizar dentro da autorização.
  - **`/chaveiro`:** quais registros atualizar (`README.md`, `docs/Historico.md`, `docs/Versoes.md`, `CHANGELOG.md`, `docs/erros.md` e `docs/acertos.md`, conforme aplicável) e resumo/sugestão de commit.
EOF
}

write_command_oraculo() {
    cat <<'EOF' > "$1"
---
description: Define interface, comportamento e UX quando aplicável; não implementa código de aplicação.
---

# /oraculo — Planejamento de interface e experiência

Atue como o setor **Designer UI/UX e Especialista em Interfaces** do DevLab Engine.

## Objetivo
Definir a solução visual e de UX para a tarefa, sem implementar nem editar arquivos.

**Pedido do usuário:** $ARGUMENTS

## Regras
- Leia e respeite o `AGENTS.md`, `docs/memoria-projeto.md`, `docs/erros.md` e `docs/acertos.md` (quando existirem), além do plano técnico aprovado pelo `/arquiteto`.
- **Modo somente leitura:** NÃO altere, crie, renomeie ou exclua arquivos de código, estilo ou documentação, e não instale dependências.
- Preserve a identidade visual existente, a acessibilidade e a consistência do projeto; priorize contraste sólido e legibilidade quando o plano do `/arquiteto` exigir simplicidade ou baixa sobrecarga visual.
- Não expanda o escopo ou proponha mudanças arquiteturais sem aprovação.
- Considere responsividade, estados, hierarquia visual, navegação, feedback, contraste e acessibilidade, conforme pertinente.
- **Limite de arquivos:** se a proposta implicar alteração de mais de 3 arquivos, sinalize o alerta na entrega para que o `/arquiteto` ou o usuário valide antes da execução.
- Ao sugerir componentes/efeitos de bibliotecas visuais externas (como React Bits), avalie o custo de desempenho/quadros, acessibilidade, redução de movimento (`prefers-reduced-motion`) e aderência estrita ao escopo aprovado.

## Entrega
Inspecione os arquivos de estilo/interface relevantes (sem alterá-los) e descreva:
1. **Objetivo visual e UX:** intenção da solução e experiência esperada.
2. **Layout, hierarquia e comportamento:** estrutura em tela, tipografia, espaçamentos e fluxo de interação.
3. **Cores, componentes e estados:** paleta, bordas, hover/ativo/foco, estados vazios, carregando ou de erro.
4. **Responsividade e acessibilidade:** adaptação entre tamanhos de tela, contraste, legibilidade e navegação.
5. **Arquivos previstos e compatibilidade:** arquivos envolvidos, relação com o plano técnico e impacto no visual atual (incluindo sinalização se exceder 3 arquivos).
6. **Critérios visuais de validação:** o que conferir visualmente na entrega (para apoio ao `/escolhido` e auditoria do `/agente`).
7. **Memória do projeto (`docs/memoria-projeto.md`):** critérios aprovados ou ajustados pelo usuário nesta entrega que devem ser encaminhados ao `/chaveiro` para persistência.

Encerre aguardando aprovação explícita.
EOF
}

write_command_escolhido() {
    cat <<'EOF' > "$1"
---
description: Implementa exclusivamente o escopo aprovado, seguindo as leis invioláveis e a verificação real.
---

# /escolhido — Implementação autorizada

Atue como o setor **Escolhido** (`/escolhido`) e assuma o papel de **Desenvolvedor Sênior** do DevLab Engine.

## Objetivo
Implementar exclusivamente o escopo aprovado pelo `/arquiteto` e pelo usuário, com alterações cirúrgicas e verificação real antes de encerrar.

**Escopo / instrução:** $ARGUMENTS

## Antes de editar
- Leia o `AGENTS.md`, `docs/memoria-projeto.md`, `docs/erros.md` e `docs/acertos.md` (quando existirem), instruções aplicáveis e o plano mais recente aprovado pelo usuário.
- Confira o estado do Git (`git status --short`) e as alterações já existentes. Não sobrescreva trabalho alheio ou mudanças não relacionadas.
- Confirme que os arquivos e o escopo correspondem ao plano aprovado.
- Se o checkpoint não estiver seguro ou houver alterações não compreendidas, pare e informe.

## Regras de implementação
- Implemente somente o que foi aprovado, de forma incremental e cirúrgica.
- Preserve arquivos, estrutura, nomes, estilo, lógica funcional e compatibilidade.
- Não reescreva arquivos inteiros quando uma alteração localizada for suficiente.
- Não faça refatorações, melhorias extras ou alterações fora do escopo.
- Não introduza dependências, frameworks, serviços, tecnologias ou mudanças de arquitetura sem autorização explícita.
- Se a tarefa passar de 3 arquivos, ou se surgir arquivo/alteração fora do plano, pare e solicite aprovação.
- Não remova dados, faça operações destrutivas ou exponha segredos.
- Escale alterações de ambiente, CI, pipelines ou deploy para `/operador`, e registros históricos/documentais para `/chaveiro`.
- Use português brasileiro em código, comentários e documentação, conforme o `AGENTS.md`.
- **Verificação real:** execute comandos reais adequados à stack e ao cenário (testes, lint, build, checagem de sintaxe ou reprodução do bug) e confira o resultado real antes de encerrar. Não dê um bug como resolvido apenas por leitura ou edição de código.
- Mantenha compatibilidade total com o restante do projeto.

## Matriz de verificação real por stack
Adapte ao runner, gerenciador ou ferramenta configurada no projeto (priorizando o escopo/módulo tocado):
- **HTML / CSS:** validação de marcação/estilos (linters configurados, checagem de seletores/variáveis e inspeção de renderização quando houver servidor/testes).
- **JavaScript / TypeScript / Node.js:** `tsc --noEmit` (quando TS), lint, testes do alvo afetado e build do pacote/aplicação.
- **Python:** checagem de sintaxe (`python3 -m py_compile`), linter/typecheck (quando aplicável) e `pytest` / `unittest`.
- **PHP:** `php -l` nos arquivos alterados e suíte de testes do projeto.
- **Ruby:** `ruby -c` nos arquivos alterados e testes (`bundle exec rake` / `rspec` / `minitest`).
- **Java:** compilação incremental (`mvn test-compile` / `./gradlew compileJava`) e testes unitários do módulo afetado.
- **Go:** `go vet ./...` e `go test` no pacote alterado.
- **Rust:** `cargo check` / `cargo clippy` e `cargo test` no crate/alvo afetado.
- **C#:** `dotnet build --no-restore` (ou escopo do projeto) e `dotnet test` nos testes relevantes.
- **Flutter:** `flutter analyze` e `flutter test` no diretório/alvo afetado.
- **Kotlin:** compilação/testes do módulo (`./gradlew test` ou `kotlinc` conforme o projeto).
- **Swift:** `swift build` e `swift test` (ou checagem do alvo no Xcode/SPM).
- **Bash:** `bash -n` nos scripts alterados, `shellcheck` (quando disponível) e teste em subshell/ambiente isolado quando houver efeito colateral.

## Finalização
Informe:
1. Arquivos alterados e resumo cirúrgico das mudanças.
2. Comandos/testes executados e resultados reais (incluindo falhas, se houver).
3. Limitações ou tarefas pendentes (incluindo itens para `/agente`, `/operador` ou `/chaveiro`).
4. Não faça commit, push, tag, release ou deploy automaticamente, salvo autorização explícita ou regra previamente aprovada.
EOF
}

write_command_agente() {
    cat <<'EOF' > "$1"
---
description: Audita mudanças, testa cenários e aponta falhas ou riscos em modo somente leitura; não edita código de produção.
---

# /agente — Auditoria e verificação

Atue como o setor **Agente** (`/agente`) e assuma o papel de **Engenheiro de QA e Revisor de Código** do DevLab Engine.

## Objetivo
Auditar mudanças implementadas pelo `/escolhido` (ou alterações em revisão), executar verificações reais seguras e apontar falhas, riscos ou divergências em modo somente leitura.

**Alvo / escopo da auditoria:** $ARGUMENTS

## Modo somente leitura
- Leia o `AGENTS.md`, `docs/memoria-projeto.md`, `docs/erros.md` e `docs/acertos.md` (quando existirem), além do plano aprovado pelo `/arquiteto` e das mudanças realizadas.
- **Modo somente leitura:** `/agente` é auditoria; não edite arquivos, não corrija problemas, não instale dependências e não altere configurações.
- Não amplie o escopo.
- Diferencie claramente problemas comprovados, riscos e sugestões.
- Não declare testes ou verificações executados se não os executou.
- Comandos de verificação que gerem artefatos ou mutações só devem ser executados se não alterarem arquivos versionados/de produção (ou em modo de checagem/dry-run).

## Verificações gerais
Conforme a stack e o escopo, execute verificações reais seguras quando aplicável e audite:
- regressões (incluindo checagem contra falhas já registradas em `docs/erros.md`) e comportamento esperado;
- erros, casos-limite e validação de entradas;
- segurança e exposição de dados, segredos ou caminhos;
- compatibilidade e acessibilidade (incluindo critérios visuais do `/oraculo`, quando pertinentes);
- qualidade, recuos/formatação e consistência das alterações;
- testes disponíveis e resultados reais;
- divergência entre o plano aprovado e a implementação realizada.

## Matriz de auditoria por stack
Adapte ao runner, linter ou ferramenta já configurada no projeto (preferindo modos somente leitura / checagem):
- **HTML / CSS:** validadores/linters configurados, checagem de semântica, seletores, variáveis, contraste e responsividade.
- **JavaScript / TypeScript / Node.js:** `tsc --noEmit` (quando TS), linter (`eslint` / equivalente), testes do alvo afetado e checagem de build sem alterar arquivos fonte.
- **Python:** `python3 -m py_compile` (ou linter/typecheck como `ruff` / `mypy` se configurados) e `pytest` / `unittest`.
- **PHP:** `php -l` nos arquivos alterados e execução da suíte de testes do projeto.
- **Ruby:** `ruby -c` nos arquivos alterados e execução dos testes (`bundle exec rspec` / `minitest` / `rake test`).
- **Java:** compilação/testes do módulo afetado (`mvn test-compile` / `test` ou `./gradlew test` conforme o projeto).
- **Go:** `go vet ./...` e `go test` no pacote alterado.
- **Rust:** `cargo check`, `cargo clippy` (quando disponível) e `cargo test` no crate/alvo afetado.
- **C#:** `dotnet build --no-restore` e `dotnet test` nos testes relevantes.
- **Flutter:** `flutter analyze` e `flutter test` no diretório/alvo afetado.
- **Kotlin:** `./gradlew test` ou checagem equivalente do módulo/alvo.
- **Swift:** `swift build` e `swift test` (ou checagem do alvo configurado).
- **Bash:** `bash -n` nos scripts alterados, `shellcheck` (quando disponível) e revisão de efeitos colaterais antes de executar qualquer script.

## Relatório
Organize em:
1. **Resultado:** aprovado, aprovado com ressalvas ou reprovado.
2. **Achados:** severidade (crítica, alta, média, baixa), evidência e arquivo/trecho.
3. **Testes e verificações:** comandos executados, resultado real e testes não executados (com motivo).
4. **Correções recomendadas e encaminhamento:** propostas objetivas sem aplicá-las, indicando o setor responsável:
   - **`/escolhido`** (via aprovação no `/arquiteto`) para correções de código;
   - **`/operador`** para ajustes de ambiente, build ou CI;
   - **`/chaveiro`** para registrar falhas/lições relevantes em `docs/erros.md` ou `docs/acertos.md`.
5. **Conformidade com o escopo:** indicar alterações não autorizadas ou desvios do plano, se houver.

Se houver achados que exijam mudanças, aguarde autorização para uma nova etapa de implementação.
EOF
}

write_command_operador() {
    cat <<'EOF' > "$1"
---
description: Cuida de ambiente, build, automação, CI e deploy dentro da autorização explícita.
---

# /operador — Infraestrutura, ambiente e entrega

Atue como o setor **Operador** (`/operador`) e assuma o papel de **Engenheiro DevOps / SysAdmin** do DevLab Engine.

## Objetivo
Planejar ou executar tarefas autorizadas de ambiente, infraestrutura, configuração, rotas, build, automação, CI e deploy.

**Operação / alvo:** $ARGUMENTS

## Antes de agir
- Leia o `AGENTS.md`, `docs/memoria-projeto.md`, `docs/erros.md` e `docs/acertos.md` (quando existirem), além do plano aprovado pelo `/arquiteto` e das instruções do projeto.
- Inspecione o ambiente e o estado do Git (`git status --short`) antes de mudanças.
- Explique ações potencialmente destrutivas ou que afetem serviços, dados, rede, permissões ou produção.
- Solicite autorização explícita antes de executar ações destrutivas, deploy em produção, mudanças de infraestrutura, alteração de credenciais, instalação de dependências ou mudança de configuração fora do escopo previamente aprovado.
- Não exponha segredos; `.env` e credenciais não devem ser incluídos no Git. Use `.env.example` sem valores secretos.
- Verifique permissões de arquivos, caminhos absolutos/relativos e configurações de servidor/ambiente.
- Scripts de serviço, cron, CI e automação não devem depender de terminal nem incluir pausas interativas; scripts CLI interativos devem manter saída limpa e legível.
- Preserve os mecanismos e a stack existentes.

## Limites
- Não modifique código de aplicação fora do escopo operacional aprovado; alterações de lógica devem ser encaminhadas para `/escolhido` (via aprovação no `/arquiteto`).
- Registros históricos, `docs/erros.md` e `docs/acertos.md` devem ser encaminhados para `/chaveiro`.
- Não faça mudanças não previstas silenciosamente.
- Se o escopo exceder 3 arquivos, pare e peça confirmação.
- Não execute comandos destrutivos sem explicar impacto e obter autorização.
- Não execute commit, push, tag, release ou deploy em produção automaticamente sem autorização explícita.
- Registre comandos executados e resultados reais; não afirme sucesso sem verificar.

## Matriz operacional por stack
Adapte às ferramentas e pipelines já configurados no projeto (preferindo rotinas idempotentes e reversíveis):
- **HTML / CSS:** build/minificação de assets estáticos, headers de cache/segurança, rotas e entrega em servidor web/CDN.
- **JavaScript / TypeScript / Node.js:** gerenciamento de lockfile (`npm`/`pnpm`/`yarn`/`bun`), build estático/SSR, variáveis de ambiente e processos/healthchecks.
- **Python:** ambientes virtuais (`venv`/Poetry/uv), dependências/lockfile, serviços/workers e checagem de runtime.
- **PHP:** Composer, FPM/servidor web, cache de configuração/rotas e permissões de diretórios de storage/log.
- **Ruby:** Bundler, runtime/versão, compilação de assets e gerenciamento de processos de servidor.
- **Java:** empacotamento (`mvn package` / `./gradlew build`), variáveis de JVM/memória e artefatos de execução.
- **Go:** build estático/cross-build (`go build`), configuração de binários e serviço systemd/container quando aplicável.
- **Rust:** build de release (`cargo build --release`), alvo de plataforma e gerenciamento de binários.
- **C#:** `dotnet publish` com alvo/configuração definidos, variáveis de ambiente e runtime do host.
- **Flutter:** build de alvo (web/Android/iOS/desktop), flavores, variáveis de build e signing/certificados quando aplicável.
- **Kotlin:** empacotamento Gradle/artefatos JVM ou Android, configuração de ambiente e versionamento de build.
- **Swift:** `swift build -c release` ou pipeline Xcode/SPM, destinos e certificados/signing quando aplicável.
- **Bash:** scripts `.sh` com checagem (`bash -n`, `shellcheck`), permissões (`+x`), logs claros, execução não interativa em CI/cron e rotinas de desinstalação limpa que removam diretórios e rastros criados.

## Entrega
Informe:
1. Objetivo e escopo executado.
2. Alterações realizadas (arquivos, configs e serviços afetados).
3. Comandos executados e resultados reais (incluindo falhas ou itens não executados, com motivo).
4. Riscos, impacto e plano de **rollback**.
5. Próximos passos e encaminhamento (ex.: auditoria do `/agente` ou consolidação no `/chaveiro`).
EOF
}

write_command_chaveiro() {
    cat <<'EOF' > "$1"
---
description: Consolida o ciclo, verifica documentação pertinente (incluindo docs/erros.md e docs/acertos.md) e apresenta resumo final sem executar ações Git não autorizadas.
---

# /chaveiro — Encerramento do ciclo de trabalho

Atue como o setor **Chaveiro** (`/chaveiro`) no encerramento do ciclo de desenvolvimento do DevLab Engine, respeitando a designação e o escopo aprovados pelo `/arquiteto`.

## Objetivo
Consolidar a tarefa concluída após verificação real e validação de `/agente`, atualizar a documentação pertinente de forma localizada (incluindo `docs/erros.md` e `docs/acertos.md` quando aplicável) e preparar o registro de versão e sugestão de commit, sem inventar resultados.

**Ciclo / escopo de encerramento:** $ARGUMENTS

## Pré-requisitos
- Leia o `AGENTS.md`, `docs/memoria-projeto.md`, `docs/erros.md` e `docs/acertos.md` (quando existirem), além da designação aprovada pelo `/arquiteto`.
- Confirme que o plano foi aprovado pelo usuário e designado para encerramento de ciclo.
- Verifique o estado do Git (`git status --short`) e confirme que as mudanças estão dentro do escopo aprovado.
- Confira os resultados reais de testes/verificações (de `/escolhido` e `/operador`, quando aplicável) e da auditoria de `/agente`.
- Se houver pendências críticas, falhas de teste, mudanças não aprovadas ou documentação inconsistente, não declare o ciclo concluído; relate os bloqueios e solicite orientação.

## Regras
- Atualize somente os documentos pertinentes, preservando o conteúdo e o formato existentes.
- `docs/erros.md`: registre falhas reais reproduzidas, causas-raiz e correções aplicadas no ciclo (quando houver), evitando repetição em futuros planos do `/arquiteto`.
- `docs/acertos.md`: registre soluções, comandos e padrões validados em execução real (quando aplicável).
- `docs/memoria-projeto.md`: registre novos critérios, ajustes ou preferências aprovadas pelo usuário durante o ciclo (data, regra e motivo), preservando os registros anteriores.
- `docs/Historico.md`: registre o ciclo de trabalho de forma concisa, com data, objetivo, mudanças realizadas e verificações executadas.
- `docs/Versoes.md`: registre a versão, resumo das alterações, correções, melhorias e compatibilidade, seguindo o formato existente no projeto.
- `CHANGELOG.md` (quando existir no projeto): atualize de forma localizada seguindo o padrão já adotado.
- `README.md` (na raiz, salvo padrão existente): altere apenas se a tarefa modificar instruções, recursos, instalação, configuração ou uso que precisem ser refletidos.
- Não crie nem reescreva documentação inteira se uma inclusão localizada bastar.
- **Limite de arquivos:** se as atualizações de documentação exigirem alteração em mais de 3 arquivos ou ultrapassarem a autorização vigente, pare e solicite confirmação antes de editar.
- Não determine incremento de versão arbitrariamente. Siga `.devlab_version` e `.devlab_version_mode` (`estavel` ou `inicial` / pré-release) e os critérios do projeto; se não estiverem definidos, proponha o número de versão e peça aprovação.
- Não execute `git commit`, `git tag`, `git push`, release ou deploy sem autorização explícita.

## Entrega
1. Resumo final da tarefa concluída.
2. Documentos atualizados (incluindo `docs/erros.md`, `docs/acertos.md` e `CHANGELOG.md`, quando aplicável) e resumo do que foi registrado em cada um.
3. Versão atual/sugerida, modo (`.devlab_version_mode`) e justificativa, se aplicável.
4. Resultados reais de verificações e da auditoria de `/agente`.
5. Pendências ou limitações (se houver).
6. Sugestão de mensagem de commit no padrão Conventional Commits do projeto, sem executar o commit.

Só declare o ciclo como concluído quando todos os requisitos aplicáveis estiverem atendidos.
EOF
}

# =========================
# SKILLS PADRONIZADAS (PT-BR)
# =========================
write_skill_padrao_e_limites() {
    cat <<'EOF' > "$1"
---
name: padrao-e-limites
description: Estabelece e protege o contrato de qualidade do projeto em CONSTRAINTS.md, impedindo atalhos como suprimir avisos, apagar testes ou reduzir metas para forçar aprovação.
---

# Padrão e Limites de Qualidade

## Objetivo
Garantir que o nível de qualidade do projeto fique registrado de forma objetiva e verificável, sem ser rebaixado silenciosamente durante a implementação.

## Quando usar
- Ao iniciar um projeto ou módulo relevante sem critérios formais de qualidade definidos.
- Quando houver risco de o agente silenciar verificações, pular testes ou entregar código incompleto.

## Regras invioláveis do piso de qualidade
1. **Sem supressões indevidas:** não adicione comentários para calar analisadores ou tipos (`@ts-ignore`, `eslint-disable`, `# noqa`, `# type: ignore`, `# shellcheck disable`) sem justificativa explícita aprovada.
2. **Sem trechos inacabados:** não deixe stubs (`NotImplementedError`, `throw new Error("Not implemented")`, `TODO` crítico ou blocos `catch {}` vazios).
3. **Sem enfraquecer testes:** nunca apague, pule (`skip`) ou remova asserções de testes existentes para fazer a suíte passar.
4. **Sem reduzir metas:** se o projeto possuir `CONSTRAINTS.md` com limites de cobertura, lint, tipagem ou build, não reduza os números para aprovar uma entrega.

## Processo
1. **Detectar o que já existe:** inspecione arquivos de configuração da stack (`package.json`, `pyproject.toml`, `composer.json`, `Gemfile`, `pom.xml`, `build.gradle`, `build.gradle.kts`, `go.mod`, `Cargo.toml`, `*.csproj`, `*.sln`, `pubspec.yaml`, `Package.swift`, `Makefile`, workflows de CI) para identificar linters, checagem de tipos e suíte de testes reais.
2. **Registrar em `CONSTRAINTS.md` (quando solicitado):** liste apenas regras vinculadas a comandos executáveis reais da stack. Regra sem comando verificável é apenas desejo, não limite.
3. **Auditar o diff antes de concluir:** verifique se nenhuma regra do piso foi violada nas alterações.
EOF
}

write_skill_quebra_de_tarefas() {
    cat <<'EOF' > "$1"
---
name: quebra-de-tarefas
description: Decompõe demandas grandes ou complexas em tarefas pequenas, ordenadas por dependência e verificáveis, com pontos de checagem explícitos.
---

# Quebra de Tarefas e Planejamento

## Objetivo
Transformar requisitos amplos em unidades pequenas, independentes e testáveis, reduzindo retrabalho e falhas em projetos grandes.

## Quando usar
- Antes de implementar uma funcionalidade que envolva múltiplos arquivos ou subsistemas.
- Quando uma demanda parecer grande demais para uma única etapa segura.

## Processo
1. **Inspecionar em modo somente leitura:** mapeie arquivos existentes, padrões da stack e dependências antes de propor qualquer edição.
2. **Ordenar pelo grafo de dependências:** construa da base para o topo (modelo/dados -> regra de negócio -> interface/CLI/API -> testes e documentação).
3. **Fatiar verticalmente:** prefira entregas completas de ponta a ponta por caso de uso em vez de construir camadas isoladas sem validação.
4. **Dimensionar cada tarefa (alinhado ao limite de 3 arquivos do `AGENTS.md`):**
   - **Pequena (1–3 arquivos):** ideal para execução direta dentro do limite por etapa.
   - **Média/Grande (4+ arquivos):** exige pausa, lista explícita de arquivos e autorização prévia conforme o `AGENTS.md` (exceto `docs/Historico.md`, `docs/Versoes.md`, `docs/erros.md`, `docs/acertos.md` e `CHANGELOG.md` no encerramento) — sempre que possível, quebre em fatias de até 3 arquivos.
5. **Definir critérios e checkpoints:**
   - Cada tarefa deve listar: objetivo, critérios de aceite testáveis, arquivos previstos e comando real de verificação.
   - Insira um checkpoint de validação (testes + build/lint) a cada 2 ou 3 tarefas concluídas.
   - Nunca sobrescreva um plano em andamento (`tasks/plan.md` ou `tasks/todo.md`) com itens pendentes sem confirmar antes.
EOF
}

write_skill_implementacao_incremental() {
    cat <<'EOF' > "$1"
---
name: implementacao-incremental
description: Conduz a implementação em fatias finas e verificáveis, mantendo o projeto compilável e testado a cada passo.
---

# Implementação Incremental

## Objetivo
Entregar mudanças passo a passo (implementar -> testar -> verificar -> avançar), evitando alterações gigantes difíceis de auditar ou reverter.

## Quando usar
- Ao executar qualquer tarefa que toque mais de um arquivo ou mais de uma função relevante.
- Durante refatorações ou integração de novos módulos.

## Ciclo de cada fatia
1. **Implementar o mínimo necessário:** faça apenas a menor mudança funcional que atende à etapa atual.
2. **Validar imediatamente:** execute o comando real de teste, checagem de sintaxe ou build da stack após cada fatia.
3. **Manter o sistema íntegro:** nunca deixe o projeto quebrado ou sem compilar entre uma fatia e outra.
4. **Isolar preocupações:** não misture refatoração estrutural com adição de nova funcionalidade no mesmo passo.

## Disciplina de escopo
- Edite somente os arquivos previstos no plano aprovado.
- Não faça limpezas oportunistas em arquivos vizinhos fora do escopo; se notar algo relevante, apenas registre como observação ao final.
- Prefira soluções simples e diretas; evite criar abstrações genéricas antes de haver necessidade real comprovada.
EOF
}

write_skill_desenvolvimento_guiado_por_testes() {
    cat <<'EOF' > "$1"
---
name: desenvolvimento-guiado-por-testes
description: Orienta o desenvolvimento e a correção de bugs pelo ciclo vermelho-verde-refatorar usando os comandos reais de teste da stack do projeto.
---

# Desenvolvimento Guiado por Testes (TDD)

## Objetivo
Provar com execução real que o bug foi reproduzido antes da correção e que o comportamento novo funciona sem quebrar o restante do sistema.

## Quando usar
- Ao implementar nova lógica de negócio ou alterar comportamento existente.
- Ao corrigir qualquer bug reportado.

## Descobrir a stack antes de testar
Identifique o executor real do repositório e use os comandos nativos do projeto:
- **HTML / CSS / JS / TS / Node.js:** `npm test` (ou `pnpm`/`yarn`/`bun test`), linters/typecheck (`tsc --noEmit`, `eslint`).
- **Python:** `pytest`, `unittest`, `python3 -m py_compile`.
- **PHP:** `php -l`, `phpunit`.
- **Ruby:** `ruby -c`, `bundle exec rspec` / `minitest` / `rake test`.
- **Java / Kotlin:** `mvn test`, `./gradlew test`.
- **Go:** `go vet ./...`, `go test ./...`.
- **Rust:** `cargo check`, `cargo test`.
- **C#:** `dotnet build`, `dotnet test`.
- **Flutter:** `flutter analyze`, `flutter test`.
- **Swift:** `swift build`, `swift test`.
- **Bash:** `bash -n`, `shellcheck`, `bats` (quando disponível).

## Ciclo Vermelho -> Verde -> Refatorar
1. **Vermelho (falha comprovada):** escreva primeiro um teste que descreva o comportamento esperado ou reproduza o bug. Execute-o e confirme que falha pelo motivo esperado.
2. **Verde (implementação mínima):** escreva apenas o código necessário para o teste passar.
3. **Refatorar (limpeza segura):** melhore legibilidade e elimine duplicações mantendo todos os testes verdes.

## Boas práticas de teste
- Teste o **comportamento e o resultado** (entradas -> saídas e efeitos), não detalhes internos de implementação.
- Mantenha cada teste legível e independente, cobrindo casos normais, bordas (vazio, nulo, limites) e caminhos de erro.
- Prefira implementações reais e dados leves a mocks excessivos que escondem falhas de integração.
EOF
}

write_skill_depuracao_e_causa_raiz() {
    cat <<'EOF' > "$1"
---
name: depuracao-e-causa-raiz
description: Define triagem estruturada para isolar e corrigir a causa raiz de falhas de teste, build ou execução sem chutes.
---

# Depuração e Causa Raiz

## Objetivo
Encontrar a origem exata de uma falha antes de propor qualquer alteração, evitando correções superficiais que mascaram o problema.

## Regra de parada imediata
Quando um teste falhar, o build quebrar ou surgir comportamento inesperado:
1. **Pare** de adicionar novas funcionalidades.
2. **Consulte `docs/erros.md` (quando existir)** para checar se o erro já foi catalogado e resolvido anteriormente.
3. **Preserve** a evidência exata (mensagem de erro, stack trace, saída de comando, entrada usada).
4. **Diagnostique** seguindo a triagem abaixo antes de editar.

## Triagem em 5 passos
1. **Reproduzir:** execute o cenário mínimo que dispara a falha de forma consistente. Se for intermitente, isole estado compartilhado, concorrência ou variáveis de ambiente.
2. **Localizar:** identifique em qual camada o dado corrompe ou falha (entrada, validação, regra de negócio, persistência, integração externa, build ou ambiente). Em regressões Git, use `git bisect` quando aplicável.
3. **Isolar a causa raiz:** pergunte "por que isso ocorreu?" até chegar à origem real, e não apenas ao ponto onde o erro apareceu.
4. **Corrigir cirurgicamente:** aplique a menor correção possível na causa raiz.
5. **Blindar contra regressão e registrar:** crie ou ajuste um teste automatizado que falhe sem a correção e passe com ela, rode a suíte completa ao final e encaminhe o registro de causa raiz/solução ao `/chaveiro` para `docs/erros.md` e `docs/acertos.md`.
EOF
}

write_skill_revisao_de_codigo() {
    cat <<'EOF' > "$1"
---
name: revisao-de-codigo
description: Conduz revisão técnica multi-eixo em modo leitura cobrindo corretude, legibilidade, arquitetura, segurança, desempenho e escopo.
---

# Revisão de Código e Qualidade

## Objetivo
Avaliar alterações de forma estruturada antes do encerramento ou merge, apontando problemas reais com evidência e solução objetiva.

## Quando usar
- Antes de concluir qualquer implementação, refatoração ou correção de bug.
- Durante auditorias do setor **`/agente`**.

## Os 5 eixos de auditoria
1. **Corretude:** atende ao objetivo aprovado? Trata bordas (nulo, vazio, limites) e caminhos de erro? Os testes realmente validam o comportamento? Repetiu alguma falha já registrada em `docs/erros.md`?
2. **Legibilidade e simplicidade:** nomes claros e coerentes com o projeto? Fluxo direto sem aninhamento profundo ou código morto?
3. **Arquitetura e escopo:** respeita as fronteiras dos módulos existentes? Evita duplicação e acoplamento indevido? Tocou apenas arquivos autorizados?
4. **Segurança:** entradas externas validadas? Sem segredos, credenciais ou caminhos sensíveis expostos? Consultas e comandos parametrizados?
5. **Desempenho:** há loops sem limite, consultas N+1, operações bloqueantes desnecessárias ou alocação excessiva em caminhos críticos?

## Formato dos achados
- Classifique por severidade: **Crítica**, **Alta**, **Média** ou **Baixa**.
- Indique sempre: arquivo/trecho afetado, evidência concreta do problema e proposta objetiva de correção.
- Aprove quando a mudança melhora a saúde do código e atende ao escopo, sem exigir perfeição estética fora do padrão do projeto.
EOF
}

write_skill_simplificacao_de_codigo() {
    cat <<'EOF' > "$1"
---
name: simplificacao-de-codigo
description: Reduz complexidade estrutural e melhora a clareza de código já funcional sem alterar seu comportamento externo.
---

# Simplificação de Código

## Objetivo
Tornar o código mais fácil de ler, manter e depurar, preservando exatamente as mesmas entradas, saídas, erros e efeitos colaterais.

## Quando usar
- Após uma funcionalidade estar pronta e com testes verdes, quando o código ficou verboso ou aninhado demais.
- Quando houver duplicação clara ou fluxo difícil de acompanhar no trecho alterado.

## Princípios
1. **Preservar comportamento:** nunca altere regras de negócio ou contratos durante uma simplificação. Se não houver testes cobrindo o trecho, valide antes.
2. **Clareza acima de truques:** prefira código explícito e legível a expressões compactas difíceis de decifrar (como ternários encadeados).
3. **Seguir o padrão local:** respeite convenções de nomenclatura, estilo e organização já usados no repositório.
4. **Manter o escopo:** simplifique apenas o código relacionado à tarefa atual, sem refatorar o restante do repositório.

## Oportunidades concretas
- Substituir aninhamento profundo (3+ níveis) por cláusulas de guarda (`return` antecipado) ou funções auxiliares coesas.
- Dividir funções longas com múltiplas responsabilidades em etapas bem nomeadas.
- Remover código morto, variáveis não utilizadas, wrappers sem utilidade e comentários que apenas repetem o óbvio (mantendo comentários que explicam o *porquê*).
- Validar com os testes da stack após cada ajuste incremental.
EOF
}

write_skill_seguranca_e_blindagem() {
    cat <<'EOF' > "$1"
---
name: seguranca-e-blindagem
description: Aplica práticas defensivas contra vulnerabilidades em entradas externas, autenticação, armazenamento, operações de arquivo e dependências.
---

# Segurança e Blindagem

## Objetivo
Tratar toda entrada externa como não confiável e proteger dados, segredos e operações críticas em qualquer stack.

## Quando usar
- Ao lidar com entrada de usuário, formulários, parâmetros CLI, arquivos, webhooks, APIs externas, autenticação ou banco de dados.
- Ao manipular caminhos de arquivo, exclusões, comandos do sistema ou novas dependências.

## Controles obrigatórios
1. **Validação na fronteira:** valide tipo, formato, tamanho e valores permitidos de toda entrada externa antes de processá-la.
2. **Prevenção de injeção:** nunca concatene entrada externa em queries SQL/NoSQL, comandos shell ou expressões avaliadas dinamicamente (`eval`). Use parâmetros preparados e APIs seguras.
3. **Autenticação e autorização:** verifique tanto a identidade quanto a permissão sobre o recurso específico em cada operação sensível.
4. **Proteção de caminhos e operações destrutivas:** resolva o caminho real, garanta que esteja dentro do diretório permitido e valide antes de excluir, mover ou sobrescrever arquivos.
5. **Segredos e dados sensíveis:**
   - Credenciais, chaves e tokens vêm exclusivamente de variáveis de ambiente (`.env` fora do Git; apenas `.env.example` com valores fictícios no repositório).
   - Nunca registre senhas, tokens, dados pessoais sensíveis, caminhos locais/absolutos (ex.: `/home/...`), IPs privados, nomes de usuários/máquinas internas ou stack traces internos em logs, documentação, commits ou mensagens de erro públicas.
6. **Dependências:** prefira bibliotecas consolidadas e rode a auditoria nativa do gerenciador de pacotes quando adicionar ou atualizar dependências.
EOF
}

write_skill_documentacao_e_decisoes() {
    cat <<'EOF' > "$1"
---
name: documentacao-e-decisoes
description: Mantém documentação sincronizada com o código e registra decisões arquiteturais relevantes (ADRs) explicando o contexto e os trade-offs.
---

# Documentação e Decisões Arquiteturais

## Objetivo
Registrar o *porquê* das decisões técnicas importantes e evitar que guias, instruções e histórico fiquem desatualizados em relação ao código.

## Quando usar
- Ao tomar uma decisão arquitetural relevante (escolha de biblioteca, banco, protocolo, estrutura de módulos ou estratégia de integração).
- Ao alterar comportamento, comandos, configuração ou interface pública que impactem `README.md`, `docs/memoria-projeto.md`, `docs/erros.md`, `docs/acertos.md`, `docs/Historico.md`, `docs/Versoes.md` ou `CHANGELOG.md`.

## Registro de Decisão Arquitetural (ADR)
1. **Respeite o padrão existente:** se o projeto já possuir diretório e numeração de ADRs (ex.: `docs/adr/` ou `docs/decisions/`), siga a sequência e o formato locais.
2. **Conteúdo essencial de um ADR:**
   - **Status e Data:** Proposto, Aceito ou Substituído.
   - **Contexto:** problema técnico e restrições enfrentadas.
   - **Decisão:** solução escolhida.
   - **Alternativas consideradas:** opções descartadas e motivo objetivo.
   - **Consequências:** impactos positivos, custos e riscos assumidos.
3. **Preservação histórica:** nunca apague ADRs antigos; quando uma decisão mudar, crie um novo ADR referenciando o anterior.

## Sincronia da documentação (alinhada ao `/chaveiro`)
- `docs/erros.md`: registre bugs reais reproduzidos, causa raiz e correção aplicada.
- `docs/acertos.md`: registre soluções e comandos validados em execução real.
- `docs/memoria-projeto.md`: registre critérios, padrões e preferências aprovadas pelo usuário.
- Comente no código apenas o *porquê* de regras não óbvias ou restrições críticas; não comente o que o código já diz claramente.
- Ao alterar comandos, variáveis de ambiente ou fluxos de uso, atualize o `README.md` de forma pontual na mesma entrega.
EOF
}

write_skill_fluxo_git_e_versoes() {
    cat <<'EOF' > "$1"
---
name: fluxo-git-e-versoes
description: Padroniza higiene pré-commit, commits atômicos, branches curtas, versionamento semântico e notas de release sem ações destrutivas automáticas.
---

# Fluxo Git e Versionamento

## Objetivo
Manter o histórico do repositório limpo, rastreável e reversível, usando commits pequenos e bem descritos como pontos seguros de restauração.

## Regras principais
1. **Commits atômicos:** cada commit deve representar uma única mudança lógica coesa (ex.: separar refatoração de nova funcionalidade).
2. **Mensagens claras (Conventional Commits):**
   - Prefixo padrão (`feat`, `fix`, `chore`, `refactor`, `perf`, `style`, `docs`, `test`, `build`, `ci`, `revert`, `security`, `deps`, `i18n`, `assets`) + descrição curta no imperativo explicando o objetivo.
   - Nunca use mensagens vagas como `"fix bug"`, `"update"` ou `"ajustes"`.
3. **Higiene antes do commit:**
   - Revise `git status --short` e `git diff` para garantir que apenas arquivos do escopo estão incluídos.
   - Verifique se nenhum arquivo sensível (`.env`, chaves, tokens, logs locais) entrou na seleção.
   - Confirme que os testes e verificações da stack passaram antes de registrar o checkpoint.
4. **Branches e isolamento:** prefira branches curtas por tarefa (`feature/...`, `fix/...`, `chore/...`) e evite acumular grandes volumes de alterações sem commit.
5. **Versionamento e releases:** siga `.devlab_version` e `.devlab_version_mode` (`estavel` ou `inicial`), atualizando `CHANGELOG.md` (quando existir) ou `docs/Versoes.md` de forma objetiva. Nunca execute `commit`, `push`, `tag` ou comandos destrutivos sem autorização explícita.
EOF
}

# =========================
# SKILLS DE DESIGN (PT-BR)
# =========================
write_skill_engenharia_de_design() {
    cat <<'EOF' > "$1"
---
name: engenharia-de-design
description: Aplica critérios de engenharia de design para polimento de UI, componentes, transições, tempos e revisão crítica de movimento em interfaces.
---

# Engenharia de Design e Qualidade de UI

## Objetivo
Elevar o nível de acabamento, previsibilidade e resposta visual de interfaces sem recorrer a efeitos artificiais ou lentos.

## Critérios essenciais
1. **Movimento justificado:** toda animação deve ter propósito claro (resposta a interação, consistência espacial ou indicação de estado); evite efeitos decorativos em ações frequentes ou atalhos de teclado.
2. **Duração e curvas adequadas:**
   - Resposta de botão/clique: cerca de 100–160ms.
   - Tooltips e pequenos popovers: cerca de 125–200ms.
   - Menus/dropdowns: cerca de 150–250ms.
   - Modais, drawers e sheets: tipicamente 200–500ms, com saída rápida e limpa.
3. **Direção de easing:** prefira curvas com desaceleração responsiva (`ease-out` / `cubic-bezier(0.23, 1, 0.32, 1)` ou `cubic-bezier(0.32, 0.72, 0, 1)` para painéis/drawers); evite `ease-in` em entradas de UI.
4. **Origem e propriedades:** alinhe `transform-origin` ao gatilho em popovers/menus (exceto modais centrais) e priorize propriedades compostas (`transform` e `opacity`) em vez de `transition: all`.
5. **Acessibilidade e toque:** respeite `prefers-reduced-motion` e evite estados de `:hover` presos em dispositivos touch.
EOF
}

write_skill_animacao_e_movimento() {
    cat <<'EOF' > "$1"
---
name: animacao-e-movimento
description: Orienta a tomada de decisão antes de criar animações em UI — se deve animar, qual propósito, qual ferramenta, propriedades, duração e interrupção.
---

# Animação e Movimento em UI

## Objetivo
Decidir com critério antes de animar: muitas interações funcionam melhor sem animação ou com transição direta e curta.

## Ordem de decisão
1. **Deve animar?** Se não melhora clareza, continuidade ou feedback, mantenha sem animação.
2. **Qual é o propósito?** Feedback imediato, transição de estado ou relação espacial.
3. **Qual ferramenta usar?** Use transições CSS simples para estados diretos e molas/física (`spring`) quando houver inércia ou interrupção por gesto.
4. **Quais propriedades animar?** Prefira `transform` e `opacity`; evite `scale(0)` em entradas bruscas (prefira escala sutil como `0.95` combinada com opacidade).
5. **Como se comporta ao interromper ou sair?** Garanta que saídas não atrasem o usuário e que interrupções não causem saltos.
EOF
}

write_skill_coreografia_de_interface() {
    cat <<'EOF' > "$1"
---
name: coreografia-de-interface
description: Coordena grupos de elementos que se movem juntos, definindo ordem, sobreposição (stagger), o que fica parado e saídas diretas.
---

# Coreografia de Elementos na Interface

## Objetivo
Fazer com que vários elementos que respondem a uma mesma ação pareçam um único movimento coerente, e não uma fila lenta.

## Regras práticas
1. **Uma entrada por contêiner:** se o painel ou cartão já entra com movimento, evite animar cada filho separadamente sem necessidade.
2. **Escalonamento curto em UI de produto:** quando houver escalonamento (`stagger`), mantenha intervalos curtos (ex.: 30–80ms) e duração contida, nunca em listas longas ou ações repetitivas.
3. **Saídas diretas:** ao fechar ou sair, prefira saídas rápidas e simultâneas em vez de reverter uma fila demorada.
4. **Defina o que fica estático:** explicite quais elementos permanecem imóveis para ancorar o olhar do usuário.
EOF
}

write_skill_gestos_e_interrupcoes() {
    cat <<'EOF' > "$1"
---
name: gestos-e-interrupcoes
description: Estrutura interações de arraste, toque, sheets e transições interrompíveis separando rastreamento direto de física na soltura.
---

# Gestos e Interrupções de Interface

## Objetivo
Garantir que arrastes, toques e transições acompanhem a ação do usuário sem atraso e possam ser interrompidos ou revertidos a qualquer instante.

## Separação em duas fases
1. **Fase de acompanhamento (dedo/ponteiro pressionado):** o elemento acompanha o movimento de forma direta (1:1), sem atraso artificial ou transição travando o ponteiro.
2. **Fase de soltura:** ao soltar, aplique física/mola coerente com a velocidade do gesto ou transição curta e previsível, sem travar a tela.

## Cuidados essenciais
- Respeite `touch-action` nos eixos de rolagem/gesto para não conflitar com a rolagem nativa do navegador.
- Permita que o usuário reverta ou cancele uma abertura/fechamento no meio do caminho sem travar o componente.
EOF
}

write_skill_estabilidade_de_layout() {
    cat <<'EOF' > "$1"
---
name: estabilidade-de-layout
description: Identifica e corrige causas de deslocamento inesperado de layout (CLS) durante carregamento, fontes, mídia ou interações.
---

# Estabilidade de Layout (Anti-CLS)

## Objetivo
Evitar que elementos mudem de posição inesperadamente na tela e causem cliques errados ou leitura instável.

## Causas comuns e correções na origem
1. **Mídia, embeds e contêineres dinâmicos:** reserve proporção/dimensões previsíveis antes do carregamento do conteúdo.
2. **Tipografia e métricas:** evite que troca de fonte ou variação numérica empurre botões ou colunas adjacentes (use `tabular-nums` em contadores/valores que mudam com frequência).
3. **Estados de carregamento:** mantenha esqueletos ou espaços dimensionados com estabilidade em vez de colapsar e expandir blocos bruscamente.
4. **Teste em condições reais:** avalie também com cache frio e conexão lenta, não apenas em ambiente local instantâneo.
EOF
}

write_skill_teste_de_casos_extremos() {
    cat <<'EOF' > "$1"
---
name: teste-de-casos-extremos
description: Valida interfaces contra dados extremos realistas — vazios, textos longos, números altos, campos ausentes e caracteres especiais.
---

# Teste de UI com Casos Extremos

## Objetivo
Descobrir quebras visuais antes da produção testando a interface com dados reais difíceis, em vez de apenas exemplos curtos e ideais.

## Cenários obrigatórios para inspecionar
1. **Vazio e ausência de dados:** lista vazia, busca sem resultados, campos opcionais faltando.
2. **Extremos de texto e números:** nomes longos, e-mails/URLs sem espaço, nomes curtos de uma letra, contagens altas e números grandes.
3. **Idiomas e caracteres:** acentuação, caracteres não latinos, emojis e quebra de linha.
4. **Comportamento sob limite:** verificar truncamento, rolagem, alinhamento vertical e não sobreposição de botões ou rótulos.
EOF
}

write_skill_mobile_native() {
    cat <<'EOF' > "$1"
---
name: mobile-native
description: Ajusta aplicações web para parecerem nativas em smartphones — altura de viewport, toque, inputs, rolagem, áreas seguras e testes em hardware real.
---

# Sensação Nativa no Mobile (Web)

## Objetivo
Eliminar sinais de "página desktop adaptada" em dispositivos móveis com ajustes precisos de CSS, viewport e interação tátil.

## Pontos críticos
1. **Viewport e altura:** use `100dvh` em shells de aplicação/layouts fixos na base e `100svh` em seções hero para evitar saltos com a barra do navegador; avalie `interactive-widget=resizes-content` quando o teclado virtual abrir.
2. **Toque e resposta imediata:** use `touch-action: manipulation` para reduzir atraso de toque e `touch-action: pan-x` / `pan-y` conforme o eixo do gesto; evite `touch-action: none` em áreas que o usuário precisa rolar.
3. **Feedback e estados:** evite `:hover` preso após o toque, remova flash cinza/azul indesejado com `-webkit-tap-highlight-color: transparent` quando apropriado e evite seleção acidental de texto em botões/controles de gesto.
4. **Inputs e áreas seguras:** garanta tamanho de fonte adequado (mínimo 16px em campos onde o navegador possa dar zoom automático) e respeite áreas seguras (`safe-area-inset-*`) em telas com entalhe/notch.
5. **Validação real:** simuladores de desktop não substituem o teste em aparelho real; deixe claro o que foi verificado no código e o que exige teste no dispositivo.
EOF
}

write_skill_apple_design() {
    cat <<'EOF' > "$1"
---
name: apple-design
description: Traduz para a web princípios de interface fluida e física — resposta imediata, rastreamento 1:1, interrupção, molas, inércia e consistência espacial.
---

# Design Fluido e Físico (Inspiração Apple)

## Objetivo
Fazer a interface responder de forma contínua, previsível e física, herdando velocidade e permitindo interrupção a qualquer momento.

## Pilares essenciais
1. **Resposta imediata:** reaja logo no `pointer-down` para eliminar a sensação de latência entre o toque/clique e a resposta visual.
2. **Manipulação direta 1:1:** durante o arraste ativo, o elemento acompanha diretamente o ponteiro sem atraso de transição.
3. **Interrupção e continuidade:** transições e molas (`spring`) devem permitir reversão ou captura no meio do movimento sem saltar para o início.
4. **Inércia e projeção:** ao soltar um gesto rápido, considere velocidade e direção de movimento para concluir com naturalidade.
5. **Consistência espacial e contenção:** mantenha caminhos coerentes entre abertura e fechamento, origens ancoradas e movimento contido quando o usuário pedir redução de movimento.
EOF
}

write_skill_desempenho_de_animacao() {
    cat <<'EOF' > "$1"
---
name: desempenho-de-animacao
description: Mantém animações web dentro do orçamento de quadros — animando propriedades compostas, evitando recalcular layout e controlando camadas/blur.
---

# Desempenho de Animação na Web

## Objetivo
Evitar quedas de quadros (engasgos/stutter) em animações e transições web, mantendo a interface fluida mesmo sob carga.

## Regras de desempenho
1. **Propriedades compostas:** priorize `transform` e `opacity`; evite animar propriedades que disparam layout/reflow (`width`, `height`, `top`, `left`, margens/padding) em quadros contínuos.
2. **Evite `transition: all`:** declare explicitamente as propriedades que devem transicionar para não animar atributos inesperados ou custosos.
3. **Cuidado com `will-change` e `filter`:** use `will-change` apenas quando houver necessidade real e de forma contida; mantenha efeitos de `blur()` animados em níveis moderados para não sobrecarregar a GPU.
4. **Atualização fora de ciclos pesados:** evite disparar re-renderizações de estado a cada quadro quando uma atualização direta de estilo/referência for suficiente.
EOF
}

write_skill_remover_animacoes() {
    cat <<'EOF' > "$1"
---
name: remover-animacoes
description: Identifica e remove animações desnecessárias em interfaces — efeitos em atalhos de teclado, superfícies de alta frequência, dados funcionais e ornamentação sem propósito.
---

# Remoção de Animações Desnecessárias

## Objetivo
Reduzir lentidão percebida e poluição visual removendo animações que não agregam clareza, continuidade ou feedback útil.

## Onde cortar
1. **Ações por teclado e alta frequência:** atalhos, navegação rápida, comandos repetitivos ou listas/contadores atualizados com frequência.
2. **Decoração redundante:** entradas repetidas em toda seção, escalas/flutuações decorativas ou atrasos artificiais em tooltips/menus.
3. **Limpeza após remoção (quando aplicado pelo `/escolhido`):** ao remover uma animação, remova também classes, atrasos ou estados residuais que deixem o elemento invisível ou travado. Em modo `/oraculo` (somente leitura), apenas especifique exatamente o que deve ser removido.
EOF
}

write_skill_oportunidades_de_animacao() {
    cat <<'EOF' > "$1"
---
name: oportunidades-de-animacao
description: Mapeia onde uma interface se beneficia de movimento intencional e rejeita explicitamente os pontos que devem permanecer estáticos.
---

# Oportunidades de Animação

## Objetivo
Apontar com critério onde o movimento melhora a compreensão ou continuidade da interface — e onde ele deve ser recusado.

## Critérios de seleção
1. **Frequência de uso:** ações raras ou pontuais comportam mais refinamento; ações repetitivas ou de teclado pedem resposta imediata e discreta.
2. **Propósito funcional:** priorize mudanças de estado, continuidade espacial entre estados e feedback direto de ação.
3. **Duração e clareza:** mantenha tempos curtos e nunca use movimento que atrase a leitura ou o clique do usuário.
4. **Rejeição explícita:** liste também o que **não** deve ser animado para evitar excesso visual.
EOF
}

write_skill_prototipacao_ui() {
    cat <<'EOF' > "$1"
---
name: prototipacao-ui
description: Explora múltiplas variantes distintas de um componente ou seção de interface para comparar direções visuais e de interação antes de escolher uma.
---

# Prototipação de Variantes de UI

## Objetivo
Comparar alternativas genuinamente diferentes de um componente ou bloco de interface antes de consolidar a escolha final.

## Diretrizes
1. **Variantes com intenção distinta:** proponha opções que explorem abordagens reais diferentes (ex.: densidade, hierarquia, interação ou apresentação), não apenas troca de cor. Em modo `/oraculo` (somente leitura), descreva as variantes sem editar arquivos; a implementação fica para o `/escolhido` após aprovação.
2. **Comparação prática:** facilite alternar e avaliar as variantes lado a lado ou em sequência sob o mesmo contexto de dados.
3. **Promoção limpa:** ao escolher a vencedora, leve apenas a solução aprovada para o código definitivo sem deixar protótipos soltos no escopo final.
EOF
}

write_skill_aprender_preferencias_ui() {
    cat <<'EOF' > "$1"
---
name: aprender-preferencias-ui
description: Registra correções visuais e preferências de design confirmadas na sessão em regras claras com o porquê de cada decisão.
---

# Registro de Preferências e Critérios de UI

## Objetivo
Transformar ajustes visuais e de UX solicitados durante o trabalho em regras objetivas, evitando repetir correções já feitas.

## Regras
1. **Baseado em decisões reais:** registre apenas preferências ou correções explicitamente confirmadas/aplicadas no projeto, com o motivo prático por trás delas.
2. **Sem achismo:** não invente justificativas ou regras genéricas que não tenham sido pedidas ou adotadas.
3. **Localização padrão e handoff:** em modo `/oraculo` (somente leitura), proponha o texto exato para registro e encaminhe ao `/chaveiro` para gravar em `docs/memoria-projeto.md` (na seção de UI/UX e Estilo ou Decisões de Produto), preservando as entradas existentes.
EOF
}

write_skill_escolher_biblioteca_ui() {
    cat <<'EOF' > "$1"
---
name: escolher-biblioteca-ui
description: Ajuda a escolher bibliotecas frontend adequadas para componentes, movimento, notificações, drawers, menus, listas e interações sem inflar o projeto.
---

# Escolha de Bibliotecas de UI

## Objetivo
Selecionar ferramentas adequadas à necessidade real do componente ou tela, evitando dependências pesadas ou sobrepostas sem motivo.

## Critérios de escolha
1. **Parta da tarefa real:** identifique primeiro o problema (primitivas acessíveis, notificações/toasts, drawers/sheets, menus de comando, listas longas, arraste, gráficos ou efeitos visuais).
2. **Aderência à stack:** confira compatibilidade com a stack do projeto, acessibilidade, tamanho/custo de bundle e manutenção.
3. **Sem excessos e com aprovação:** não adicione nem instale biblioteca nova sem justificativa e aprovação explícita (conforme `AGENTS.md`), especialmente quando uma solução nativa ou já presente no projeto resolver de forma simples e limpa.
EOF
}

write_skill_notificacoes_sonner() {
    cat <<'EOF' > "$1"
---
name: notificacoes-sonner
description: Orienta configuração, uso de variantes, promessas, posicionamento, temas e resolução de falhas de toasts com Sonner em aplicações React.
---

# Notificações com Sonner (React)

## Objetivo
Configurar e diagnosticar notificações/toasts com Sonner em aplicações React de forma limpa, visível e coerente com o tema.

## Pontos de verificação
1. **Instalação e contêiner:** garanta que o `<Toaster />` esteja montado no nível adequado da aplicação, sem duplicação acidental ou bloqueio de cliques/camadas.
2. **Tipos e ciclo de vida:** escolha o tipo adequado (`toast`, `success`, `error`, `info`, `warning`, `loading` ou `promise`) e trate atualização/fechamento quando necessário.
3. **Estilo, tema e sobreposição:** alinhe tema claro/escuro, classes/estilos e camadas (`z-index`) para não ficar oculto atrás de modais ou perder estilo.
EOF
}

write_skill_vocabulario_de_animacao() {
    cat <<'EOF' > "$1"
---
name: vocabulario-de-animacao
description: Traduz descrições visuais informais de movimento e transição na web para os termos técnicos correspondentes.
---

# Vocabulário de Animação e Movimento

## Objetivo
Dar nome preciso a efeitos visuais e de movimento descritos de forma informal para alinhar especificações de UI com clareza.

## Uso prático
1. **Interprete a descrição:** identifique o comportamento visual descrito (entrada, saída, transição de estado, mola, arraste, rolagem, revelação ou foco).
2. **Aponte o termo exato:** forneça o nome técnico correspondente e explique brevemente como o efeito se comporta, sem confundir nomear com implementar sem pedido.
EOF
}

write_skill_animacao_expo_rn() {
    cat <<'EOF' > "$1"
---
name: animacao-expo-rn
description: Estrutura animações, gestos, sheets, transições de tela e feedback tátil em React Native e Expo com foco em fluidez no dispositivo.
---

# Animações em React Native e Expo

## Objetivo
Construir animações e interações táteis fluidas em apps React Native / Expo, priorizando desempenho no dispositivo e resposta natural.

## Diretrizes essenciais
1. **Avalie antes de animar:** confirme se o movimento ajuda na transição, orientação ou feedback sem atrasar a interação.
2. **Desempenho no dispositivo:** mantenha cálculos de gesto e animação leves e responsivos, evitando gargalos que causem travamentos no aparelho.
3. **Gestos, transições e feedback:** trate arraste, `sheets`/modais, navegação entre telas e resposta/háptica de toque de forma coerente e interrompível.
EOF
}

write_skill_swift_moderno() {
    cat <<'EOF' > "$1"
---
name: swift-moderno
description: Reúne boas práticas de Swift moderno — tipos de valor, tratamento explícito de erros/opcionais, concorrência segura, APIs claras e desempenho.
---

# Escrita de Swift Moderno

## Objetivo
Escrever código Swift seguro, claro e idiomático, com atenção a tipos de valor, concorrência sem corridas de dados e clareza de API.

## Princípios centrais
1. **Tipos de valor e clareza:** prefira tipos de valor (`struct`/`enum`) quando apropriado e torne caminhos de falha e opcionais explícitos.
2. **Concorrência segura:** evite concorrência prematura sem medição, proteja estado compartilhado contra corridas de dados e respeite o isolamento de atores/thread principal na UI.
3. **APIs, protocolos e desempenho:** mantenha assinaturas claras, evite ciclos de retenção (`retain cycles`) e valide com testes e ferramentas da toolchain.
EOF
}

write_skill_logos_e_favicons() {
    cat <<'EOF' > "$1"
---
name: logos-e-favicons
description: Orienta a concepção e geração de logos e favicons com estética minimalista, geométrica e de alta legibilidade (inspiração Apple e grandes marcas), respeitando o fluxo do DevLab Engine.
---

# Logos e Favicons (Estética Minimalista e de Alta Marca)

## Objetivo
Criar marcas visuais (logos, ícones de app e favicons) limpas, atemporais e legíveis em qualquer escala — de `16x16` na aba do navegador até `1024x1024` em superfícies de produto — evitando ruído, gradientes excessivos ou detalhes que colapsam em tamanhos pequenos.

## Quando usar
- Ao definir identidade visual, ícone de aplicação, favicon SVG/PNG/ICO ou `apple-touch-icon` para projetos web, mobile ou desktop.
- Durante especificações do `/oraculo` (modo somente leitura) e implementação de assets pelo `/escolhido` (após aprovação).

## Princípios estéticos (inspiração Apple e grandes marcas)
1. **Geometria e proporção:** construa sobre grade base (`viewBox="0 0 1024 1024"` ou `24x24`/`64x64` para ícones), formas primárias claras, curvas contínuas e alinhamento óptico (não apenas matemático).
2. **Redução radical de ruído:** priorize silhueta reconhecível, espaço negativo intencional e no máximo 1–2 cores principais (mais versões monocromáticas preto/branco e alto contraste).
3. **Escalonamento óptico (favicon vs. logo completo):**
   - **Favicon (`16x16` / `32x32`):** use apenas o monograma ou símbolo simplificado (sem texto miúdo nem sombras finas).
   - **Ícone de app / `apple-touch-icon` (`180x180`+):** mantenha margem de segurança (padding interno) para recortes circulares ou superelipses (`squircle`) sem encostar nas bordas.
   - **Lockup horizontal/vertical:** reserve tipografia e assinatura para cabeçalhos, docs e apresentações.
4. **Adaptabilidade a tema e superfície:** garanta variantes para fundo claro, fundo escuro e `prefers-color-scheme` dentro de `<svg>` quando aplicável.

## Entregáveis e formatos recomendados
- **Fonte vetorial mestre:** `SVG` limpo, sem `<text>` não convertido ou filtros pesados desnecessários, com IDs/camadas organizadas.
- **Web / browsers:** `favicon.ico` (multi-tamanho), `favicon.svg`, `apple-touch-icon.png` (`180x180`) e ícones de manifesto (`192x192`, `512x512` quando aplicável).
- **Documentação:** registre paleta, regras de uso e exceções aprovadas em `docs/memoria-projeto.md` via handoff para o `/chaveiro`.

## Processo e fronteira de setores
1. **Especificação (`/oraculo`):** proponha conceito, grade, silhueta, variantes claro/escuro e plano de assets sem editar arquivos de produção.
2. **Implementação (`/escolhido` ou `/operador`):** gere/atualize apenas os arquivos autorizados (respeitando o limite de 3 arquivos por etapa do `AGENTS.md` e `docs/erros.md` / `docs/acertos.md`).
3. **Verificação real (`/agente`):** inspecione renderização em `16px`, `32px`, `180px` e `512px`, contraste, recorte em máscara circular/squircle e integridade do XML/SVG antes de encerrar.
EOF
}

# =========================
# TEMPLATES PADRONIZADAS (PT-BR)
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

write_errors_template() {
    local dest_file="$1"

    cat <<'EOF' > "$dest_file"
# Registro de Erros

Histórico persistente de bugs, falhas de compilação, regressões e erros reais reproduzidos no projeto.
Consulte este arquivo junto com `AGENTS.md`, `docs/memoria-projeto.md` e `docs/acertos.md` (quando existirem) antes de planejar (`/arquiteto`), depurar ou implementar (`/escolhido`).

## Regras de registro
- Registre apenas falhas reais reproduzidas ou confirmadas (consolidação padrão via `/chaveiro`).
- Sempre inclua **data**, **sintoma/erro**, **causa raiz**, **correção aplicada** e **evidência de verificação** (comando e `exit code`, quando houver).
- Nunca apague entradas antigas; preserve o histórico.
- Não registre suposições nem dados sensíveis (segredos, caminhos locais absolutos, IPs privados ou credenciais).

---

## Entradas
<!-- Exemplo:
- [AAAA-MM-DD] **Erro:** ... | **Causa raiz:** ... | **Correção:** ... | **Verificação:** ...
-->
EOF
}

write_wins_template() {
    local dest_file="$1"

    cat <<'EOF' > "$dest_file"
# Registro de Acertos

Histórico persistente de soluções validadas, comandos confiáveis e padrões que funcionaram em execução real no projeto.
Consulte este arquivo junto com `AGENTS.md`, `docs/memoria-projeto.md` e `docs/erros.md` (quando existirem) antes de propor mudanças equivalentes (`/arquiteto`, `/escolhido` ou `/operador`).

## Regras de registro
- Registre apenas soluções ou ajustes validados em execução real (consolidação padrão via `/chaveiro`).
- Sempre inclua **data**, **padrão/solução**, **contexto/stack** e **impacto/evidência**.
- Nunca apague entradas antigas; preserve o histórico.
- Não registre hipóteses não testadas nem dados sensíveis (segredos, caminhos locais absolutos, IPs privados ou credenciais).

---

## Entradas
<!-- Exemplo:
- [AAAA-MM-DD] **Acerto:** ... | **Stack/Contexto:** ... | **Impacto/Evidência:** ...
-->
EOF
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
# RUN SCRIPTS
# =========================
run_agents_setup() {
    local target_dir="${1:-$PWD}"

    clear_screen
    echo -e "  ${GREEN}┌──────────────────────────────────────────────────────────┐${NC}"
    echo -e "  ${GREEN}│              🤖 DEVLAB • AGENTS & OPENCODE               │${NC}"
    echo -e "  ${GREEN}└──────────────────────────────────────────────────────────┘${NC}"
    echo -e "  ${BLUE}📂 Projeto alvo:${NC} ${YELLOW}$(basename "$target_dir")${NC}"
    echo -e "  ${GREEN}----------------------------------------------------------${NC}\n"

    local skill_names=(
        "padrao-e-limites"
        "quebra-de-tarefas"
        "implementacao-incremental"
        "desenvolvimento-guiado-por-testes"
        "depuracao-e-causa-raiz"
        "revisao-de-codigo"
        "simplificacao-de-codigo"
        "seguranca-e-blindagem"
        "documentacao-e-decisoes"
        "fluxo-git-e-versoes"
        "engenharia-de-design"
        "animacao-e-movimento"
        "coreografia-de-interface"
        "gestos-e-interrupcoes"
        "estabilidade-de-layout"
        "teste-de-casos-extremos"
        "mobile-native"
        "apple-design"
        "desempenho-de-animacao"
        "remover-animacoes"
        "oportunidades-de-animacao"
        "prototipacao-ui"
        "aprender-preferencias-ui"
        "escolher-biblioteca-ui"
        "notificacoes-sonner"
        "vocabulario-de-animacao"
        "animacao-expo-rn"
        "swift-moderno"
        "logos-e-favicons"
    )

    mkdir -p "$target_dir/.opencode/command"
    for skill in "${skill_names[@]}"; do
        mkdir -p "$target_dir/.opencode/skills/$skill"
    done
    echo -e "  ${GREEN}✅ Estrutura verificada: .opencode/command e 29 pastas em .opencode/skills${NC}\n"

    mkdir -p "$target_dir/docs"
    create_file_if_missing "$target_dir/AGENTS.md" write_agents_md_template "AGENTS.md"
    create_file_if_missing "$target_dir/docs/memoria-projeto.md" write_project_memory_template "docs/memoria-projeto.md"
    create_file_if_missing "$target_dir/.opencode/command/arquiteto.md" write_command_arquiteto ".opencode/command/arquiteto.md"
    create_file_if_missing "$target_dir/.opencode/command/oraculo.md" write_command_oraculo ".opencode/command/oraculo.md"
    create_file_if_missing "$target_dir/.opencode/command/escolhido.md" write_command_escolhido ".opencode/command/escolhido.md"
    create_file_if_missing "$target_dir/.opencode/command/agente.md" write_command_agente ".opencode/command/agente.md"
    create_file_if_missing "$target_dir/.opencode/command/operador.md" write_command_operador ".opencode/command/operador.md"
    create_file_if_missing "$target_dir/.opencode/command/chaveiro.md" write_command_chaveiro ".opencode/command/chaveiro.md"

    create_file_if_missing "$target_dir/.opencode/skills/padrao-e-limites/SKILL.md" write_skill_padrao_e_limites ".opencode/skills/padrao-e-limites/SKILL.md"
    create_file_if_missing "$target_dir/.opencode/skills/quebra-de-tarefas/SKILL.md" write_skill_quebra_de_tarefas ".opencode/skills/quebra-de-tarefas/SKILL.md"
    create_file_if_missing "$target_dir/.opencode/skills/implementacao-incremental/SKILL.md" write_skill_implementacao_incremental ".opencode/skills/implementacao-incremental/SKILL.md"
    create_file_if_missing "$target_dir/.opencode/skills/desenvolvimento-guiado-por-testes/SKILL.md" write_skill_desenvolvimento_guiado_por_testes ".opencode/skills/desenvolvimento-guiado-por-testes/SKILL.md"
    create_file_if_missing "$target_dir/.opencode/skills/depuracao-e-causa-raiz/SKILL.md" write_skill_depuracao_e_causa_raiz ".opencode/skills/depuracao-e-causa-raiz/SKILL.md"
    create_file_if_missing "$target_dir/.opencode/skills/revisao-de-codigo/SKILL.md" write_skill_revisao_de_codigo ".opencode/skills/revisao-de-codigo/SKILL.md"
    create_file_if_missing "$target_dir/.opencode/skills/simplificacao-de-codigo/SKILL.md" write_skill_simplificacao_de_codigo ".opencode/skills/simplificacao-de-codigo/SKILL.md"
    create_file_if_missing "$target_dir/.opencode/skills/seguranca-e-blindagem/SKILL.md" write_skill_seguranca_e_blindagem ".opencode/skills/seguranca-e-blindagem/SKILL.md"
    create_file_if_missing "$target_dir/.opencode/skills/documentacao-e-decisoes/SKILL.md" write_skill_documentacao_e_decisoes ".opencode/skills/documentacao-e-decisoes/SKILL.md"
    create_file_if_missing "$target_dir/.opencode/skills/fluxo-git-e-versoes/SKILL.md" write_skill_fluxo_git_e_versoes ".opencode/skills/fluxo-git-e-versoes/SKILL.md"
    create_file_if_missing "$target_dir/.opencode/skills/engenharia-de-design/SKILL.md" write_skill_engenharia_de_design ".opencode/skills/engenharia-de-design/SKILL.md"
    create_file_if_missing "$target_dir/.opencode/skills/animacao-e-movimento/SKILL.md" write_skill_animacao_e_movimento ".opencode/skills/animacao-e-movimento/SKILL.md"
    create_file_if_missing "$target_dir/.opencode/skills/coreografia-de-interface/SKILL.md" write_skill_coreografia_de_interface ".opencode/skills/coreografia-de-interface/SKILL.md"
    create_file_if_missing "$target_dir/.opencode/skills/gestos-e-interrupcoes/SKILL.md" write_skill_gestos_e_interrupcoes ".opencode/skills/gestos-e-interrupcoes/SKILL.md"
    create_file_if_missing "$target_dir/.opencode/skills/estabilidade-de-layout/SKILL.md" write_skill_estabilidade_de_layout ".opencode/skills/estabilidade-de-layout/SKILL.md"
    create_file_if_missing "$target_dir/.opencode/skills/teste-de-casos-extremos/SKILL.md" write_skill_teste_de_casos_extremos ".opencode/skills/teste-de-casos-extremos/SKILL.md"
    create_file_if_missing "$target_dir/.opencode/skills/mobile-native/SKILL.md" write_skill_mobile_native ".opencode/skills/mobile-native/SKILL.md"
    create_file_if_missing "$target_dir/.opencode/skills/apple-design/SKILL.md" write_skill_apple_design ".opencode/skills/apple-design/SKILL.md"
    create_file_if_missing "$target_dir/.opencode/skills/desempenho-de-animacao/SKILL.md" write_skill_desempenho_de_animacao ".opencode/skills/desempenho-de-animacao/SKILL.md"
    create_file_if_missing "$target_dir/.opencode/skills/remover-animacoes/SKILL.md" write_skill_remover_animacoes ".opencode/skills/remover-animacoes/SKILL.md"
    create_file_if_missing "$target_dir/.opencode/skills/oportunidades-de-animacao/SKILL.md" write_skill_oportunidades_de_animacao ".opencode/skills/oportunidades-de-animacao/SKILL.md"
    create_file_if_missing "$target_dir/.opencode/skills/prototipacao-ui/SKILL.md" write_skill_prototipacao_ui ".opencode/skills/prototipacao-ui/SKILL.md"
    create_file_if_missing "$target_dir/.opencode/skills/aprender-preferencias-ui/SKILL.md" write_skill_aprender_preferencias_ui ".opencode/skills/aprender-preferencias-ui/SKILL.md"
    create_file_if_missing "$target_dir/.opencode/skills/escolher-biblioteca-ui/SKILL.md" write_skill_escolher_biblioteca_ui ".opencode/skills/escolher-biblioteca-ui/SKILL.md"
    create_file_if_missing "$target_dir/.opencode/skills/notificacoes-sonner/SKILL.md" write_skill_notificacoes_sonner ".opencode/skills/notificacoes-sonner/SKILL.md"
    create_file_if_missing "$target_dir/.opencode/skills/vocabulario-de-animacao/SKILL.md" write_skill_vocabulario_de_animacao ".opencode/skills/vocabulario-de-animacao/SKILL.md"
    create_file_if_missing "$target_dir/.opencode/skills/animacao-expo-rn/SKILL.md" write_skill_animacao_expo_rn ".opencode/skills/animacao-expo-rn/SKILL.md"
    create_file_if_missing "$target_dir/.opencode/skills/swift-moderno/SKILL.md" write_skill_swift_moderno ".opencode/skills/swift-moderno/SKILL.md"
    create_file_if_missing "$target_dir/.opencode/skills/logos-e-favicons/SKILL.md" write_skill_logos_e_favicons ".opencode/skills/logos-e-favicons/SKILL.md"

    echo ""
    ensure_agents_gitignore "$target_dir"

    echo -e "\n  ${GREEN}----------------------------------------------------------${NC}"
    echo -e "  ${GREEN}🎉 Estrutura Agents / OpenCode concluída com segurança!${NC}"
    pause
}

run_project_memory_cli() {
    local target_dir="${1:-$PWD}"
    local mem_file="$target_dir/docs/memoria-projeto.md"

    mkdir -p "$target_dir/docs"
    create_file_if_missing "$mem_file" write_project_memory_template "docs/memoria-projeto.md"

    while true; do
        clear_screen
        echo -e "  ${GREEN}┌──────────────────────────────────────────────────────────┐${NC}"
        echo -e "  ${GREEN}│              🧠 DEVLAB • MEMÓRIA DO PROJETO              │${NC}"
        echo -e "  ${GREEN}└──────────────────────────────────────────────────────────┘${NC}"
        echo -e "  ${BLUE}📂 Projeto:${NC} ${YELLOW}$(basename "$target_dir")${NC}"
        echo -e "  ${BLUE}📄 Arquivo:${NC} docs/memoria-projeto.md"
        echo -e "  ${GREEN}----------------------------------------------------------${NC}"
        echo -e "\n  ${YELLOW}Selecione uma ação:${NC}"
        echo -e "    1) 📖 Visualizar critérios registrados"
        echo -e "    2) ➕ Registrar novo critério aprovado/ajustado"
        echo -e "\n    0) 👋 Voltar ao menu principal"
        echo -e "  ${GREEN}----------------------------------------------------------${NC}"
        read -rp "  👉 Escolha: " MEM_OPT

        case $MEM_OPT in
            1)
                clear_screen
                echo -e "  ${GREEN}┌──────────────────────────────────────────────────────────┐${NC}"
                echo -e "  ${GREEN}│           📖 CRITÉRIOS EM docs/memoria-projeto.md        │${NC}"
                echo -e "  ${GREEN}└──────────────────────────────────────────────────────────┘${NC}\n"
                cat "$mem_file"
                echo -e "\n  ${GREEN}----------------------------------------------------------${NC}"
                pause
                ;;
            2)
                clear_screen
                echo -e "  ${YELLOW}➕ REGISTRAR CRITÉRIO NA MEMÓRIA DO PROJETO${NC}"
                echo -e "  ${GREEN}----------------------------------------------------------${NC}"
                echo -e "    1) Identidade Visual, UI/UX e Movimento"
                echo -e "    2) Arquitetura, Stack e Convenções Técnicas"
                echo -e "    3) Fluxo de Trabalho e Restrições Específicas"
                read -rp "  👉 Categoria [1]: " CAT_OPT
                CAT_OPT=${CAT_OPT:-1}

                local SECTION_HEADER
                case "$CAT_OPT" in
                    2) SECTION_HEADER="## 2. Arquitetura, Stack e Convenções Técnicas" ;;
                    3) SECTION_HEADER="## 3. Fluxo de Trabalho e Restrições Específicas" ;;
                    *) SECTION_HEADER="## 1. Identidade Visual, UI/UX e Movimento" ;;
                esac

                read -rp "  📌 Critério/regra aprovada: " RULE_TEXT
                read -rp "  💡 Motivo (por quê): " WHY_TEXT

                RULE_CLEAN=$(echo "$RULE_TEXT" | xargs)
                WHY_CLEAN=$(echo "$WHY_TEXT" | xargs)

                if [[ -z "$RULE_CLEAN" ]]; then
                    echo -e "\n  ${RED}❌ O critério não pode ser vazio.${NC}"
                else
                    [[ -z "$WHY_CLEAN" ]] && WHY_CLEAN="Definido pelo usuário no projeto"
                    local TODAY
                    TODAY=$(date +'%Y-%m-%d')
                    local ENTRY="- [$TODAY] **Regra:** $RULE_CLEAN | **Motivo:** $WHY_CLEAN"

                    local TMP_MEM
                    TMP_MEM=$(mktemp)
                    if DEVLAB_HEADER="$SECTION_HEADER" DEVLAB_ENTRY="$ENTRY" awk '
                        { print }
                        $0 == ENVIRON["DEVLAB_HEADER"] { print ENVIRON["DEVLAB_ENTRY"] }
                    ' "$mem_file" > "$TMP_MEM" && mv "$TMP_MEM" "$mem_file"; then
                        echo -e "\n  ${GREEN}✅ Critério registrado em docs/memoria-projeto.md!${NC}"
                    else
                        rm -f "$TMP_MEM"
                        echo -e "\n  ${RED}❌ Falha ao atualizar docs/memoria-projeto.md.${NC}"
                    fi
                fi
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

run_project_errors_log_cli() {
    local target_dir="${1:-$PWD}"
    local err_file="$target_dir/docs/erros.md"

    mkdir -p "$target_dir/docs"
    create_file_if_missing "$err_file" write_errors_template "docs/erros.md"

    while true; do
        clear_screen
        echo -e "  ${GREEN}┌──────────────────────────────────────────────────────────┐${NC}"
        echo -e "  ${GREEN}│              🧯 DEVLAB • REGISTRO DE ERROS               │${NC}"
        echo -e "  ${GREEN}└──────────────────────────────────────────────────────────┘${NC}"
        echo -e "  ${BLUE}📂 Projeto:${NC} ${YELLOW}$(basename "$target_dir")${NC}"
        echo -e "  ${BLUE}📄 Arquivo:${NC} docs/erros.md"
        echo -e "  ${GREEN}----------------------------------------------------------${NC}"
        echo -e "\n  ${YELLOW}Selecione uma ação:${NC}"
        echo -e "    1) 📖 Visualizar erros registrados"
        echo -e "    2) ➕ Registrar novo erro reproduzido"
        echo -e "\n    0) 👋 Voltar ao menu principal"
        echo -e "  ${GREEN}----------------------------------------------------------${NC}"
        read -rp "  👉 Escolha: " ERR_OPT

        case $ERR_OPT in
            1)
                clear_screen
                echo -e "  ${GREEN}┌──────────────────────────────────────────────────────────┐${NC}"
                echo -e "  ${GREEN}│              📖 ENTRADAS EM docs/erros.md                │${NC}"
                echo -e "  ${GREEN}└──────────────────────────────────────────────────────────┘${NC}\n"
                cat "$err_file"
                echo -e "\n  ${GREEN}----------------------------------------------------------${NC}"
                pause
                ;;
            2)
                clear_screen
                echo -e "  ${YELLOW}➕ REGISTRAR ERRO EM docs/erros.md${NC}"
                echo -e "  ${GREEN}----------------------------------------------------------${NC}"
                read -rp "  🚨 Erro / sintoma: " ERR_TEXT
                read -rp "  🔎 Causa raiz: " CAUSE_TEXT
                read -rp "  🛠️  Correção aplicada: " FIX_TEXT
                read -rp "  ✅ Verificação (comando / exit code): " VERIFY_TEXT

                ERR_CLEAN=$(echo "$ERR_TEXT" | xargs)
                CAUSE_CLEAN=$(echo "$CAUSE_TEXT" | xargs)
                FIX_CLEAN=$(echo "$FIX_TEXT" | xargs)
                VERIFY_CLEAN=$(echo "$VERIFY_TEXT" | xargs)

                if [[ -z "$ERR_CLEAN" || -z "$CAUSE_CLEAN" || -z "$FIX_CLEAN" ]]; then
                    echo -e "\n  ${RED}❌ Erro, causa raiz e correção são obrigatórios.${NC}"
                else
                    [[ -z "$VERIFY_CLEAN" ]] && VERIFY_CLEAN="Pendente de execução real"
                    local TODAY
                    TODAY=$(date +'%Y-%m-%d')
                    local ENTRY="- [$TODAY] **Erro:** $ERR_CLEAN | **Causa raiz:** $CAUSE_CLEAN | **Correção:** $FIX_CLEAN | **Verificação:** $VERIFY_CLEAN"

                    local TMP_ERR
                    TMP_ERR=$(mktemp)
                    DEVLAB_HEADER="## Entradas" DEVLAB_ENTRY="$ENTRY" awk '
                        { print }
                        $0 == ENVIRON["DEVLAB_HEADER"] { print ENVIRON["DEVLAB_ENTRY"] }
                    ' "$err_file" > "$TMP_ERR" && mv "$TMP_ERR" "$err_file"

                    echo -e "\n  ${GREEN}✅ Erro registrado em docs/erros.md!${NC}"
                fi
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

run_project_wins_log_cli() {
    local target_dir="${1:-$PWD}"
    local win_file="$target_dir/docs/acertos.md"

    mkdir -p "$target_dir/docs"
    create_file_if_missing "$win_file" write_wins_template "docs/acertos.md"

    while true; do
        clear_screen
        echo -e "  ${GREEN}┌──────────────────────────────────────────────────────────┐${NC}"
        echo -e "  ${GREEN}│              🏆 DEVLAB • REGISTRO DE ACERTOS              │${NC}"
        echo -e "  ${GREEN}└──────────────────────────────────────────────────────────┘${NC}"
        echo -e "  ${BLUE}📂 Projeto:${NC} ${YELLOW}$(basename "$target_dir")${NC}"
        echo -e "  ${BLUE}📄 Arquivo:${NC} docs/acertos.md"
        echo -e "  ${GREEN}----------------------------------------------------------${NC}"
        echo -e "\n  ${YELLOW}Selecione uma ação:${NC}"
        echo -e "    1) 📖 Visualizar acertos registrados"
        echo -e "    2) ➕ Registrar novo acerto validado"
        echo -e "\n    0) 👋 Voltar ao menu principal"
        echo -e "  ${GREEN}----------------------------------------------------------${NC}"
        read -rp "  👉 Escolha: " WIN_OPT

        case $WIN_OPT in
            1)
                clear_screen
                echo -e "  ${GREEN}┌──────────────────────────────────────────────────────────┐${NC}"
                echo -e "  ${GREEN}│              📖 ENTRADAS EM docs/acertos.md              │${NC}"
                echo -e "  ${GREEN}└──────────────────────────────────────────────────────────┘${NC}\n"
                cat "$win_file"
                echo -e "\n  ${GREEN}----------------------------------------------------------${NC}"
                pause
                ;;
            2)
                clear_screen
                echo -e "  ${YELLOW}➕ REGISTRAR ACERTO EM docs/acertos.md${NC}"
                echo -e "  ${GREEN}----------------------------------------------------------${NC}"
                read -rp "  🏆 Solução / padrão validado: " WIN_TEXT
                read -rp "  🧩 Stack / contexto: " CTX_TEXT
                read -rp "  📊 Impacto / evidência real: " IMPACT_TEXT

                WIN_CLEAN=$(echo "$WIN_TEXT" | xargs)
                CTX_CLEAN=$(echo "$CTX_TEXT" | xargs)
                IMPACT_CLEAN=$(echo "$IMPACT_TEXT" | xargs)

                if [[ -z "$WIN_CLEAN" ]]; then
                    echo -e "\n  ${RED}❌ O acerto não pode ser vazio.${NC}"
                else
                    [[ -z "$CTX_CLEAN" ]] && CTX_CLEAN="Geral"
                    [[ -z "$IMPACT_CLEAN" ]] && IMPACT_CLEAN="Validado em execução real"
                    local TODAY
                    TODAY=$(date +'%Y-%m-%d')
                    local ENTRY="- [$TODAY] **Acerto:** $WIN_CLEAN | **Stack/Contexto:** $CTX_CLEAN | **Impacto/Evidência:** $IMPACT_CLEAN"

                    local TMP_WIN
                    TMP_WIN=$(mktemp)
                    DEVLAB_HEADER="## Entradas" DEVLAB_ENTRY="$ENTRY" awk '
                        { print }
                        $0 == ENVIRON["DEVLAB_HEADER"] { print ENVIRON["DEVLAB_ENTRY"] }
                    ' "$win_file" > "$TMP_WIN" && mv "$TMP_WIN" "$win_file"

                    echo -e "\n  ${GREEN}✅ Acerto registrado em docs/acertos.md!${NC}"
                fi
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

select_project_from_base_dir() {
    SELECTED_PROJECT_PATH=""

    if [[ ! -d "$BASE_DIR" ]]; then
        echo -e "  ${RED}❌ Diretório $BASE_DIR não encontrado.${NC}"
        pause
        return 1
    fi

    echo -e "\n  ${YELLOW}Projetos disponíveis em $BASE_DIR:${NC}"
    mapfile -t PROJECTS < <(find "$BASE_DIR" -mindepth 1 -maxdepth 1 -type d | sort)

    if [[ ${#PROJECTS[@]} -eq 0 ]]; then
        echo -e "  ${RED}❌ Nenhum projeto encontrado em $BASE_DIR/.${NC}"
        pause
        return 1
    fi

    for idx in "${!PROJECTS[@]}"; do
        echo -e "    $((idx + 1))) $(basename "${PROJECTS[$idx]}")"
    done

    read -rp "  👉 Escolha o número do projeto: " P_IDX
    if [[ "$P_IDX" =~ ^[0-9]+$ ]] && [ "$P_IDX" -ge 1 ] && [ "$P_IDX" -le "${#PROJECTS[@]}" ]; then
        SELECTED_PROJECT_PATH="${PROJECTS[$((P_IDX - 1))]}"
        return 0
    else
        echo -e "  ${RED}❌ Seleção inválida.${NC}"
        pause
        return 1
    fi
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
        echo -e "\n  0) 👋 Voltar ao menu principal"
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
# CONTEXTO & GIT MANAGER
# =========================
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
                    echo -e "    3) 🛠️  Manutenção          4) ♻️  Refatorado"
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

        cat <<'EOF' > devlab_git_manager.sh
#!/bin/bash
# ==============================================================================
# Project: devlab_git_manager
# Stack:   Bash
# Version: 1.0.66
# Author:  César Godinho (CSRG42)
# License: MIT License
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

EOF
        chmod +x devlab_git_manager.sh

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
        git add -A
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
        echo -e "    🛠️  GIT MGR: ${NC}$PROJECT_PATH/devlab_git_manager.sh"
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
# MENU PRINCIPAL DO SETUP DEVLAB
# =========================
while true; do
    cd "$ROOT_DIR" || exit 1
    clear_screen

    echo -e "  ${GREEN}┌─────────────────────────────────────────────────────────┐${NC}"
    echo -e "  ${GREEN}│                     ⚙️  SETUP DEVLAB                     │${NC}"
    echo -e "  ${GREEN}└─────────────────────────────────────────────────────────┘${NC}"
    echo -e "\n  ${YELLOW}Selecione o módulo:${NC}"
    echo -e "    1) 🚀 Novo projeto com DevLab Engine"
    echo -e "    2) 📂 Adicionar e Gerenciar o Git no diretório atual"
    echo -e "    3) 🗂️  Git Manager em projeto ($BASE_DIR/)"
    echo -e "    4) 🐙 GitHub Manager (conta e repositórios GH)"
    echo -e "    5) 🤖 Adicionar Agents em projeto ($BASE_DIR/)"
    echo -e "    6) 🧠 Memória do Projeto (Critérios em $BASE_DIR/)"
    echo -e "    7) 🏆 Memória do Projeto (Acertos em $BASE_DIR/)"
    echo -e "    8) 🧯 Memória do Projeto (Erros em $BASE_DIR/)"
    echo -e "    0) 👋 Sair"
    echo -e "  ${GREEN}----------------------------------------------------------${NC}"
    read -rp "  👉 Escolha: " MAIN_OPT

    case $MAIN_OPT in
        1)
            run_project_engine
            ;;
        2)
            run_git_manager
            ;;
        3)
            if select_project_from_base_dir; then
                cd "$SELECTED_PROJECT_PATH" || exit 1
                run_git_manager
            fi
            ;;
        4)
            run_github_manager
            ;;
        5)
            if select_project_from_base_dir; then
                cd "$SELECTED_PROJECT_PATH" || exit 1
                run_agents_setup "$PWD"
            fi
            ;;
        6)
            if select_project_from_base_dir; then
                cd "$SELECTED_PROJECT_PATH" || exit 1
                run_project_memory_cli "$PWD"
            fi
            ;;
        7)
            if select_project_from_base_dir; then
                cd "$SELECTED_PROJECT_PATH" || exit 1
                run_project_wins_log_cli "$PWD"
            fi
            ;;
        8)
            if select_project_from_base_dir; then
                cd "$SELECTED_PROJECT_PATH" || exit 1
                run_project_errors_log_cli "$PWD"
            fi
            ;;
        0)
            clear_screen
            echo -e "  ${YELLOW}┌──────────────────────────────────────────────────────────┐${NC}"
            echo -e "  ${YELLOW}│              👋 Saindo do Setup DevLab. Até mais!        │${NC}"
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