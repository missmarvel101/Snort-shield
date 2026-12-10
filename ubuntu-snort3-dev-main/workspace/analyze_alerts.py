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
