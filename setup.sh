#!/bin/bash

set -e

echo "========================================="
echo "DDoS Defense NFV - Setup Completo"
echo "========================================="

# Atualiza sistema
echo "[1] Atualizando sistema..."
apt-get update -qq
apt-get install -y \
  mininet \
  openvswitch-switch \
  openvswitch-common \
  docker.io \
  python3 \
  python3-pip \
  iperf3 \
  tcpdump \
  wireshark-common \
  hping3 \
  apache2-utils \
  jq \
  curl \
  suricata \
  suricata-update \
  tshark \
  2>&1 | grep -E "^(Setting|Get|Hit)" | tail -5

echo "[2] Instalando Python packages..."
pip3 install -q scapy requests matplotlib psutil pyyaml

echo "[3] Configurando OVS..."
systemctl start openvswitch-switch || systemctl restart openvswitch-switch

echo "[4] Criando diretórios..."
mkdir -p {topology,vnfs,scripts,attacks,orchestration,tests,metrics,results}
chmod +x *.sh vnfs/*.py attacks/*.py orchestration/*.py metrics/*.py

echo "[5] Pulling Docker images (opcional)..."
echo "[   ] Você pode usar: docker pull ubuntu:20.04"

echo ""
echo "========================================="
echo "✓ Setup completo!"
echo "========================================="
echo ""
echo "Próximos passos:"
echo "1. sudo python3 topology/main_topology.py"
echo "2. Em outro terminal: bash tests/test_scenario_1.sh"
echo "3. Visualizar: python3 metrics/plot_results.py results_scenario1/metrics.csv"
echo ""
