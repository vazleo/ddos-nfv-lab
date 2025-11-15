#!/bin/bash

SCENARIO="AUTO_SCALING"
SERVER_IP="10.0.0.10"
DURATION=120
OUTPUT_DIR="./results_scenario3"

mkdir -p $OUTPUT_DIR

echo "========================================="
echo "Cenário 3: Escalabilidade Automática"
echo "========================================="

# Inicia orquestrador
echo "[1] Iniciando orquestrador com auto-scaling..."
python3 ../orchestration/orchestrator.py &
ORCH_PID=$!

sleep 5

# Coleta métricas
echo "[2] Coletando métricas em tempo real..."
(
  while true; do
    ts=$(date '+%s.%N')
    num_fw=$(docker ps | grep vnf_fw | wc -l)
    num_ids=$(docker ps | grep vnf_ids | wc -l)
    num_mit=$(docker ps | grep vnf_mitigator | wc -l)
    latency=$(ping -c 1 -W 1 $SERVER_IP 2>/dev/null | tail -1 | awk -F'/' '{print $5}')
    
    echo "$ts,$num_fw,$num_ids,$num_mit,$latency" >> $OUTPUT_DIR/scaling.csv
    sleep 1
  done
) &
METRICS_PID=$!

sleep 2

# Ataque progressivo (intensidade crescente)
echo "[3] Iniciando ataque progressivo..."
for i in {1..5}; do
  rate=$((10000 + i * 5000))
  echo "[3.${i}] Wave ${i}: ${rate} pps"
  
  timeout 20 python3 ../attacks/syn_flood.py $SERVER_IP -p 80 -r $rate &
  timeout 20 python3 ../attacks/udp_flood.py $SERVER_IP -p 53 -r $((rate * 0.8)) &
  
  wait
  sleep 5
done

sleep 5
kill $METRICS_PID $ORCH_PID 2>/dev/null

echo "[4] Processando resultados..."
python3 << 'PYTHON_SCRIPT'
import csv

with open('./results_scenario3/scaling.csv', 'r') as f:
    reader = csv.reader(f)
    data = list(reader)

if data:
    final = data[-1]
    print(f"VNFs Firewall finais: {final[1]}")
    print(f"VNFs IDS finais: {final[2]}")
    print(f"VNFs Mitigador finais: {final[3]}")
    
    latencies = [float(row[4]) for row in data if len(row) > 4 and row[4]]
    print(f"Latência média: {sum(latencies)/len(latencies):.2f}ms")
    print(f"Latência máxima: {max(latencies):.2f}ms")

PYTHON_SCRIPT

echo "[5] Teste finalizado. Resultados em: $OUTPUT_DIR/"
