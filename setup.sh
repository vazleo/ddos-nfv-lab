#!/bin/bash
set -e

echo "========================================="
echo "DDoS Defense NFV - Setup Completo"
echo "========================================="

# --------------------------------------------------
# 0. Verifica sudo
# --------------------------------------------------
if [ "$EUID" -ne 0 ]; then 
    echo "[ERRO] Este script deve ser executado com sudo"
    exit 1
fi

USER_REAL="$SUDO_USER"
if [ -z "$USER_REAL" ]; then
    echo "[ERRO] Não execute como root direto. Use: sudo ./setup.sh"
    exit 1
fi

# --------------------------------------------------
# 1. pacman: apenas sincronizar bases, sem atualizar tudo
# --------------------------------------------------
echo "[1] Atualizando lista de pacotes (sem upgrade total)..."
pacman -Sy --noconfirm

# --------------------------------------------------
# 2. Verifica yay (feito como usuário comum!)
# --------------------------------------------------
echo "[2] Verificando yay..."
if ! sudo -u "$USER_REAL" command -v yay &> /dev/null; then
    echo "yay não encontrado, instalando..."
    pacman -S --needed --noconfirm base-devel git
    sudo -u "$USER_REAL" git clone https://aur.archlinux.org/yay.git /tmp/yay
    cd /tmp/yay
    sudo -u "$USER_REAL" makepkg -si --noconfirm
    cd -
    rm -rf /tmp/yay
fi

# --------------------------------------------------
# 3. Instalar pacotes do repositório oficial (sem atualizar dependências)
# --------------------------------------------------
echo "[3] Instalando pacotes oficiais..."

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

# --------------------------------------------------
# 4. Instalar pacotes AUR (como usuário comum)
# --------------------------------------------------
echo "[4] Instalando pacotes AUR..."

sudo -u "$USER_REAL" yay -S --needed --noconfirm \
    mininet \
    wireshark-cli \
    hping \
    suricata || echo "[AVISO] Alguns pacotes do AUR podem falhar sem quebrar o setup."

# apache-tools (curl fallback)
sudo -u "$USER_REAL" yay -S --needed --noconfirm apache-tools \
    || pacman -S --noconfirm apache-tools 2>/dev/null \
    || echo "[AVISO] apache-tools não disponível."

# --------------------------------------------------
# 5. Dependências Python
# --------------------------------------------------
echo "[5] Instalando dependências Python no venv..."
sudo -u "$USER_REAL" python3 -m venv venv
sudo -u "$USER_REAL" venv/bin/pip install -q scapy requests matplotlib psutil pyyaml

# --------------------------------------------------
# 6. OVS
# --------------------------------------------------
echo "[6] Configurando Open vSwitch..."
systemctl enable --now openvswitch

# --------------------------------------------------
# 7. Docker
# --------------------------------------------------
echo "[7] Configurando Docker..."
systemctl enable --now docker
usermod -aG docker "$USER_REAL" || true

# --------------------------------------------------
# 8. Diretórios
# --------------------------------------------------
echo "[8] Criando diretórios..."
mkdir -p topology vnfs scripts attacks orchestration tests metrics results

chmod +x *.sh 2>/dev/null || true
chmod +x vnfs/*.py attacks/*.py orchestration/*.py metrics/*.py 2>/dev/null || true

# --------------------------------------------------
# 9. Verificação final
# --------------------------------------------------
echo "[9] Verificando dependências críticas..."
for cmd in python3 docker iperf3 pip; do
  if command -v $cmd &> /dev/null; then
    echo "  ✓ $cmd disponível"
  else
    echo "  ✗ $cmd NÃO encontrado"
  fi
done

echo ""
echo "========================================="
echo "✓ Setup completo sem atualizar o sistema!"
echo "========================================="
echo ""
echo "Próximos passos:"
echo "1. sudo python3 topology/main_topology.py"
echo "2. Em outro terminal: bash tests/test_scenario_1.sh"
echo "3. Visualizar: python3 metrics/plot_results.py results_scenario1/metrics.csv"
echo ""
echo "NOTA: Logout/login pode ser necessário para permissões do Docker."
echo ""
