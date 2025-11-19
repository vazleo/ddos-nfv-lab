#!/bin/bash
set -e

echo "========================================="
echo "DDoS Defense NFV - Setup WSL2"
echo "========================================="

# --------------------------------------------------
# 0. Verifica WSL
# --------------------------------------------------
if ! grep -qi microsoft /proc/version; then
    echo "[AVISO] Este script é otimizado para WSL2"
    echo "Continuando mesmo assim..."
fi

# --------------------------------------------------
# 1. apt: atualizar pacotes
# --------------------------------------------------
echo "[1] Atualizando lista de pacotes (apt)..."
sudo apt-get update -qq

# --------------------------------------------------
# 2. Instalar pacotes essenciais (Ubuntu/Debian)
# --------------------------------------------------
echo "[2] Instalando pacotes essenciais..."

sudo apt-get install -y --no-install-recommends \
    python3 \
    python3-pip \
    python3-venv \
    git \
    curl \
    wget \
    jq \
    iperf3 \
    tcpdump \
    iptables \
    iputils-ping \
    net-tools \
    openssh-client \
    openssh-server

# --------------------------------------------------
# 3. Instalar Mininet (do repositório ou source)
# --------------------------------------------------
echo "[3] Instalando Mininet..."
if ! command -v mn &> /dev/null; then
    # Tenta do repositório primeiro
    sudo apt-get install -y mininet 2>/dev/null || {
        echo "  → Mininet não está no repositório, instalando do source..."
        git clone https://github.com/mininet/mininet.git /tmp/mininet
        cd /tmp/mininet
        sudo ./util/install.sh -a
        cd -
    }
fi

# --------------------------------------------------
# 4. Open vSwitch (instalado com Mininet, mas confirma)
# --------------------------------------------------
echo "[4] Configurando Open vSwitch..."
sudo apt-get install -y --no-install-recommends openvswitch-switch
sudo service openvswitch-switch start 2>/dev/null || sudo /etc/init.d/openvswitch-switch start 2>/dev/null || true

# --------------------------------------------------
# 5. Docker (já deve estar via Docker Desktop WSL2)
# --------------------------------------------------
echo "[5] Verificando Docker..."
if ! command -v docker &> /dev/null; then
    echo "  → Docker não encontrado!"
    echo "  → Instale Docker Desktop com WSL2 integration"
    echo "  → Ou execute: curl -fsSL https://get.docker.com | sh"
    read -p "  Continuar mesmo assim? (s/n): " -n 1 -r
    echo
    [[ $REPLY =~ ^[Ss]$ ]] || exit 1
else
    echo "  ✓ Docker encontrado"
fi

# --------------------------------------------------
# 6. Dependências Python
# --------------------------------------------------
echo "[6] Instalando dependências Python..."
python3 -m venv venv
source venv/bin/activate
pip install -q --upgrade pip
pip install -q scapy requests matplotlib psutil pyyaml

# --------------------------------------------------
# 7. Diretórios
# --------------------------------------------------
echo "[7] Criando diretórios..."
mkdir -p topology vnfs scripts attacks orchestration tests metrics results

chmod +x *.sh 2>/dev/null || true
find . -name "*.py" -exec chmod +x {} \; 2>/dev/null || true

# --------------------------------------------------
# 8. WSL-específico: sudo sem senha para Docker
# --------------------------------------------------
echo "[8] Configurando permissões..."
sudo usermod -aG docker $USER 2>/dev/null || true

# Permite iptables sem senha (necessário para Mininet)
echo "%sudo ALL=(ALL) NOPASSWD: /sbin/iptables*" | sudo tee /etc/sudoers.d/mininet-iptables > /dev/null 2>&1 || true

# --------------------------------------------------
# 9. Verificação final
# --------------------------------------------------
echo "[9] Verificando dependências..."
echo ""
for cmd in python3 docker mn iperf3 pip; do
  if command -v $cmd &> /dev/null; then
    echo "  ✓ $cmd"
  else
    echo "  ✗ $cmd (FALTANDO)"
  fi
done

echo ""
echo "========================================="
echo "✓ Setup WSL2 completo!"
echo "========================================="
echo ""
echo "IMPORTANTE para WSL2:"
echo "1. Abra PowerShell (Windows) e execute:"
echo "   wsl sudo service openvswitch-switch start"
echo "   wsl sudo service ssh start"
echo ""
echo "2. Próximos passos:"
echo "   source venv/bin/activate"
echo "   sudo python3 topology/main_topology.py"
echo ""
echo "3. Em outro terminal WSL:"
echo "   source venv/bin/activate"
echo "   bash tests/test_scenario_1.sh"
echo ""
