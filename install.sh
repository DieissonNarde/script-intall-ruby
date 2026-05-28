#!/bin/bash

# Script completo de instalação e configuração - ASDF, Ruby 4.0.1 e Rails 8
# Para Ubuntu 20.04/22.04/24.04

set -e  # Sai do script em caso de erro

# Cores para output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # Sem cor

# Arquivo de log
LOG_FILE="$HOME/rails_installation.log"
RUBY_VERSION="${RUBY_VERSION:-4.0.1}"
ASDF_VERSION="${ASDF_VERSION:-v0.14.0}"
RAILS_VERSION="${RAILS_VERSION:-8.0.0}"

# Função para log
log() {
    echo -e "$1" | tee -a "$LOG_FILE"
}

# Função para verificar erros
check_error() {
    if [ $? -ne 0 ]; then
        log "${RED}❌ Erro: $1${NC}"
        exit 1
    fi
}

# Banner de início
log "${BLUE}╔════════════════════════════════════════════════════════╗${NC}"
log "${BLUE}║     Instalação ASDF + Ruby + Rails - Ubuntu           ║${NC}"
log "${BLUE}╚════════════════════════════════════════════════════════╝${NC}"
log ""

# Detectar shell do usuário
detect_shell() {
    CURRENT_SHELL=$(basename "$SHELL")
    if [ "$CURRENT_SHELL" = "zsh" ]; then
        SHELL_CONFIG="$HOME/.zshrc"
    elif [ "$CURRENT_SHELL" = "bash" ]; then
        SHELL_CONFIG="$HOME/.bashrc"
    else
        SHELL_CONFIG="$HOME/.bashrc"
        CURRENT_SHELL="bash"
    fi
    log "${GREEN}✅ Shell detectado: $CURRENT_SHELL${NC}"
    log "${GREEN}✅ Arquivo de configuração: $SHELL_CONFIG${NC}"
}

# 1. Instalar dependências do sistema
install_dependencies() {
    log "\n${YELLOW}[1/8] Instalando dependências do sistema...${NC}"

    sudo -v
    check_error "Falha ao validar sudo"

    sudo apt update 2>&1 | tee -a "$LOG_FILE"
    check_error "Falha ao atualizar lista de pacotes"

    sudo apt install -y -qq \
        curl \
        git \
        build-essential \
        libssl-dev \
        libreadline-dev \
        zlib1g-dev \
        libyaml-dev \
        libsqlite3-dev \
        sqlite3 \
        libxml2-dev \
        libxslt1-dev \
        libffi-dev \
        libgdbm-dev \
        libncurses5-dev \
        automake \
        libtool \
        bison \
        libgmp-dev \
        rustc \
        cargo \
        postgresql \
        postgresql-contrib \
        libpq-dev \
        nodejs \
        npm \
        wget \
        ca-certificates 2>&1 | tee -a "$LOG_FILE" > /dev/null
    
    check_error "Falha ao instalar dependências"
    log "${GREEN}✅ Dependências instaladas com sucesso${NC}"
}

# 2. Instalar ASDF
install_asdf() {
    log "\n${YELLOW}[2/8] Instalando ASDF...${NC}"
    
    # Remove ASDF antigo se existir
    if [ -d "$HOME/.asdf" ]; then
        log "${YELLOW}⚠️  ASDF já existe. Fazendo backup...${NC}"
        mv "$HOME/.asdf" "$HOME/.asdf.backup.$(date +%Y%m%d_%H%M%S)"
    fi
    
    # Clona ASDF
    git clone https://github.com/asdf-vm/asdf.git ~/.asdf --branch "$ASDF_VERSION" 2>&1 | tee -a "$LOG_FILE"
    check_error "Falha ao clonar ASDF"
    
    log "${GREEN}✅ ASDF instalado com sucesso${NC}"
}

# 3. Configurar ASDF no shell
configure_asdf_shell() {
    log "\n${YELLOW}[3/8] Configurando ASDF no shell...${NC}"
    
    # Remove configurações antigas do ASDF
    sed -i '/# ASDF Configuration/d' "$SHELL_CONFIG"
    sed -i '/asdf.sh/d' "$SHELL_CONFIG"
    sed -i '/asdf\/bin/d' "$SHELL_CONFIG"
    sed -i '/# ASDF Configuration/,/# End ASDF Configuration/d' "$SHELL_CONFIG"
    
    # Adiciona novas configurações
    cat >> "$SHELL_CONFIG" << 'EOF'

# ASDF Configuration - Gerenciador de versões
export PATH="$HOME/.asdf/bin:$PATH"
. $HOME/.asdf/asdf.sh

# Aliases úteis para Rails
alias rails-serve="rails server"
alias rails-console="rails console"
alias rails-test="rails test"
# End ASDF Configuration
EOF
    
    # Carrega ASDF para uso imediato
    export PATH="$HOME/.asdf/bin:$PATH"
    . $HOME/.asdf/asdf.sh
    
    log "${GREEN}✅ ASDF configurado no $SHELL_CONFIG${NC}"
}

# 4. Adicionar plugin Ruby
add_ruby_plugin() {
    log "\n${YELLOW}[4/8] Adicionando plugin Ruby ao ASDF...${NC}"
    
    # Remove plugin antigo se existir
    asdf plugin-remove ruby 2>/dev/null || true
    
    # Adiciona plugin
    asdf plugin-add ruby https://github.com/asdf-vm/asdf-ruby.git 2>&1 | tee -a "$LOG_FILE"
    check_error "Falha ao adicionar plugin Ruby"
    
    log "${GREEN}✅ Plugin Ruby adicionado${NC}"
}

# 5. Instalar Ruby
install_ruby() {
    log "\n${YELLOW}[5/8] Instalando Ruby...${NC}"
    
    log "${BLUE}Versão solicitada: Ruby $RUBY_VERSION${NC}"

    if ! asdf list-all ruby 2>/dev/null | grep -qx "$RUBY_VERSION"; then
        log "${RED}❌ Ruby $RUBY_VERSION não está disponível no plugin ruby do ASDF.${NC}"
        log "${YELLOW}Atualize o plugin ou confira versões com: asdf list-all ruby | tail${NC}"
        exit 1
    fi
    
    # Instala Ruby
    asdf install ruby "$RUBY_VERSION" 2>&1 | tee -a "$LOG_FILE"
    check_error "Falha ao instalar Ruby $RUBY_VERSION"
    
    asdf global ruby "$RUBY_VERSION"
    check_error "Falha ao definir Ruby global"
    asdf reshim ruby
    
    # Carrega Ruby
    . $HOME/.asdf/asdf.sh
    
    log "${GREEN}✅ Ruby $RUBY_VERSION instalado${NC}"
}

# 6. Instalar Rails
install_rails() {
    log "\n${YELLOW}[6/8] Instalando Rails 8...${NC}"
    
    # Atualiza gems
    gem update --system --no-document 2>&1 | tee -a "$LOG_FILE"
    
    # Instala Rails
    gem install rails -v "$RAILS_VERSION" --no-document 2>&1 | tee -a "$LOG_FILE"
    check_error "Falha ao instalar Rails"
    asdf reshim ruby
    
    log "${GREEN}✅ Rails 8 instalado${NC}"
}

# 7. Criar arquivo .tool-versions
create_tool_versions() {
    log "\n${YELLOW}[7/8] Criando arquivo .tool-versions...${NC}"
    
    cat > "$HOME/.tool-versions" << EOF
ruby $RUBY_VERSION
EOF
    
    # Copia para projeto atual se existir
    if [ -d "$HOME/rails_projects" ]; then
        cp "$HOME/.tool-versions" "$HOME/rails_projects/" 2>/dev/null || true
    fi
    
    log "${GREEN}✅ Arquivo .tool-versions criado${NC}"
}

# 8. Verificar instalações
verify_installations() {
    log "\n${YELLOW}[8/8] Verificando instalações...${NC}"
    
    # Recarrega configurações
    export PATH="$HOME/.asdf/bin:$PATH"
    . $HOME/.asdf/asdf.sh
    
    log "\n${BLUE}════════════════════════════════════════════════════════${NC}"
    log "${GREEN}✅ STATUS DAS INSTALAÇÕES:${NC}"
    log "${BLUE}════════════════════════════════════════════════════════${NC}"
    
    # Versões
    log "\n${YELLOW}ASDF:${NC} $(asdf --version 2>/dev/null || echo '❌ Não encontrado')"
    log "${YELLOW}Ruby:${NC} $(ruby --version 2>/dev/null || echo '❌ Não encontrado')"
    log "${YELLOW}Rails:${NC} $(rails --version 2>/dev/null || echo '❌ Não encontrado')"
    log "${YELLOW}RubyGems:${NC} $(gem --version 2>/dev/null || echo '❌ Não encontrado')"
    log "${YELLOW}Node:${NC} $(node --version 2>/dev/null || echo '❌ Não encontrado')"
    log "${YELLOW}PostgreSQL:${NC} $(psql --version 2>/dev/null | head -1 || echo '❌ Não encontrado')"
    
    log "\n${YELLOW}Caminho do Ruby:${NC} $(which ruby 2>/dev/null || echo '❌')"
    log "${YELLOW}Caminho do Rails:${NC} $(which rails 2>/dev/null || echo '❌')"
}

# Criar projeto de teste
create_test_project() {
    log "\n${YELLOW}Criando projeto de teste...${NC}"
    
    if command -v rails &> /dev/null; then
        mkdir -p "$HOME/rails_projects"
        cd "$HOME/rails_projects"
        
        log "${BLUE}📁 Criando projeto 'test_app' em $HOME/rails_projects/test_app${NC}"
        rails new test_app --skip-bundle 2>&1 | tee -a "$LOG_FILE" > /dev/null
        
        if [ -d "test_app" ]; then
            log "${GREEN}✅ Projeto de teste criado com sucesso${NC}"
            log "${BLUE}📝 Para testar: cd ~/rails_projects/test_app && bundle install && rails server${NC}"
        else
            log "${YELLOW}⚠️  Projeto de teste não foi criado (opcional)${NC}"
        fi
    else
        log "${YELLOW}⚠️  Rails não encontrado, pulando criação do projeto teste${NC}"
    fi
}

# Instruções finais
show_final_instructions() {
    log "\n${BLUE}════════════════════════════════════════════════════════${NC}"
    log "${GREEN}🎉 INSTALAÇÃO CONCLUÍDA COM SUCESSO!${NC}"
    log "${BLUE}════════════════════════════════════════════════════════${NC}"
    
    log "\n${YELLOW}⚠️  IMPORTANTE: Para usar os comandos neste terminal:${NC}"
    log "${GREEN}   source $SHELL_CONFIG${NC}"
    log "${GREEN}   OU${NC}"
    log "${GREEN}   export PATH=\"\$HOME/.asdf/bin:\$PATH\" && . \$HOME/.asdf/asdf.sh${NC}"
    
    log "\n${YELLOW}📌 PRÓXIMOS PASSOS:${NC}"
    log "1. ${GREEN}source $SHELL_CONFIG${NC} # Carregar configurações"
    log "2. ${GREEN}cd ~/rails_projects/test_app${NC} # Ir para projeto teste"
    log "3. ${GREEN}bundle install${NC} # Instalar dependências"
    log "4. ${GREEN}rails server${NC} # Iniciar servidor"
    
    log "\n${YELLOW}💡 COMANDOS ÚTEIS:${NC}"
    log "   • ${GREEN}asdf list${NC} - Listar versões instaladas"
    log "   • ${GREEN}asdf install ruby <versão>${NC} - Instalar nova versão do Ruby"
    log "   • ${GREEN}gem list${NC} - Listar gems instaladas"
    log "   • ${GREEN}rails new meu_app${NC} - Criar novo projeto Rails"
    
    log "\n${YELLOW}📝 LOG DE INSTALAÇÃO:${NC} $LOG_FILE"
    
    log "\n${BLUE}════════════════════════════════════════════════════════${NC}"
}

# Menu principal
main() {
    detect_shell
    install_dependencies
    install_asdf
    configure_asdf_shell
    add_ruby_plugin
    install_ruby
    install_rails
    create_tool_versions
    verify_installations
    create_test_project
    show_final_instructions
    
    # Salva um script de ativação rápida
    cat > "$HOME/ativar_rails.sh" << 'EOF'
#!/bin/bash
# Script para ativar rapidamente o ambiente Rails
export PATH="$HOME/.asdf/bin:$PATH"
. $HOME/.asdf/asdf.sh
echo "✅ Ambiente Rails ativado!"
ruby --version
rails --version
EOF
    
    chmod +x "$HOME/ativar_rails.sh"
    log "\n${GREEN}✅ Script de ativação criado: ~/ativar_rails.sh${NC}"
}

# Executar script
main

# Perguntar se quer ativar agora
log "\n${YELLOW}Deseja ativar o ambiente Rails neste terminal agora? (s/N)${NC}"
read -r resposta
if [[ "$resposta" =~ ^[Ss]$ ]]; then
    export PATH="$HOME/.asdf/bin:$PATH"
    . $HOME/.asdf/asdf.sh
    log "${GREEN}✅ Ambiente ativado! Teste: ruby -v && rails -v${NC}"
else
    log "${BLUE}⚠️  Para ativar depois, execute: source $SHELL_CONFIG${NC}"
fi
