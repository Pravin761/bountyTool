#!/bin/bash

# ═══════════════════════════════════════════════════════════════════
#  Bug Bounty Recon Script - Configuration File
# ═══════════════════════════════════════════════════════════════════
# 
# Copy this file to config.sh and fill in your API keys:
# cp config.example.sh config.sh
# 
# Then source it before running the script:
# source config.sh && ./bug-bounty-recon.sh example.com
#

# ═══════════════════════════════════════════════════════════════════
#  API Keys (Optional but Recommended)
# ═══════════════════════════════════════════════════════════════════

# Shodan API Key
# Get from: https://account.shodan.io/
# Used for: Service enumeration, vulnerable version detection
export SHODAN_API_KEY=""

# GitHub Personal Access Token
# Get from: https://github.com/settings/tokens
# Permissions needed: public_repo, read:org
# Used for: Secret scanning, code search
export GITHUB_TOKEN=""

# Telegram Bot Token (for real-time alerts)
# Get from: @BotFather on Telegram
# Used for: Critical finding notifications
export TELEGRAM_BOT_TOKEN=""
export TELEGRAM_CHAT_ID=""

# Interactsh Server (for OOB SSRF detection)
# Get from: https://app.interactsh.com or run your own
# Used for: SSRF verification with out-of-band callbacks
export INTERACTSH_URL=""

# ═══════════════════════════════════════════════════════════════════
#  Scan Configuration
# ═══════════════════════════════════════════════════════════════════

# Number of threads (default: 100)
# Lower for slower/protected targets, higher for faster scans
export THREADS=100

# Minimum rate limit (requests per second)
# Script will slow down to this if rate limited
export MIN_RATE=10

# Maximum rate limit
export MAX_RATE=150

# ═══════════════════════════════════════════════════════════════════
#  Scope Configuration
# ═══════════════════════════════════════════════════════════════════

# Scope file (optional)
# List of in-scope domains/subdomains
# Example:
#   echo "example.com" > scope.txt
#   echo "*.example.com" >> scope.txt
export SCOPE_FILE="scope.txt"

# ═══════════════════════════════════════════════════════════════════
#  Proxy Configuration (Optional)
# ═══════════════════════════════════════════════════════════════════

# Proxy list file
# Format: socks5://user:pass@ip:port
# One proxy per line
export PROXY_LIST="proxies.txt"

# Use Tor for anonymity (yes/no)
export USE_TOR="no"

# ═══════════════════════════════════════════════════════════════════
#  Advanced Options
# ═══════════════════════════════════════════════════════════════════

# Confidence threshold for reporting (1-10)
# Only findings with score >= this will be in high_confidence_findings.txt
# Recommended: 8 (lower = more findings but more false positives)
export CONFIDENCE_THRESHOLD=8

# Enable/disable specific modules
export ENABLE_SUBDOMAIN_TAKEOVER=true
export ENABLE_GRAPHQL_TESTING=true
export ENABLE_SOURCEMAP_EXTRACTION=true
export ENABLE_VHOST_FUZZING=true
export ENABLE_PERMUTATION=true

# Nuclei template tags to include
# Comma-separated list
export NUCLEI_TAGS="cve,oast,rce,sqli,xss,ssrf,lfi,takeover,kev"

# Nuclei severity levels
export NUCLEI_SEVERITY="critical,high,medium"

# ═══════════════════════════════════════════════════════════════════
#  Notification Settings
# ═══════════════════════════════════════════════════════════════════

# Send Telegram alert for findings with score >= this
export TELEGRAM_ALERT_THRESHOLD=9

# Send alert for specific vulnerability types (comma-separated)
export TELEGRAM_ALERT_TYPES="TAKEOVER,SQLI,RCE,SSRF"

# ═══════════════════════════════════════════════════════════════════
#  Wordlists & Resources
# ═══════════════════════════════════════════════════════════════════

# Custom wordlist paths (optional)
export SUBDOMAIN_WORDLIST=""
export DIRECTORY_WORDLIST=""
export PARAMETER_WORDLIST=""

# DNS resolvers file
export RESOLVERS_FILE="resolvers.txt"

# ═══════════════════════════════════════════════════════════════════
#  Output Configuration
# ═══════════════════════════════════════════════════════════════════

# Output directory prefix
export OUTPUT_PREFIX="recon"

# Keep intermediate files (yes/no)
# If no, only final reports will be kept
export KEEP_INTERMEDIATE=yes

# Generate HTML report (yes/no)
export GENERATE_HTML=yes

# Generate screenshots (yes/no)
# Requires: gowitness or aquatone
export GENERATE_SCREENSHOTS=no

# ═══════════════════════════════════════════════════════════════════
#  Example Usage
# ═══════════════════════════════════════════════════════════════════
#
# 1. Basic scan:
#    source config.sh && ./bug-bounty-recon.sh example.com
#
# 2. Quick scan:
#    source config.sh && ./bug-bounty-recon.sh example.com --quick
#
# 3. Custom threads:
#    source config.sh && ./bug-bounty-recon.sh example.com --threads 200
#
# 4. With custom output:
#    source config.sh && ./bug-bounty-recon.sh example.com --output my_scan
#
# ═══════════════════════════════════════════════════════════════════

echo "[+] Configuration loaded successfully!"
echo "[+] Shodan API: $([ -n "$SHODAN_API_KEY" ] && echo "Configured" || echo "Not set")"
echo "[+] GitHub Token: $([ -n "$GITHUB_TOKEN" ] && echo "Configured" || echo "Not set")"
echo "[+] Telegram Bot: $([ -n "$TELEGRAM_BOT_TOKEN" ] && echo "Configured" || echo "Not set")"
echo "[+] Threads: $THREADS"
echo "[+] Confidence Threshold: $CONFIDENCE_THRESHOLD"
