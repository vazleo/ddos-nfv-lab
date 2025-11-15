#!/bin/bash

set -e

echo "========================================="
echo "Quick Test - 5 Minutos"
echo "========================================="

SCENARIO="QUICK_TEST"
SERVER_IP="10.0.0.10"
OUTPUT_DIR="./results_quicktest"

mkdir -p $OUTPUT_DIR

# Inicia coleta de métricas
echo "[1] Iniciando coleta de métricas..."
python3 metrics/collect_metrics.py -o $OUTPUT_DIR/metrics.csv &
METRICS_PID=$!
sleep 2

# Firewall básico
echo "[2] Configurando firewall básico..."
iptables -F 2>/dev/null || true
iptables -A FORWARD -p tcp --syn -m limit --limit 50000/s -j ACCEPT 2>/dev/null || true
iptables -A FORWARD -p tcp --syn -j DROP 2>/dev/null || true

sleep 1

# Ataque SYN simples
echo "[3] Iniciando ataque SYN (20 segundos)..."
timeout 20 python3 attacks/syn_flood.py $SERVER_IP -p 80 -r 5000 &
SYN_PID=$!

sleep 5

# Ataque UDP
echo "[4] Iniciando ataque UDP (15 segundos)..."
timeout 15 python3 attacks/udp_flood.py $SERVER_IP -p 53 -r 3000 &
UDP_PID=$!

# Aguarda ataques
wait $SYN_PID $UDP_PID 2>/dev/null

sleep 3

# Para métricas
kill $METRICS_PID 2>/dev/null

echo "[5] Gerando gráficos..."
python3 metrics/plot_results.py $OUTPUT_DIR/metrics.csv -o $OUTPUT_DIR/graph.png

echo ""
echo "✓ Quick test finalizado!"
echo "Resultados: $OUTPUT_DIR/"
echo "  • Métricas: $OUTPUT_DIR/metrics.csv"
echo "  • Gráfico: $OUTPUT_DIR/graph.png"
