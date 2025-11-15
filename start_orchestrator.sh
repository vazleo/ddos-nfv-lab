#!/bin/bash

set -e

echo "========================================="
echo "NFV Orchestrator - Auto Scaling"
echo "========================================="

if [ "$EUID" -ne 0 ]; then 
    echo "[ERRO] Requer privilégios de root"
    exit 1
fi

INTERVAL=${1:-5}

echo "[1] Verificando Docker..."
docker --version || { echo "[ERRO] Docker não instalado"; exit 1; }

echo "[2] Iniciando orquestrador (intervalo: ${INTERVAL}s)..."
python3 orchestration/orchestrator.py $INTERVAL

echo "[3] Orquestrador finalizado"
