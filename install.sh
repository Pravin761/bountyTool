#!/bin/bash

# ═══════════════════════════════════════════════════════════════════
#  Bug Bounty Recon Script - Installer
# ═══════════════════════════════════════════════════════════════════

set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

print_banner() {
    echo -e "${CYAN}"
    cat << "EOF"
    ╔═══════════════════════════════════════════════════════════╗
    ║                                                           ║
    ║     ██████╗ ██╗   ██╗ ██████╗     ██████╗  ██████╗      ║
    ║     ██╔══██╗██║   ██║██╔════╝     ██╔══██╗██╔═══██╗     ║
    ║     ██████╔╝██║   ██║██║  ███╗    ██████╔╝██║   ██║     ║
    ║     ██╔══██╗██║   ██║██║   ██║    ██╔══██╗██║   ██║     ║
    ║     ██████╔╝╚██████╔╝╚██████╔╝    ██████╔╝╚██████╔╝     ║
    ║     ╚═════╝  ╚═════╝  ╚═════╝     ╚═════╝  ╚═════╝      ║
    ║                                                           ║
    ║                    INSTALLER v2.0                         ║
    ╚═══════════════════════════════════════════════════════════╝
EOF
    echo -e "${NC}"
}

print_status() {
    echo -e "${GREEN}[✓]${NC} $1"
}

print_error() {
    echo -e "${RED}[✗]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[!]${NC} $1"
}

print_info() {
    echo -e "${CYAN}[ℹ]${NC} $1"
}

check_root() {
    if [ "$EUID" -eq 0 ]; then
        print_error "Please don't run as root!"
        exit 1
    fi
}

check_os() {
    print_info "Checking operating system..."
    
    if [[ "$OSTYPE" == "linux-gnu"* ]]; then
        print_status "Linux detected"
        OS="linux"
    elif [[ "$OSTYPE" == "darwin"* ]]; then
        print_status "macOS detected"
        OS="macos"
    else
        print_error "Unsupported OS: $OSTYPE"
        exit 1
    fi
}

install_go() {
    if command -v go &> /dev/null; then
        GO_VERSION=$(go version | awk '{print $3}')
        print_status "Go already installed: $GO_VERSION"
        return
    fi
    
    print_info "Installing Go..."
    
    if [ "$OS" = "linux" ]; then
        GO_URL="https://go.dev/dl/go1.21.5.linux-amd64.tar.gz"
        wget -q "$GO_URL" -O /tmp/go.tar.gz
        sudo tar -C /usr/local -xzf /tmp/go.tar.gz
        rm /tmp/go.tar.gz
    elif [ "$OS" = "macos" ]; then
        if command -v brew &> /dev/null; then
            brew install go
        else
            print_error "Homebrew not found. Install from: https://brew.sh"
            exit 1
        fi
    fi
    
    # Setup Go paths
    echo 'export PATH=$PATH:/usr/local/go/bin' >> ~/.bashrc
    echo 'export PATH=$PATH:$HOME/go/bin' >> ~/.bashrc
    echo 'export GOPATH=$HOME/go' >> ~/.bashrc
    
    export PATH=$PATH:/usr/local/go/bin
    export PATH=$PATH:$HOME/go/bin
    export GOPATH=$HOME/go
    
    print_status "Go installed successfully!"
}

install_python_deps() {
    print_info "Checking Python dependencies..."
    
    if ! command -v python3 &> /dev/null; then
        print_error "Python3 not found. Please install Python 3.8+"
        exit 1
    fi
    
    # Install pip if not present
    if ! command -v pip3 &> /dev/null; then
        print_info "Installing pip..."
        curl -s https://bootstrap.pypa.io/get-pip.py | python3
    fi
    
    # Install required Python packages
    print_info "Installing Python packages..."
    pip3 install --quiet --upgrade requests aiohttp mmh3 2>/dev/null || true
    
    print_status "Python dependencies installed"
}

install_go_tools() {
    print_info "Installing Go-based security tools..."
    
    declare -a tools=(
        "github.com/projectdiscovery/subfinder/v2/cmd/subfinder"
        "github.com/projectdiscovery/shuffledns/cmd/shuffledns"
        "github.com/projectdiscovery/dnsx/cmd/dnsx"
        "github.com/d3mondev/puredns/v2"
        "github.com/projectdiscovery/naabu/v2/cmd/naabu"
        "github.com/projectdiscovery/httpx/cmd/httpx"
        "github.com/projectdiscovery/katana/cmd/katana"
        "github.com/projectdiscovery/nuclei/v3/cmd/nuclei"
        "github.com/lc/gau/v2/cmd/gau"
        "github.com/tomnomnom/waybackurls"
        "github.com/tomnomnom/anew"
        "github.com/tomnomnom/qsreplace"
        "github.com/hahwul/dalfox/v2"
        "github.com/s0md3v/uro"
        "github.com/hakluke/hakrawler"
        "github.com/tomnomnom/gf"
        "github.com/tomnomnom/unfurl"
        "github.com/ProjectAnte/dnsgen"
        "github.com/projectdiscovery/alterx/cmd/alterx"
        "github.com/projectdiscovery/interactsh/cmd/interactsh-client"
        "github.com/haccer/subjack"
        "github.com/sensepost/gowitness"
        "github.com/ffuf/ffuf/v2"
    )
    
    local total=${#tools[@]}
    local current=0
    
    for tool in "${tools[@]}"; do
        ((current++))
        tool_name=$(basename "$tool")
        echo -ne "\r[${current}/${total}] Installing ${tool_name}..."
        go install "${tool}@latest" 2>/dev/null || true
    done
    
    echo ""
    print_status "Go tools installed!"
}

download_wordlists() {
    print_info "Downloading wordlists..."
    
    mkdir -p ~/bug-bounty-wordlists
    cd ~/bug-bounty-wordlists
    
    # DNS resolvers
    if [ ! -f "resolvers.txt" ]; then
        curl -s https://raw.githubusercontent.com/trickest/resolvers/main/resolvers.txt -o resolvers.txt
        print_status "DNS resolvers downloaded"
    fi
    
    # Subdomain wordlist
    if [ ! -f "n0kovo_subdomains_huge.txt" ]; then
        curl -s https://raw.githubusercontent.com/n0kovo/n0kovo_subdomains/main/n0kovo_subdomains_huge.txt -o n0kovo_subdomains_huge.txt
        print_status "Subdomain wordlist downloaded"
    fi
    
    # SecLists (optional, large download)
    if [ ! -d "SecLists" ]; then
        print_info "Downloading SecLists (this may take a while)..."
        git clone --quiet --depth 1 https://github.com/danielmiessler/SecLists.git 2>/dev/null || true
        print_status "SecLists downloaded"
    fi
    
    cd - > /dev/null
}

update_nuclei_templates() {
    print_info "Updating Nuclei templates..."
    nuclei -update-templates -silent 2>/dev/null || true
    print_status "Nuclei templates updated"
}

setup_script() {
    print_info "Setting up script..."
    
    # Make script executable
    chmod +x bug-bounty-recon.sh
    
    # Create symlink for easy access
    if [ -w "/usr/local/bin" ]; then
        sudo ln -sf "$(pwd)/bug-bounty-recon.sh" /usr/local/bin/bbrecon 2>/dev/null || true
        print_status "Symlink created: bbrecon"
    fi
    
    # Create config from example
    if [ ! -f "config.sh" ] && [ -f "config.example.sh" ]; then
        cp config.example.sh config.sh
        print_status "Config file created: config.sh"
        print_warning "Edit config.sh to add your API keys!"
    fi
}

verify_installation() {
    print_info "Verifying installation..."
    
    local required_tools=(
        "subfinder"
        "httpx"
        "nuclei"
        "dnsx"
        "naabu"
        "katana"
        "gau"
        "waybackurls"
        "anew"
        "qsreplace"
    )
    
    local missing=0
    
    for tool in "${required_tools[@]}"; do
        if command -v "$tool" &> /dev/null; then
            echo -e "${GREEN}✓${NC} $tool"
        else
            echo -e "${RED}✗${NC} $tool"
            ((missing++))
        fi
    done
    
    if [ $missing -eq 0 ]; then
        print_status "All required tools installed!"
        return 0
    else
        print_warning "$missing tools missing. Run install again or install manually."
        return 1
    fi
}

print_next_steps() {
    echo ""
    echo -e "${CYAN}╔════════════════════════════════════════════════════════╗${NC}"
    echo -e "${CYAN}║              Installation Complete!                    ║${NC}"
    echo -e "${CYAN}╚════════════════════════════════════════════════════════╝${NC}"
    echo ""
    echo -e "${GREEN}Next Steps:${NC}"
    echo ""
    echo "1. Reload your shell:"
    echo -e "   ${YELLOW}source ~/.bashrc${NC}"
    echo ""
    echo "2. (Optional) Add API keys:"
    echo -e "   ${YELLOW}nano config.sh${NC}"
    echo ""
    echo "3. Run your first scan:"
    echo -e "   ${YELLOW}./bug-bounty-recon.sh example.com${NC}"
    echo ""
    echo "4. Or use the symlink:"
    echo -e "   ${YELLOW}bbrecon example.com${NC}"
    echo ""
    echo -e "${CYAN}Documentation:${NC}"
    echo "  - Quick Start: QUICKSTART.md"
    echo "  - Full Guide: README.md"
    echo "  - Config: config.example.sh"
    echo ""
    echo -e "${GREEN}Happy Hunting! 🎯${NC}"
    echo ""
}

main() {
    print_banner
    
    check_root
    check_os
    
    echo ""
    print_info "Starting installation..."
    echo ""
    
    install_go
    install_python_deps
    install_go_tools
    download_wordlists
    update_nuclei_templates
    setup_script
    
    echo ""
    verify_installation
    
    print_next_steps
}

main
