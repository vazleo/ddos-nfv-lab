# 🚀 DDoS Defense NFV - WSL2 Quick Start

> Se quebrou seu Pacman no Arch Linux, **este é o caminho mais rápido** para rodar o projeto no Windows via WSL2!

## ⚡ TL;DR (30 segundos)

```bash
# PowerShell (Windows, como Admin)
wsl --install -d Ubuntu-22.04

# WSL Terminal
cd ~
git clone seu-repo ddos-nfv-lab && cd ddos-nfv-lab
chmod +x setup_wsl.sh && sudo bash setup_wsl.sh

# Depois que terminar:
sudo bash quick_setup_wsl.sh
```

## 🔧 Setup Detalhado

### 1️⃣ Windows - Preparar WSL2

```powershell
# PowerShell como Admin
wsl --install -d Ubuntu-22.04
wsl --update
wsl --set-version Ubuntu-22.04 2
wsl --set-default Ubuntu-22.04
```

### 2️⃣ WSL Ubuntu - Setup Inicial

```bash
# Abrir WSL Terminal
wsl

# Copiar projeto
cd ~
git clone seu-repo ddos-nfv-lab
cd ddos-nfv-lab

# Setup completo (vai levar 5-10 min)
chmod +x setup_wsl.sh
sudo bash setup_wsl.sh
```

**O que faz:**
- ✅ Instala Mininet, OVS, Docker client
- ✅ Cria Python venv com dependências
- ✅ Configura permissões

### 3️⃣ Quick Setup (antes de cada teste)

```bash
sudo bash quick_setup_wsl.sh
```

**Limpa e inicia:**
- ✅ OVS (Open vSwitch)
- ✅ SSH
- ✅ Ambientes anteriores

## 🎯 Rodando os Testes

### Modo Automático (Recomendado para WSL2)

```bash
source venv/bin/activate
sudo bash run_all_tests.sh
```

Roda todos 3 cenários automaticamente (~15 min)

### Modo Manual (Debugging)

**Terminal 1:**
```bash
cd ~/ddos-nfv-lab
source venv/bin/activate
sudo python3 topology/main_topology.py
```
*(Vai abrir CLI Mininet)*

**Terminal 2** (quando Mininet CLI abrir):
```bash
cd ~/ddos-nfv-lab
source venv/bin/activate
bash tests/test_scenario_1.sh
```

**Terminal 3** (acompanhar em tempo real - opcional):
```bash
watch -n 1 'tail -10 results_scenario1/metrics.csv'
```

## 📊 Resultados

Após testes:
```bash
# Métricas em CSV
cat results_scenario1/metrics.csv

# Gráficos PNG
python3 metrics/plot_results.py results_scenario1/metrics.csv -o results_scenario1/graph.png

# Ver gráfico (copia para Windows)
cp results_scenario1/graph.png /mnt/c/Users/seu_usuario/Desktop/
```

## 🐛 Troubleshooting

```bash
# Diagnosticar automaticamente
bash troubleshoot_wsl.sh
```

### Problemas Comuns

| Erro | Solução |
|------|---------|
| "OVS not running" | `sudo service openvswitch-switch restart` |
| "Docker daemon error" | Reinicie Docker Desktop no Windows |
| "iptables: no such file" | `sudo update-alternatives --install /sbin/iptables iptables /sbin/iptables-nft 100` |
| "Permission denied" | Use `sudo` antes do comando Mininet |
| "Port already in use" | `sudo lsof -i :5201` e `kill` do processo |

## 💡 Dicas WSL2

### Integração Windows/WSL
```bash
# Acessar files do Windows
cd /mnt/c/Users/seu_usuario/

# Copiar para Linux (mais rápido)
cp -r /mnt/c/Users/seu_usuario/projeto ~/projeto
cd ~/projeto  # Trabalhe aqui!
```

### Melhor Performance
```powershell
# PowerShell - desligar/religar WSL completamente
wsl --shutdown
# Depois abrir novo terminal WSL
```

### Limitar Recursos (.wslconfig)
```
# Criar em C:\Users\seu_usuario\.wslconfig
[wsl2]
memory=4GB
swap=2GB
processors=4
```

## 📚 Documentação Completa

Para setup mais detalhado com todas as opções:
```bash
cat WSL2_SETUP.md
```

## ✅ Verificação Rápida

```bash
# Tudo pronto?
bash troubleshoot_wsl.sh

# Deve mostrar:
# ✓ WSL2 detectado
# ✓ OVS está rodando
# ✓ SSH está rodando
# ✓ Mininet instalado
# ✓ Python funcional
```

## 🎓 Fluxo Recomendado

```
1. Setup_wsl.sh (uma vez)
   ↓
2. quick_setup_wsl.sh (antes de cada teste)
   ↓
3. Terminal 1: python3 topology/main_topology.py
   ↓
4. Terminal 2: bash tests/test_scenario_1.sh
   ↓
5. results_scenario1/report.txt (visualizar resultados)
```

## 🆘 Ajuda

```bash
# Ver todos os scripts disponíveis
ls -la *.sh

# Ver estrutura do projeto
tree -L 2

# Ativar debug mode
bash -x setup_wsl.sh  # mostra cada comando
```

---

**Pronto para começar?**
```bash
sudo bash setup_wsl.sh
```

**Tempo estimado:** 5-10 minutos (primeira vez) + dependências de internet
