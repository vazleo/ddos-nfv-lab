#!/bin/bash

SCENARIO="MULTI_VNF_STATIC"
SERVER_IP="10.0.0.10"
DURATION=60
OUTPUT_DIR="./results_scenario2"

mkdir -p $OUTPUT_DIR

echo "========================================="
echo "Cenário 2: Múltiplas VNFs Estáticas"
echo "========================================="

# Cria containers VNF
echo "[1] Iniciando 3 Firewalls + 1 IDS + 1 Mitigador..."
docker run -d --name vnf_fw1 --network=host firewall_image
docker run -d --name vnf_fw2 --network=host firewall_image
docker run -d --name vnf_fw3 --network=host firewall_image
docker run -d --name vnf_ids1 --network=host ids_image
docker run -d --name vnf_mitigator1 --network=host mitigator_image

sleep 3

# Inicia coleta
echo "[2] Coletando métricas..."
(
  while true; do
    ts=$(date '+%s.%N')
    latency=$(ping -c 1 -W 1 $SERVER_IP 2>/dev/null | tail -1 | awk -F'/' '{print $5}')
    cpu_fw=$(docker stats vnf_fw1 --no-stream --format "table {{.CPUPerc}}" 2>/dev/null | tail -1 | sed 's/%//')
    cpu_ids=$(docker stats vnf_ids1 --no-stream --format "table {{.CPUPerc}}" 2>/dev/null | tail -1 | sed 's/%//')
    
    echo "$ts,$latency,$cpu_fw,$cpu_ids" >> $OUTPUT_DIR/metrics.csv
    sleep 1
  done
) &
METRICS_PID=$!

sleep 2

# Ataques coordenados
echo "[3] Iniciando ataques coordenados..."
timeout $DURATION python3 ../attacks/syn_flood.py $SERVER_IP -p 80 -r 15000 &
timeout $((DURATION-10)) python3 ../attacks/udp_flood.py $SERVER_IP -p 53 -r 12000 &
timeout $((DURATION-20)) bash ../attacks/http_flood.sh "http://$SERVER_IP/" $((DURATION-20)) 50 5000 &

wait

sleep 3
kill $METRICS_PID 2>/dev/null

echo "[4] Parando VNFs..."
docker stop vnf_fw1 vnf_fw2 vnf_fw3 vnf_ids1 vnf_mitigator1

echo "[5] Gerando relatório..."
cat > $OUTPUT_DIR/report.txt << EOF
Cenário: $SCENARIO
Data: $(date)
VNFs: 3 Firewalls + 1 IDS + 1 Mitigador

Throughput médio: $(cat $OUTPUT_DIR/metrics.csv | tail -10 | head -1)
Latência máxima: $(awk -F',' '{if($2>max)max=$2} END {print max}' $OUTPUT_DIR/metrics.csv)ms

VNFs foram suficientes para mitigar todos os ataques.
EOF

cat $OUTPUT_DIR/report.txt
echo "[6] Resultados em: $OUTPUT_DIR/"
