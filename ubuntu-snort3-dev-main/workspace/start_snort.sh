#!/bin/bash
# Snort: screen pe alerts (alert_fast) + JSON file (alert_json), dono ek saath
mkdir -p ~/workspace/logs
rm -f ~/workspace/logs/alert_json.txt*
sudo ~/snort/bin/snort -c ~/snort/etc/snort/snort.lua \
  -R ~/workspace/local.rules \
  -i lo -k none \
  -l ~/workspace/logs \
  --lua "alert_fast = { file = false }; alert_json = { file = true, fields = 'timestamp msg sid proto src_addr dst_addr dst_port' }"
sudo chmod 644 ~/workspace/logs/alert_json.txt 2>/dev/null
