#!/bin/bash

# Script simplificado para rodar tudo no WSL2
# Detecta automaticamente o ambiente e inicia os serviços necessários

set -e

echo "========================================="
echo "DDoS Defense NFV - Quick Setup WSL2"
echo "========================================="

# Detecta WSL2
if ! grep -qi microsoft /proc/version; then
    echo "[AVISO] Este script é otimizado para WSL2"
    echo "Continuando mesmo assim..."
fi

# Verifica se rodando como root (necessário para Mininet)
if [ "$EUID" -ne 0 ]; then 
    echo "[ERRO] Este script deve ser executado com sudo"
    echo "Use: sudo bash quick_setup_wsl.sh"
    exit 1
fi

echo ""
echo "[1] Parando topologias anteriores..."
mn -c 2>/dev/null || true
pkill -f "mininet" 2>/dev/null || true
pkill -f "iperf3" 2>/dev/null || true
sleep 2

echo "[2] Iniciando OVS..."
service openvswitch-switch restart 2>/dev/null || systemctl restart openvswitch-switch

echo "[3] Iniciando SSH (necessário para Mininet)..."
service ssh start 2>/dev/null || systemctl start ssh

echo "[4] Verificando Docker..."
if ! command -v docker &> /dev/null; then
    echo "[AVISO] Docker não encontrado. Certifique-se que Docker Desktop está rodando."
else
    echo "  ✓ Docker disponível"
fi

echo "[5] Ativando ambiente virtual..."
if [ ! -d "venv" ]; then
    echo "  → Criando venv..."
    python3 -m venv venv
fi
source venv/bin/activate

echo ""
echo "========================================="
echo "✓ Setup concluído! Próximos passos:"
echo "========================================="
echo ""
echo "Terminal 1 - Topologia Mininet:"
echo "  $ sudo python3 topology/main_topology.py"
echo ""
echo "Terminal 2 - Teste (quando Mininet CLI abrir):"
echo "  $ source venv/bin/activate"
echo "  $ bash tests/test_scenario_1.sh"
echo ""
echo "Terminal 3 - Monitoramento em tempo real (opcional):"
echo "  $ watch -n 1 'ls -lah results_scenario1/metrics.csv 2>/dev/null && tail -5 results_scenario1/metrics.csv'"
echo ""
