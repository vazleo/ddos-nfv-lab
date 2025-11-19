#!/bin/bash

SCENARIO="BASELINE_SINGLE_FIREWALL"
SERVER_IP="10.0.0.10"
ATTACKER_SYN="10.0.0.30"
ATTACKER_UDP="10.0.0.31"
DURATION=60
OUTPUT_DIR="./results_scenario1"

mkdir -p $OUTPUT_DIR

echo "========================================="
echo "Cenário 1: Firewall Fixo (Baseline)"
echo "========================================="

# Detecta se está rodando no WSL
IS_WSL=false
if grep -qi microsoft /proc/version 2>/dev/null; then
    IS_WSL=true
    echo "[INFO] Detectado WSL2"
fi

# Inicia servidor (iperf3)
echo "[1] Iniciando servidor..."
# Verifica se iperf3 já está rodando
pgrep -f "iperf3 -s" > /dev/null || iperf3 -s -D -p 5201

sleep 2

# Configura firewall
echo "[2] Configurando firewall fixo..."
if [ "$IS_WSL" = true ]; then
    # No WSL, configure via namespace do Mininet
    echo "  → Modo WSL2: configurando via Mininet namespace"
    # Se estiver em namespace do Mininet, executar localmente
    sudo iptables -F 2>/dev/null || true
    sudo iptables -A FORWARD -p tcp --syn -m limit --limit 50000/s -j ACCEPT 2>/dev/null || true
    sudo iptables -A FORWARD -p tcp --syn -j DROP 2>/dev/null || true
    sudo iptables -A FORWARD -p udp -m limit --limit 50000/s -j ACCEPT 2>/dev/null || true
    sudo iptables -A FORWARD -p udp -j DROP 2>/dev/null || true
else
    # Linux nativo: usar SSH
    ssh $SERVER_IP "
      sudo iptables -F
      sudo iptables -A FORWARD -p tcp --syn -m limit --limit 50000/s -j ACCEPT
      sudo iptables -A FORWARD -p tcp --syn -j DROP
      sudo iptables -A FORWARD -p udp -m limit --limit 50000/s -j ACCEPT
      sudo iptables -A FORWARD -p udp -j DROP
    " 2>/dev/null || echo "[AVISO] SSH para $SERVER_IP falhou, continuando..."
fi

sleep 1

# Inicia coleta de métricas
echo "[3] Coletando métricas..."
(
  echo "timestamp,latency_ms,cpu_usage,throughput_bps" > $OUTPUT_DIR/metrics.csv
  while true; do
    ts=$(date '+%s.%N')
    latency=$(ping -c 1 -W 1 $SERVER_IP 2>/dev/null | tail -1 | awk -F'/' '{print $5}' | awk '{print int($1)}')
    latency=${latency:-0}
    cpu=$(ps aux | grep -i firewall | grep -v grep | awk '{sum+=$3} END {print sum}')
    cpu=${cpu:-0}
    throughput=$(timeout 2 iperf3 -c $SERVER_IP -p 5201 -t 1 -J 2>/dev/null | jq '.end.sum_received.bits_per_second' 2>/dev/null || echo "0")
    
    echo "$ts,$latency,$cpu,$throughput" >> $OUTPUT_DIR/metrics.csv
    sleep 1
  done
) &
METRICS_PID=$!

sleep 2

# SYN Flood Attack
echo "[4] Iniciando SYN Flood..."
python3 attacks/syn_flood.py $SERVER_IP -p 80 -d $DURATION -r 20000 2>/dev/null &
SYN_PID=$!

sleep 5

# UDP Flood Attack
echo "[5] Iniciando UDP Flood..."
python3 attacks/udp_flood.py $SERVER_IP -p 53 -d $((DURATION-5)) -r 15000 2>/dev/null &
UDP_PID=$!

# Aguarda termino dos ataques
wait $SYN_PID 2>/dev/null
wait $UDP_PID 2>/dev/null

sleep 5

# Para coleta de métricas
kill $METRICS_PID 2>/dev/null

echo "[6] Gerando relatório..."
cat > $OUTPUT_DIR/report.txt << EOF
Cenário: $SCENARIO
Data: $(date)
Duração: ${DURATION}s
Servidor: $SERVER_IP
Ambiente: $([ "$IS_WSL" = true ] && echo "WSL2" || echo "Linux Nativo")

Métricas coletadas em: $OUTPUT_DIR/metrics.csv

Latência média: $(awk -F',' 'NR>1 {sum+=$2; n++} END {printf "%.2f", n>0 ? sum/n : 0}' $OUTPUT_DIR/metrics.csv)ms
CPU Máxima: $(awk -F',' 'NR>1 {if($3>max)max=$3} END {printf "%.2f", max}' $OUTPUT_DIR/metrics.csv)%

SYN Packets: 20000 pps x 60s
UDP Packets: 15000 pps x 55s
EOF

cat $OUTPUT_DIR/report.txt

echo "[7] Teste finalizado. Resultados em: $OUTPUT_DIR/"
