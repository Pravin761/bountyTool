# 🚀 Quick Start Guide

5 minutes mein bug bounty recon shuru karo!

## Step 1: Go Install Karo (Agar Nahi Hai)

```bash
# Check karo Go installed hai ya nahi
go version

# Agar nahi hai to install karo:
wget https://go.dev/dl/go1.21.linux-amd64.tar.gz
sudo tar -C /usr/local -xzf go1.21.linux-amd64.tar.gz

# Path set karo
echo 'export PATH=$PATH:/usr/local/go/bin' >> ~/.bashrc
echo 'export PATH=$PATH:$HOME/go/bin' >> ~/.bashrc
source ~/.bashrc
```

## Step 2: Script Download Karo

```bash
# Script download karo
wget https://raw.githubusercontent.com/YOUR_REPO/bug-bounty-recon.sh
chmod +x bug-bounty-recon.sh
```

## Step 3: Pehla Scan Run Karo

```bash
# Basic scan (tools automatically install honge)
./bug-bounty-recon.sh example.com
```

Script automatically:
- ✅ Required tools install karega
- ✅ Subdomains dhundhega
- ✅ Vulnerabilities scan karega
- ✅ Report generate karega

## Step 4: Results Dekho

```bash
cd recon_example.com_*

# High priority findings (report these!)
cat high_confidence_findings.txt

# Full report
cat report.txt

# HTML report (browser mein kholo)
firefox report.html
```

---

## 🎯 Important Files to Check

### Report Karne Ke Liye (High Priority)
```bash
# Score 8+ findings - report ready
cat high_confidence_findings.txt

# Critical nuclei findings
cat nuclei_critical.txt

# Confirmed vulnerabilities
cat xss_confirmed.txt
cat sqli_high_confidence.txt
cat ssrf_oob_confirmed.txt
cat nuclei_takeover.txt
```

### Manual Verification Ke Liye
```bash
# Score 5-7 findings - check manually
cat medium_confidence_findings.txt

# GraphQL issues
cat graphql_vuln.txt

# CORS issues
cat cors_critical.txt
```

---

## ⚡ Quick Commands

### Fast Scan (Subdomain + HTTP only)
```bash
./bug-bounty-recon.sh example.com --quick
```

### Slow Scan (Avoid Rate Limiting)
```bash
./bug-bounty-recon.sh example.com --threads 50
```

### Resume Scan (Agar Beech Mein Ruk Gaya)
```bash
# Script automatically checkpoint se resume karega
./bug-bounty-recon.sh example.com
```

### Custom Output Directory
```bash
./bug-bounty-recon.sh example.com --output my_scan
```

---

## 🔑 API Keys Setup (Optional but Recommended)

### Telegram Alerts (Critical Findings Ke Liye)

1. Telegram par @BotFather se bot banao
2. Token copy karo
3. @userinfobot se apni chat ID lo

```bash
export TELEGRAM_BOT_TOKEN="123456:ABC-DEF"
export TELEGRAM_CHAT_ID="your_chat_id"
./bug-bounty-recon.sh example.com
```

### Shodan (More Results)

```bash
# https://account.shodan.io/ se API key lo
export SHODAN_API_KEY="your_key"
./bug-bounty-recon.sh example.com
```

---

## 📊 Understanding the Output

### Confidence Scores
- **10**: Confirmed (OOB callback) → Report immediately
- **8-9**: High confidence → Report
- **5-7**: Medium → Verify manually first
- **1-4**: Low → Likely false positive

### File Naming
- `*_confirmed.txt` = Verified vulnerabilities
- `*_high_confidence.txt` = Multiple checks passed
- `*_params.txt` = Potential targets (not confirmed)
- `nuclei_*.txt` = Nuclei scanner results

---

## 🐛 Common Issues

### "command not found: go"
```bash
# Go install karo (Step 1 dekho)
```

### "Permission denied"
```bash
chmod +x bug-bounty-recon.sh
```

### Tools Install Nahi Ho Rahe
```bash
# Manually install karo
go install github.com/projectdiscovery/subfinder/v2/cmd/subfinder@latest
go install github.com/projectdiscovery/httpx/cmd/httpx@latest
go install github.com/projectdiscovery/nuclei/v3/cmd/nuclei@latest
```

### Rate Limited Ho Gaye
```bash
# Script automatically slow down karega
# Ya manually threads kam karo:
./bug-bounty-recon.sh example.com --threads 30
```

---

## 🎓 Next Steps

### 1. Manual Verification
```bash
# XSS ko browser mein test karo
cat xss_confirmed.txt

# SQLi ko sqlmap se verify karo
sqlmap -m sqli_high_confidence.txt --batch
```

### 2. Deep Scanning
```bash
# Specific URLs par deep scan
cat high_confidence_findings.txt | grep XSS | cut -d' ' -f3 > xss_urls.txt
dalfox file xss_urls.txt
```

### 3. Report Writing
- High confidence findings ko report karo
- PoC include karo (screenshots, curl commands)
- Impact explain karo
- Remediation suggest karo

---

## 📚 Learn More

- Full documentation: `README.md`
- Configuration options: `config.example.sh`
- Advanced techniques: Check the script comments

---

## 🤝 Need Help?

- Script issues: Open GitHub issue
- False positives: Confidence threshold badhao (config mein)
- Rate limiting: Threads kam karo

---

**Happy Hunting! 🎯**

Remember:
- ✅ Always get authorization before testing
- ✅ Respect scope and rules
- ✅ Verify findings manually before reporting
- ✅ Be responsible and ethical
