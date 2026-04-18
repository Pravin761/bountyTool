# 🎯 Bug Bounty Recon Tool - Advanced Automation Suite

<div align="center">

![Version](https://img.shields.io/badge/version-2.0-blue.svg)
![License](https://img.shields.io/badge/license-MIT-green.svg)
![Platform](https://img.shields.io/badge/platform-Linux%20%7C%20macOS-lightgrey.svg)
![Python](https://img.shields.io/badge/python-3.8%2B-blue.svg)
![Bash](https://img.shields.io/badge/bash-5.0%2B-green.svg)

**Professional-grade automated reconnaissance and vulnerability detection system for bug bounty hunters**

[Features](#-features) • [Installation](#-installation) • [Usage](#-usage) • [Web GUI](#-web-gui) • [Documentation](#-documentation)

</div>

---

## 🌟 Features

### 🔍 Reconnaissance Modules
- **Subdomain Enumeration** - 10+ sources (subfinder, crt.sh, wayback, etc.)
- **DNS Resolution** - Wildcard-safe with puredns
- **Subdomain Permutation** - DNSGen + AlterX integration
- **Virtual Host Discovery** - Hidden vhosts via ffuf
- **Port Scanning** - Fast scanning with naabu
- **HTTP Probing** - Technology detection with httpx
- **URL Crawling** - Katana, GAU, Waybackurls
- **JavaScript Analysis** - Source map extraction
- **Parameter Mining** - Hidden parameter discovery
- **Wayback Deep Scan** - Historical URL analysis

### 🐛 Vulnerability Detection (Low False Positives)
- **XSS** - Context-aware with headless browser verification
- **SQLi** - Triple verification (error + time + boolean)
- **SSRF** - OOB detection with interactsh
- **LFI** - Multiple payload testing
- **Open Redirect** - Actual redirect verification
- **CORS** - Multi-level misconfiguration detection
- **SSTI** - Template injection testing
- **XXE** - XML entity injection
- **Command Injection** - Time-based verification
- **Subdomain Takeover** - Nuclei + subjack
- **GraphQL** - Introspection + batching attacks
- **JWT Analysis** - Algorithm confusion detection

### 🎯 Advanced Features
- **Confidence Scoring** - 1-10 score system (report only 8+)
- **Adaptive Rate Limiting** - Auto slow-down on 429/503
- **Exploit Chain Detection** - Automatic vulnerability chaining
- **Tech Stack CVE Matching** - Known vulnerability detection
- **Broken Link Hijacking** - Domain availability check
- **Email Harvesting** - Contact discovery
- **Favicon Intelligence** - Hidden infrastructure discovery
- **Screenshot Capture** - Visual evidence with gowitness

### 🎨 Web GUI Dashboard
- **Futuristic Dark Theme** - Cyberpunk-inspired design
- **Real-time Updates** - WebSocket-based live monitoring
- **Interactive Charts** - Discovery timeline & threat assessment
- **Color-coded Terminal** - Easy-to-read live console
- **Responsive Design** - Works on all devices
- **Professional UI** - Production-ready interface

---

## 📦 Installation

### Prerequisites
```bash
# Go 1.21+ required
go version

# Python 3.8+ required
python3 --version
```

### Quick Install
```bash
# Clone repository
git clone https://github.com/Pravin761/bountyTool.git
cd bountyTool

# Run installer (installs all tools)
chmod +x install.sh
./install.sh

# Reload shell
source ~/.bashrc
```

### Manual Installation
```bash
# Install Go tools
go install github.com/projectdiscovery/subfinder/v2/cmd/subfinder@latest
go install github.com/projectdiscovery/httpx/cmd/httpx@latest
go install github.com/projectdiscovery/nuclei/v3/cmd/nuclei@latest
# ... (see install.sh for complete list)

# Install Python dependencies
pip3 install -r requirements.txt
```

---

## 🚀 Usage

### Command Line Interface

#### Basic Scan
```bash
./bug-bounty-recon.sh example.com
```

#### Quick Scan (Subdomain + HTTP only)
```bash
./bug-bounty-recon.sh example.com --quick
```

#### Custom Options
```bash
./bug-bounty-recon.sh example.com \
    --threads 200 \
    --output my_scan \
    --skip-install
```

#### With Configuration
```bash
# Setup config
cp config.example.sh config.sh
nano config.sh  # Add your API keys

# Run with config
source config.sh
./bug-bounty-recon.sh example.com
```

### Output Files

#### High Priority (Report These)
```
high_confidence_findings.txt    # Score 8+ findings (report-ready)
xss_confirmed.txt              # Browser-verified XSS
sqli_high_confidence.txt       # Triple-verified SQLi
ssrf_oob_confirmed.txt         # OOB-confirmed SSRF
nuclei_critical.txt            # Critical nuclei findings
nuclei_takeover.txt            # Subdomain takeovers
```

#### Medium Priority (Manual Verification)
```
medium_confidence_findings.txt  # Score 5-7 findings
graphql_vuln.txt               # GraphQL issues
cors_critical.txt              # CORS with credentials
```

#### Reports
```
report.txt                     # Text summary
report.html                    # HTML report with stats
smart_report.md               # Markdown report
```

---

## 🎨 Web GUI

### Start GUI
```bash
# One-click start
./start-gui.sh

# Or manually
python3 web-gui.py
```

### Access Dashboard
```
http://localhost:5000
```

### Features
- 🎯 Real-time scan monitoring
- 📊 Live charts and statistics
- 💻 Color-coded terminal output
- 🐛 Vulnerability breakdown
- 📈 Discovery timeline
- ☢️ Threat assessment

### Screenshots
![Dashboard](https://via.placeholder.com/800x400?text=Dashboard+Screenshot)

---

## ⚙️ Configuration

### API Keys (Optional but Recommended)

#### Telegram Alerts
```bash
export TELEGRAM_BOT_TOKEN="123456:ABC-DEF"
export TELEGRAM_CHAT_ID="your_chat_id"
```

#### Shodan Integration
```bash
export SHODAN_API_KEY="your_shodan_key"
```

#### GitHub Secret Scanning
```bash
export GITHUB_TOKEN="ghp_xxxxx"
```

### Custom Settings
Edit `config.sh` for:
- Thread count
- Rate limiting
- Module enable/disable
- Confidence threshold
- Output preferences

---

## 📊 Confidence Scoring System

| Score | Meaning | Action |
|-------|---------|--------|
| 10 | Confirmed (OOB callback) | Report immediately |
| 8-9 | High confidence (multiple verifications) | Report |
| 5-7 | Medium (needs manual check) | Verify manually |
| 1-4 | Low confidence | Likely false positive |

**Only report findings with score 8+ to avoid false positives**

---

## 🎯 Workflow

```
1. Domain Input
   ↓
2. Subdomain Enumeration (10+ sources)
   ↓
3. DNS Resolution (wildcard-safe)
   ↓
4. Port Scanning (top 1000 ports)
   ↓
5. HTTP Probing (tech detection)
   ↓
6. URL Crawling (multiple tools)
   ↓
7. Vulnerability Scanning (20+ modules)
   ↓
8. Confidence Filtering (score 8+)
   ↓
9. Report Generation (TXT/HTML/MD)
```

---

## 📚 Documentation

- **[Quick Start Guide](QUICKSTART.md)** - Get started in 5 minutes
- **[Configuration Guide](config.example.sh)** - All configuration options
- **[Full Documentation](README.md)** - Complete guide (this file)

---

## 🛠️ Troubleshooting

### Tools Not Installing
```bash
# Check Go path
echo $GOPATH
export GOPATH=$HOME/go
export PATH=$PATH:$GOPATH/bin

# Manually install
go install github.com/projectdiscovery/subfinder/v2/cmd/subfinder@latest
```

### Rate Limiting Issues
```bash
# Reduce threads
./bug-bounty-recon.sh example.com --threads 50
```

### GUI Not Starting
```bash
# Install dependencies
pip3 install Flask flask-socketio python-socketio

# Check port
lsof -i :5000  # If occupied, change port in web-gui.py
```

---

## 🤝 Contributing

Contributions are welcome! Please:
1. Fork the repository
2. Create a feature branch
3. Test your changes
4. Submit a pull request

---

## ⚠️ Disclaimer

This tool is for **authorized security testing only**. Unauthorized testing is illegal. Always:
- ✅ Get written permission before testing
- ✅ Respect scope and rules
- ✅ Follow responsible disclosure
- ✅ Comply with local laws

---

## 📝 License

MIT License - Free to use and modify

---

## 🙏 Credits

Built with amazing open-source tools:
- [ProjectDiscovery](https://github.com/projectdiscovery) - nuclei, httpx, subfinder, etc.
- [TomNomNom](https://github.com/tomnomnom) - anew, qsreplace, waybackurls
- [OWASP](https://owasp.org/) - dalfox
- And many more contributors

---

## 📞 Support

- 🐛 **Issues**: [GitHub Issues](https://github.com/Pravin761/bountyTool/issues)
- 💬 **Discussions**: [GitHub Discussions](https://github.com/Pravin761/bountyTool/discussions)
- 📧 **Contact**: Open an issue for questions

---

<div align="center">

**⭐ Star this repo if you find it useful!**

Made with ❤️ for the bug bounty community

[Report Bug](https://github.com/Pravin761/bountyTool/issues) • [Request Feature](https://github.com/Pravin761/bountyTool/issues)

</div>

Ek complete automation script bug bounty reconnaissance aur vulnerability detection ke liye, with advanced features aur low false-positive rate.

## ✨ Features

### 🔍 Reconnaissance
- **Subdomain Enumeration**: Multiple sources (subfinder, crt.sh, wayback, etc.)
- **Subdomain Permutation**: DNSGen + AlterX integration
- **Virtual Host Discovery**: Hidden vhosts via ffuf
- **DNS Resolution**: Wildcard-safe with puredns
- **Port Scanning**: Fast scanning with naabu
- **HTTP Probing**: Technology detection with httpx

### 🐛 Vulnerability Detection (Low False Positives)
- **XSS**: Context-aware detection with headless browser verification
- **SQLi**: Triple verification (error + time + boolean based)
- **SSRF**: OOB detection with interactsh
- **LFI**: Multiple payload testing with verification
- **Open Redirect**: Actual redirect verification
- **CORS**: Multi-level misconfiguration detection
- **SSTI**: Template injection testing
- **XXE**: XML entity injection
- **Command Injection**: Time-based verification
- **Subdomain Takeover**: Nuclei + subjack
- **GraphQL**: Introspection + batching attacks
- **Source Maps**: Secret extraction from .map files

### 🎯 Advanced Features
- **Confidence Scoring**: Har finding ko 1-10 score (sirf 8+ report karo)
- **Adaptive Rate Limiting**: Auto slow-down on 429/503
- **Telegram Alerts**: Real-time notifications
- **Smart Reporting**: HTML + Markdown reports
- **Resume Support**: Checkpoint system for long scans

## 📦 Installation

### Prerequisites
```bash
# Go install karo (required)
wget https://go.dev/dl/go1.21.linux-amd64.tar.gz
sudo tar -C /usr/local -xzf go1.21.linux-amd64.tar.gz
export PATH=$PATH:/usr/local/go/bin
export PATH=$PATH:$HOME/go/bin
```

### Script Setup
```bash
# Script download karo
git clone <your-repo>
cd bug-bounty-recon

# Executable banao
chmod +x bug-bounty-recon.sh

# Pehli baar run karo (tools install honge)
./bug-bounty-recon.sh example.com
```

## 🚀 Usage

### Basic Scan
```bash
./bug-bounty-recon.sh example.com
```

### Quick Scan (Subdomain + HTTP only)
```bash
./bug-bounty-recon.sh example.com --quick
```

### Custom Options
```bash
./bug-bounty-recon.sh example.com \
    --threads 200 \
    --output my_scan \
    --skip-install
```

### With API Keys (Recommended)
```bash
# Environment variables set karo
export SHODAN_API_KEY="your_shodan_key"
export GITHUB_TOKEN="your_github_token"
export TELEGRAM_BOT_TOKEN="your_bot_token"
export TELEGRAM_CHAT_ID="your_chat_id"

./bug-bounty-recon.sh example.com
```

## 📊 Output Files

### High Priority Files (Report These)
- `high_confidence_findings.txt` - Score 8+ findings (report-ready)
- `xss_confirmed.txt` - Browser-verified XSS
- `sqli_high_confidence.txt` - Triple-verified SQLi
- `ssrf_oob_confirmed.txt` - OOB-confirmed SSRF
- `nuclei_critical.txt` - Critical nuclei findings
- `nuclei_takeover.txt` - Subdomain takeovers
- `sourcemap_secrets.txt` - Hardcoded secrets

### Medium Priority (Manual Check)
- `medium_confidence_findings.txt` - Score 5-7 findings
- `graphql_vuln.txt` - GraphQL issues
- `cors_critical.txt` - CORS with credentials

### Reports
- `report.txt` - Text summary
- `report.html` - HTML report with stats
- `smart_report.md` - Markdown report (confidence-filtered)

## 🔧 Configuration

### API Keys Setup

#### Shodan
```bash
# https://account.shodan.io/
export SHODAN_API_KEY="YOUR_KEY"
```

#### GitHub Token
```bash
# https://github.com/settings/tokens
# Permissions: public_repo, read:org
export GITHUB_TOKEN="ghp_xxxxx"
```

#### Telegram Bot
```bash
# @BotFather se bot banao
export TELEGRAM_BOT_TOKEN="123456:ABC-DEF"
export TELEGRAM_CHAT_ID="your_chat_id"
```

## 📈 Confidence Scoring System

Script har finding ko score deta hai based on verification:

| Score | Meaning | Action |
|-------|---------|--------|
| 10 | Confirmed (OOB callback received) | Report immediately |
| 8-9 | High confidence (multiple verifications) | Report |
| 5-7 | Medium (needs manual check) | Verify manually |
| 1-4 | Low confidence | Likely false positive |

**Sirf 8+ score wale findings report karo** to avoid false positives.

## 🎯 Best Practices

### 1. Scope Validation
```bash
# scope.txt file banao with in-scope domains
echo "example.com" > scope.txt
echo "*.example.com" >> scope.txt
```

### 2. Rate Limiting
Script automatically rate limit handle karta hai, but agar chahiye to:
```bash
./bug-bounty-recon.sh example.com --threads 50  # Slow scan
```

### 3. Continuous Monitoring
```bash
# Cron job setup (daily 6 AM)
0 6 * * * /path/to/bug-bounty-recon.sh example.com --skip-install
```

### 4. Manual Verification
Always manually verify before reporting:
- XSS: Browser mein test karo
- SQLi: sqlmap se confirm karo
- SSRF: Burp Collaborator use karo

## 🐛 Troubleshooting

### Tools Install Nahi Ho Rahe
```bash
# Go path check karo
echo $GOPATH
export GOPATH=$HOME/go
export PATH=$PATH:$GOPATH/bin

# Manually install karo
go install github.com/projectdiscovery/subfinder/v2/cmd/subfinder@latest
```

### Rate Limiting Issues
```bash
# Threads kam karo
./bug-bounty-recon.sh example.com --threads 50

# Ya manually slow down
export MIN_RATE=5
```

### False Positives Zyada Aa Rahe Hain
```bash
# Confidence threshold badhao
# Script mein line 850 par:
# Change: if [ "$score" -ge 8 ]
# To: if [ "$score" -ge 9 ]
```

## 📚 Advanced Usage

### Custom Nuclei Templates
```bash
mkdir -p custom_templates
# Apne templates add karo
# Script automatically use karega
```

### Proxy/VPN Rotation
```bash
# proxies.txt file banao
echo "socks5://user:pass@ip:port" > proxies.txt
# Script automatically use karega
```

## 🤝 Contributing

Issues aur PRs welcome hain! Please ensure:
- Code properly test kiya ho
- False positive rate kam ho
- Documentation update kiya ho

## ⚠️ Disclaimer

Yeh tool sirf authorized bug bounty programs aur ethical hacking ke liye hai. Unauthorized testing illegal hai.

## 📝 License

MIT License - Free to use and modify

## 🙏 Credits

Built with amazing tools from:
- ProjectDiscovery (nuclei, httpx, subfinder, etc.)
- TomNomNom (anew, qsreplace, waybackurls)
- OWASP (dalfox)
- And many more open-source contributors

---

**Happy Hunting! 🎯**

For issues: Open a GitHub issue
For questions: Check the troubleshooting section
