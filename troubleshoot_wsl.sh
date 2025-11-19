#!/bin/bash

# Script de troubleshooting para WSL2
# Diagnostica e corrige problemas comuns

echo "========================================="
echo "DDoS Defense NFV - WSL2 Troubleshooting"
echo "========================================="
echo ""

ISSUES_FOUND=0

# 1. Verificar WSL2
echo "[1] Verificando WSL2..."
if grep -qi microsoft /proc/version; then
    echo "  ✓ WSL2 detectado"
else
    echo "  ⚠ Não é WSL2 ou está em subsistema diferente"
fi

# 2. Verificar OVS
echo "[2] Verificando Open vSwitch..."
if sudo service openvswitch-switch status > /dev/null 2>&1; then
    echo "  ✓ OVS está rodando"
else
    echo "  ✗ OVS não está rodando"
    echo "    Fix: sudo service openvswitch-switch start"
    ISSUES_FOUND=$((ISSUES_FOUND + 1))
fi

# 3. Verificar SSH
echo "[3] Verificando SSH..."
if sudo service ssh status > /dev/null 2>&1; then
    echo "  ✓ SSH está rodando"
else
    echo "  ✗ SSH não está rodando"
    echo "    Fix: sudo service ssh start"
    ISSUES_FOUND=$((ISSUES_FOUND + 1))
fi

# 4. Verificar Mininet
echo "[4] Verificando Mininet..."
if command -v mn &> /dev/null; then
    echo "  ✓ Mininet instalado: $(mn --version 2>/dev/null || echo 'versão desconhecida')"
else
    echo "  ✗ Mininet não instalado"
    echo "    Fix: sudo apt-get install mininet"
    ISSUES_FOUND=$((ISSUES_FOUND + 1))
fi

# 5. Verificar Docker
echo "[5] Verificando Docker..."
if command -v docker &> /dev/null; then
    if docker ps > /dev/null 2>&1; then
        echo "  ✓ Docker rodando: $(docker --version)"
    else
        echo "  ⚠ Docker instalado mas não respondendo"
        echo "    Fix: Reinicie Docker Desktop no Windows"
        ISSUES_FOUND=$((ISSUES_FOUND + 1))
    fi
else
    echo "  ⚠ Docker não encontrado"
    echo "    Isso é opcional se não for usar containers"
fi

# 6. Verificar Python
echo "[6] Verificando Python..."
if command -v python3 &> /dev/null; then
    PYVER=$(python3 --version 2>&1)
    echo "  ✓ Python: $PYVER"
    
    # Verificar venv
    if [ -d "venv" ]; then
        echo "  ✓ venv encontrado"
        if source venv/bin/activate 2>/dev/null; then
            echo "  ✓ venv funcional"
            
            # Verificar dependências
            python3 -c "import scapy, requests, matplotlib, psutil" 2>/dev/null && \
                echo "  ✓ Dependências Python OK" || \
                echo "  ✗ Faltam dependências Python"
        else
            echo "  ✗ venv não funciona"
            ISSUES_FOUND=$((ISSUES_FOUND + 1))
        fi
    else
        echo "  ⚠ venv não encontrado - criar com: python3 -m venv venv"
    fi
else
    echo "  ✗ Python3 não instalado"
    ISSUES_FOUND=$((ISSUES_FOUND + 1))
fi

# 7. Verificar iperf3
echo "[7] Verificando iperf3..."
if command -v iperf3 &> /dev/null; then
    echo "  ✓ iperf3 instalado"
else
    echo "  ✗ iperf3 não instalado"
    echo "    Fix: sudo apt-get install iperf3"
    ISSUES_FOUND=$((ISSUES_FOUND + 1))
fi

# 8. Verificar iptables
echo "[8] Verificando iptables..."
if sudo iptables -V > /dev/null 2>&1; then
    IPTABLES_VERSION=$(sudo iptables -V 2>&1 | head -1)
    echo "  ✓ iptables: $IPTABLES_VERSION"
else
    echo "  ⚠ Problema ao acessar iptables"
    echo "    Fix (WSL2): sudo update-alternatives --install /sbin/iptables iptables /sbin/iptables-nft 100"
    ISSUES_FOUND=$((ISSUES_FOUND + 1))
fi

# 9. Verificar portas
echo "[9] Verificando portas disponíveis..."
PORTS_NEEDED="5201 6633 6634"
for port in $PORTS_NEEDED; do
    if ! sudo lsof -i :$port > /dev/null 2>&1; then
        echo "  ✓ Porta $port disponível"
    else
        echo "  ⚠ Porta $port em uso"
    fi
done

# 10. Verificar memória
echo "[10] Verificando recurso de memória..."
MEM_AVAILABLE=$(free -h | awk '/^Mem:/ {print $7}')
echo "  Memória disponível: $MEM_AVAILABLE"
echo "  Recomendado: ≥ 2GB"

echo ""
echo "========================================="
if [ $ISSUES_FOUND -eq 0 ]; then
    echo "✓ Tudo pronto! Nenhum problema detectado."
else
    echo "⚠ $ISSUES_FOUND problema(s) detectado(s). Veja acima as correções."
fi
echo "========================================="
echo ""

# Sugestões finais
echo "Próximos passos:"
echo ""
echo "1. Setup inicial (uma vez):"
echo "   chmod +x setup_wsl.sh"
echo "   sudo bash setup_wsl.sh"
echo ""
echo "2. Iniciar testes:"
echo "   sudo bash quick_setup_wsl.sh"
echo ""
echo "3. Em novo terminal:"
echo "   sudo python3 topology/main_topology.py"
echo ""
echo "4. Em outro terminal (dentro do Mininet CLI):"
echo "   bash tests/test_scenario_1.sh"
echo ""
