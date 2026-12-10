#!/bin/bash
set -e
echo "=============================================="
echo " STEP A: Tools install (password: oink)"
echo "=============================================="
sudo apt update
sudo apt install -y nmap iputils-ping netcat-openbsd curl python3-matplotlib nano

echo "=============================================="
echo " STEP B: libDAQ build + install"
echo "=============================================="
cd ~
rm -rf libdaq
git clone https://github.com/snort3/libdaq.git
cd libdaq
./bootstrap
./configure
make -j$(nproc)
sudo make install
sudo ldconfig

echo "=============================================="
echo " STEP C: Project files create"
echo "=============================================="
mkdir -p ~/workspace/logs

cat > ~/workspace/local.rules << 'EOF_RULES'
# ===== Custom IDS Rules - Mini Project =====

# Rule 1: ICMP ping detect (reconnaissance)
alert icmp any any -> any any ( msg:"ICMP Ping detected"; itype:8; sid:1000001; rev:1; )

# Rule 2: Port scan - ek source se 5 sec mein 20+ SYN packets
alert tcp any any -> any any ( msg:"Possible Port Scan (many SYN packets)"; flags:S; detection_filter:track by_src, count 20, seconds 5; sid:1000002; rev:1; )

# Rule 3: SSH brute force - 60 sec mein port 22 pe 5+ attempts
alert tcp any any -> any 22 ( msg:"Possible SSH Brute Force"; flags:S; detection_filter:track by_src, count 5, seconds 60; sid:1000003; rev:1; )

# Rule 4: SQL Injection - URL mein UNION aur SELECT
alert http any any -> any any ( msg:"SQL Injection attempt (UNION SELECT)"; http_uri; content:"union",nocase; content:"select",nocase,distance 0; sid:1000004; rev:1; )

# Rule 5: XSS - URL mein <script>
alert http any any -> any any ( msg:"XSS attempt (script tag in URL)"; http_uri; content:"<script",nocase; sid:1000005; rev:1; )

# Rule 6: Directory traversal
alert http any any -> any any ( msg:"Directory Traversal attempt"; http_uri; content:"../",fast_pattern; content:"etc/passwd",nocase; sid:1000006; rev:1; )
EOF_RULES

cat > ~/workspace/run_attacks.sh << 'EOF_ATTACK'
#!/bin/bash
# Attack simulation script (sirf localhost pe)
TARGET=127.0.0.1

echo "[*] Starting test web server on port 8000..."
python3 -m http.server 8000 > /dev/null 2>&1 &
WEB_PID=$!
sleep 2

echo "[1] ICMP Ping..."
ping -c 4 $TARGET

echo "[2] Port Scan (nmap SYN scan)..."
sudo nmap -sS -p 1-200 $TARGET

echo "[3] SSH Brute Force simulation (10 attempts)..."
for i in $(seq 1 10); do nc -z -w1 $TARGET 22; done

echo "[4] SQL Injection..."
curl -s "http://$TARGET:8000/login?id=1%20UNION%20SELECT%20username,password%20FROM%20users" > /dev/null

echo "[5] XSS..."
curl -s "http://$TARGET:8000/search?q=%3Cscript%3Ealert(1)%3C/script%3E" > /dev/null

echo "[6] Directory Traversal..."
curl -s --path-as-is "http://$TARGET:8000/../../../../etc/passwd" > /dev/null

kill $WEB_PID
echo "[+] All attacks done. Check Snort terminal."
EOF_ATTACK

cat > ~/workspace/start_snort.sh << 'EOF_START'
#!/bin/bash
# Snort ko loopback pe custom rules ke saath start karta hai
rm -f ~/workspace/logs/alert_json.txt
sudo ~/snort/bin/snort -c ~/snort/etc/snort/snort.lua \
  -R ~/workspace/local.rules \
  -i lo -k none \
  -A alert_fast \
  -l ~/workspace/logs \
  --lua "alert_json = { file = true, fields = 'timestamp msg sid proto src_addr dst_addr dst_port' }"
EOF_START

cat > ~/workspace/analyze_alerts.py << 'EOF_PY'
import json
from collections import Counter
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt

LOG_FILE = "/home/snorty/workspace/logs/alert_json.txt"
OUT_IMG = "/home/snorty/workspace/alerts_chart.png"

alerts = []
with open(LOG_FILE) as f:
    for line in f:
        line = line.strip()
        if line:
            try:
                alerts.append(json.loads(line))
            except json.JSONDecodeError:
                pass

print(f"Total alerts: {len(alerts)}\n")

by_type = Counter(a.get("msg", "unknown") for a in alerts)
by_src = Counter(a.get("src_addr", "unknown") for a in alerts)
by_proto = Counter(a.get("proto", "unknown") for a in alerts)

print("=== Alerts by attack type ===")
for msg, count in by_type.most_common():
    print(f"{count:6d}  {msg}")

print("\n=== Alerts by source IP ===")
for ip, count in by_src.most_common():
    print(f"{count:6d}  {ip}")

print("\n=== Alerts by protocol ===")
for p, count in by_proto.most_common():
    print(f"{count:6d}  {p}")

labels = list(by_type.keys())
values = list(by_type.values())
plt.figure(figsize=(10, 5))
bars = plt.barh(labels, values, color="steelblue")
plt.xlabel("Number of alerts")
plt.title("Snort 3 IDS - Alerts by Attack Type")
for bar, v in zip(bars, values):
    plt.text(bar.get_width(), bar.get_y() + bar.get_height() / 2, f" {v}", va="center")
plt.tight_layout()
plt.savefig(OUT_IMG, dpi=150)
print(f"\nChart saved: {OUT_IMG}")
EOF_PY

echo "=============================================="
echo " STEP D: Snort 3 build (20-40 min, wait karo)"
echo "=============================================="
cd ~
rm -rf snort3
git clone https://github.com/snort3/snort3.git
cd snort3
./configure_cmake.sh --prefix=$HOME/snort
cd build
make -j$(nproc) || make -j2
make install

echo "=============================================="
echo " STEP E: Check"
echo "=============================================="
~/snort/bin/snort -V
~/snort/bin/snort -c ~/snort/etc/snort/snort.lua -R ~/workspace/local.rules -T 2>&1 | tail -3
echo ""
echo "############## SETUP COMPLETE ##############"
