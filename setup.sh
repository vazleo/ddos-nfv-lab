#!/bin/bash

set -e

echo "========================================="
echo "DDoS Defense NFV - Setup Completo"
echo "========================================="

# Verifica se está rodando com privilégios
if [ "$EUID" -ne 0 ]; then 
    echo "[ERRO] Este script deve ser executado com sudo"
    exit 1
fi

# Instala yay se não estiver instalado
echo "[0] Verificando yay..."
if ! command -v yay &> /dev/null; then
  echo "yay não encontrado, instalando..."
  pacman -S --noconfirm base-devel git
  git clone https://aur.archlinux.org/yay.git /tmp/yay
  cd /tmp/yay
  makepkg -si --noconfirm
  cd -
  rm -rf /tmp/yay
fi

# Atualiza sistema
echo "[1] Atualizando sistema..."
pacman -Sy --noconfirm

# Instala pacotes do repositório oficial
echo "[1.1] Instalando pacotes do repositório oficial..."
pacman -S --needed --noconfirm \
  python \
  python-pip \
  docker \
  iperf3 \
  tcpdump \
  jq \
  curl \
  git \
  openvswitch

# Instala pacotes do AUR com yay
echo "[1.2] Instalando pacotes do AUR..."
yay -S --noconfirm \
  mininet \
  wireshark-cli \
  hping \
  suricata || echo "[AVISO] Alguns pacotes do AUR podem não estar disponíveis"

# Fallback para apache-tools (se disponível)
echo "[1.3] Tentando instalar apache-tools..."
yay -S --noconfirm apache-tools || pacman -S --noconfirm apache-tools 2>/dev/null || echo "[AVISO] apache-tools não encontrado"

echo "[2] Instalando dependências Python..."
pip install -q scapy requests matplotlib psutil pyyaml

echo "[3] Configurando OVS..."
systemctl daemon-reload
systemctl start openvswitch || systemctl restart openvswitch
systemctl enable openvswitch

echo "[4] Configurando Docker..."
systemctl start docker || systemctl restart docker
systemctl enable docker
usermod -aG docker $SUDO_USER 2>/dev/null || true

echo "[5] Criando diretórios..."
mkdir -p {topology,vnfs,scripts,attacks,orchestration,tests,metrics,results}
chmod +x *.sh vnfs/*.py attacks/*.py orchestration/*.py metrics/*.py 2>/dev/null || true

echo "[6] Verificando dependências críticas..."
for cmd in python3 docker iperf3 pip; do
  if command -v $cmd &> /dev/null; then
    echo "  ✓ $cmd disponível"
  else
    echo "  ✗ $cmd NÃO encontrado"
  fi
done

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
echo "NOTA: Você pode precisar fazer logout/login para que as permissões do Docker funcionem"
echo ""
