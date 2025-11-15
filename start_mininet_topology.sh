#!/bin/bash

set -e

echo "========================================="
echo "DDoS Defense NFV - Iniciando Topologia"
echo "========================================="

# Verifica privilégios
if [ "$EUID" -ne 0 ]; then 
    echo "[ERRO] Este script deve ser executado com sudo"
    exit 1
fi

echo "[1] Limpando topologias anteriores..."
mn -c 2>/dev/null || true
pkill -f "mininet" || true
sleep 2

echo "[2] Iniciando OVS..."
systemctl start openvswitch-switch || systemctl restart openvswitch-switch
sleep 2

echo "[3] Carregando topologia Mininet..."
cd topology
python3 main_topology.py

# Não deve chegar aqui (fica em CLI)
cd ..
