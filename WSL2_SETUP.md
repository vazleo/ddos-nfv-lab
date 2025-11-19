# Setup DDoS Defense NFV no WSL2

## Pré-requisitos

### Windows
1. **Windows 10/11** com WSL2 habilitado
2. **Docker Desktop** (com WSL2 integration ativada)

### Verificar WSL2
```powershell
# No PowerShell (como Admin)
wsl --list --verbose
# Deve mostrar: * Ubuntu-22.04    Running    2
```

## Passo 1: Preparar WSL2 (PowerShell como Admin)

```powershell
# Baixar Ubuntu 22.04
wsl --install -d Ubuntu-22.04

# Ou atualizar WSL
wsl --update

# Definir como padrão
wsl --set-default Ubuntu-22.04

# Definir versão 2
wsl --set-version Ubuntu-22.04 2
```

## Passo 2: Iniciar WSL e Clonar Projeto

```bash
# Abrir WSL Terminal
wsl

# Atualizar sistema
sudo apt-get update && sudo apt-get upgrade -y

# Clonar projeto (ou copiar do Windows)
cd ~
git clone <seu-repositório> ddos-nfv-lab
cd ddos-nfv-lab
```

## Passo 3: Setup Automático

```bash
# Dar permissão e executar
chmod +x setup_wsl.sh
sudo bash setup_wsl.sh
```

### O que o script faz:
- ✅ Instala Python 3.10+, pip, venv
- ✅ Instala Mininet (repositório ou source)
- ✅ Configura Open vSwitch
- ✅ Verifica Docker
- ✅ Instala dependências Python
- ✅ Configura permissões sudo

## Passo 4: Iniciar Serviços (IMPORTANTE)

### No PowerShell (como Admin):
```powershell
# Iniciar OVS e SSH
wsl sudo service openvswitch-switch start
wsl sudo service ssh start

# Verificar se estão rodando
wsl sudo service openvswitch-switch status
```

### Ou no WSL Terminal:
```bash
# Iniciar OVS
sudo service openvswitch-switch start

# Iniciar SSH (para ssh entre hosts)
sudo service ssh start

# Verificar
sudo service openvswitch-switch status
```

## Passo 5: Ativar Ambiente Virtual

```bash
cd ~/ddos-nfv-lab
source venv/bin/activate
```

## Passo 6: Rodar os Testes

### Opção A: Automático (todos os testes)
```bash
sudo bash run_all_tests.sh
```

### Opção B: Manual (1 terminal por componente)

**Terminal 1 - Topologia Mininet:**
```bash
cd ~/ddos-nfv-lab
source venv/bin/activate
sudo python3 topology/main_topology.py
```

**Terminal 2 - Monitoramento:**
```bash
cd ~/ddos-nfv-lab
source venv/bin/activate
bash start_monitoring.sh
```

**Terminal 3 - Orquestração:**
```bash
cd ~/ddos-nfv-lab
source venv/bin/activate
python3 orchestration/orchestrator.py
```

**Terminal 4 - Teste:**
```bash
cd ~/ddos-nfv-lab
source venv/bin/activate
bash tests/test_scenario_1.sh
```

## Troubleshooting WSL2

### Erro: "Docker daemon is not running"
```bash
# No WSL
sudo service docker start

# Ou reiniciar Docker Desktop no Windows
```

### Erro: "Cannot connect to OVS"
```bash
# Reiniciar OVS
sudo service openvswitch-switch restart

# Ou do PowerShell
wsl sudo service openvswitch-switch restart
```

### Erro: "iptables: No such file or directory"
```bash
# WSL2 às vezes usa iptables-legacy
sudo update-alternatives --install /sbin/iptables iptables /sbin/iptables-nft 100
sudo update-alternatives --install /sbin/ip6tables ip6tables /sbin/ip6tables-nft 100
```

### Erro: "Permission denied" ao rodar Mininet
```bash
# Executar com sudo
sudo python3 topology/main_topology.py

# Ou adicionar usuário ao grupo
sudo usermod -aG docker $USER
newgrp docker
```

### Compartilhar diretórios Windows/WSL
```bash
# Diretório do Windows está em /mnt/c/ no WSL
cd /mnt/c/Users/seu_usuario/

# Para performance, melhor trabalhar em ~/ (Linux home)
cp -r /mnt/c/Users/seu_usuario/ddos-nfv-lab ~/
cd ~/ddos-nfv-lab
```

## Performance WSL2

### Para melhor performance:
```bash
# No Windows PowerShell
wsl --shutdown  # Desliga WSL completamente

# Depois reabre um novo terminal WSL
```

### Limitar uso de RAM (arquivo .wslconfig)
```
# Criar em C:\Users\seu_usuario\.wslconfig
[wsl2]
memory=4GB
swap=2GB
processors=4
```

## Verificação Final

```bash
# Após setup, verificar tudo
python3 -c "import scapy, requests, matplotlib, psutil; print('✓ Python deps OK')"
docker --version
mn --version
iperf3 --version
sudo service openvswitch-switch status
```

## Notas Importantes

1. **Sempre use `sudo`** ao rodar Mininet e OVS
2. **Ative venv** antes de qualquer coisa: `source venv/bin/activate`
3. **Serviços WSL2**: precisam estar iniciados (OVS, SSH)
4. **Performance**: WSL2 é ~30% mais lento que Linux nativo, mas suficiente para testes
5. **Docker**: use Docker Desktop, não Docker pelo apt (pode ter conflitos)

## Próximas Etapas

Após setup bem-sucedido:
```bash
# Terminal 1
sudo python3 topology/main_topology.py

# Terminal 2 (quando pedir)
bash tests/test_scenario_1.sh
```

Resultados em `./results_scenario1/`
