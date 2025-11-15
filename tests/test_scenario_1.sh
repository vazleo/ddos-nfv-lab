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

# Inicia servidor (iperf3)
echo "[1] Iniciando servidor..."
iperf3 -s -D -p 5201

sleep 2

# Limpa iptables
echo "[2] Configurando firewall fixo..."
ssh $SERVER_IP "
  sudo iptables -F
  sudo iptables -A FORWARD -p tcp --syn -m limit --limit 50000/s -j ACCEPT
  sudo iptables -A FORWARD -p tcp --syn -j DROP
  sudo iptables -A FORWARD -p udp -m limit --limit 50000/s -j ACCEPT
  sudo iptables -A FORWARD -p udp -j DROP
"

sleep 1

# Inicia coleta de métricas
echo "[3] Coletando métricas..."
(
  while true; do
    ts=$(date '+%s.%N')
    latency=$(ping -c 1 -W 1 $SERVER_IP 2>/dev/null | tail -1 | awk -F'/' '{print $5}')
    cpu=$(ps aux | grep -i firewall | awk '{sum+=$3} END {print sum}')
    throughput=$(iperf3 -c $SERVER_IP -p 5201 -t 1 -J 2>/dev/null | jq '.end.sum_received.bits_per_second' 2>/dev/null || echo "0")
    
    echo "$ts,$latency,$cpu,$throughput" >> $OUTPUT_DIR/metrics.csv
    sleep 1
  done
) &
METRICS_PID=$!

sleep 2

# SYN Flood Attack
echo "[4] Iniciando SYN Flood..."
python3 ../attacks/syn_flood.py $SERVER_IP -p 80 -d $DURATION -r 20000 &
SYN_PID=$!

sleep 5

# UDP Flood Attack
echo "[5] Iniciando UDP Flood..."
python3 ../attacks/udp_flood.py $SERVER_IP -p 53 -d $((DURATION-5)) -r 15000 &
UDP_PID=$!

# Aguarda termino dos ataques
wait $SYN_PID $UDP_PID 2>/dev/null

sleep 5

# Para coleta de métricas
kill $METRICS_PID 2>/dev/null

echo "[6] Gerando relatório..."
cat > $OUTPUT_DIR/report.txt << EOF
Cenário: $SCENARIO
Data: $(date)
Duração: ${DURATION}s
Servidor: $SERVER_IP

Métricas coletadas em: $OUTPUT_DIR/metrics.csv

Latência média: $(awk -F',' '{sum+=$2; n++} END {print sum/n}' $OUTPUT_DIR/metrics.csv 2>/dev/null || echo "N/A")ms
CPU Máxima: $(awk -F',' '{if($3>max)max=$3} END {print max}' $OUTPUT_DIR/metrics.csv 2>/dev/null || echo "N/A")%

SYN Packets: 20000 pps x 60s
UDP Packets: 15000 pps x 55s
EOF

cat $OUTPUT_DIR/report.txt

echo "[7] Teste finalizado. Resultados em: $OUTPUT_DIR/"
