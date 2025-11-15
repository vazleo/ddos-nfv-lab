#!/bin/bash

INTERFACE=${1:-eth0}
CONFIG_FILE="/etc/suricata/suricata.yaml"

echo "[IDS] Iniciando Suricata em $INTERFACE"

# Instala Suricata
apt-get update -qq
apt-get install -y suricata suricata-update 2>/dev/null

# Configuração básica
cat > /tmp/suricata_custom.yaml << 'EOF'
%YAML 1.1
---
vars:
  address-groups:
    HOME_NET: "[192.168.0.0/16,10.0.0.0/8,172.16.0.0/12]"
    EXTERNAL_NET: "!$HOME_NET"
    HTTP_SERVERS: "$HOME_NET"
    SMTP_SERVERS: "$HOME_NET"
    SQL_SERVERS: "$HOME_NET"
    DNS_SERVERS: "$HOME_NET"
    TELNET_SERVERS: "$HOME_NET"
    AIM_SERVERS: "$EXTERNAL_NET"

af-packet:
  - interface: INTERFACE_PLACEHOLDER
    threads: auto
    cluster-id: 99
    cluster-type: cluster_flow
    defrag: yes

outputs:
  - eve-log:
      enabled: yes
      filename: eve.json
      types:
        - alert:
            payload: yes
            payload-buffer-size: 4kb
        - http:
            extended: yes
        - dns:
            version: 2
        - tls:
            extended: yes
        - files:
            force-magic: yes
        - flow
        - stats:
            totals: yes
            threads: no
            deltas: no

detection-engine:
  - profile: medium
    custom-values:
      toclient-src-groups: 2
      toclient-dst-groups: 2
      toserver-src-groups: 2
      toserver-dst-groups: 4

EOF

sed -i "s|INTERFACE_PLACEHOLDER|$INTERFACE|g" /tmp/suricata_custom.yaml

# Carrega regras padrão
suricata-update -o /var/lib/suricata/rules/ 2>/dev/null

# Cria regras customizadas para DDoS
cat > /etc/suricata/rules/ddos.rules << 'EOF'
# SYN Flood Detection
alert tcp any any -> any any (msg:"SYN Flood Detected"; flags:S; threshold:type both, track by_dst, count 1000, seconds 10; sid:1000001; rev:1;)

# UDP Flood Detection
alert udp any any -> any any (msg:"UDP Flood Detected"; threshold:type both, track by_dst, count 5000, seconds 10; sid:1000002; rev:1;)

# HTTP Flood Detection
alert http any any -> any any (msg:"HTTP Flood Detected"; content:"GET"; http_method; threshold:type both, track by_dst, count 500, seconds 10; sid:1000003; rev:1;)

# ICMP Flood Detection
alert icmp any any -> any any (msg:"ICMP Flood Detected"; threshold:type both, track by_dst, count 1000, seconds 10; sid:1000004; rev:1;)

EOF

echo "[IDS] Suricata configurado. Iniciando..."
suricata -c $CONFIG_FILE -i $INTERFACE -l /var/log/suricata &

echo "[IDS] Processo rodando em background"
sleep 2
echo "[IDS] Monitorando em: /var/log/suricata/eve.json"

# Mantém script rodando
tail -f /var/log/suricata/eve.json
