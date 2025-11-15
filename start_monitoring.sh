#!/bin/bash

set -e

OUTPUT_DIR=${1:-"./metrics_live"}
INTERVAL=${2:-1}

mkdir -p $OUTPUT_DIR

echo "========================================="
echo "Metrics Collector - Monitoring"
echo "========================================="
echo "Output: $OUTPUT_DIR/metrics.csv"
echo "Intervalo: ${INTERVAL}s"
echo ""

python3 metrics/collect_metrics.py \
    --output "$OUTPUT_DIR/metrics.csv" \
    --target "10.0.0.10"

echo ""
echo "Métricas salvas em: $OUTPUT_DIR/metrics.csv"
echo "Para visualizar: python3 metrics/plot_results.py $OUTPUT_DIR/metrics.csv"
