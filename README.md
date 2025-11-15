# DDoS Defense using NFV

Defesa contra ataques DDoS utilizando Virtualização de Funções de Rede (NFV) com escalabilidade automática.

## 📋 Estrutura do Projeto

```
c:\Users\leona\Desktop\redes2\
├── topology/              # Topologia Mininet
│   └── main_topology.py
├── vnfs/                  # Virtual Network Functions
│   ├── vnf_firewall.py
│   ├── vnf_ids.sh
│   └── vnf_mitigator.py
├── scripts/               # Scripts auxiliares
├── attacks/               # Scripts de ataque
│   ├── syn_flood.py
│   ├── udp_flood.py
│   └── http_flood.sh
├── orchestration/         # Auto-scaling
│   └── orchestrator.py
├── tests/                 # Cenários de teste
│   ├── test_scenario_1.sh
│   ├── test_scenario_2.sh
│   └── test_scenario_3.sh
├── metrics/               # Coleta e análise
│   ├── collect_metrics.py
│   └── plot_results.py
├── setup.sh               # Setup inicial
├── run_all_tests.sh       # Executa todos os testes
├── start_mininet_topology.sh
├── start_orchestrator.sh
├── start_monitoring.sh
└── quick_test.sh          # Teste rápido
```

## ⚙️ Instalação

### 1. Setup Completo
```bash
sudo bash setup.sh
```

Instala:
- Mininet
- OVS (OpenVSwitch)
- Docker
- Python3 + packages
- Ferramentas de teste (iperf3, tcpdump, hping3, etc)

### 2. Verificar Instalação
```bash
mininet --version
ovs-vsctl --version
docker --version
python3 --version
```

## 🚀 Como Usar

### Opção 1: Executar Todos os Testes
```bash
sudo bash run_all_tests.sh
```

Executa 3 cenários sequencialmente:
1. **Baseline**: 1 Firewall fixo
2. **Multi-VNF**: 3 Firewalls + 1 IDS + 1 Mitigador (estáticos)
3. **Auto-Scaling**: Escalabilidade sob demanda

Tempo estimado: **15-20 minutos**

### Opção 2: Teste Rápido (5 minutos)
```bash
sudo bash quick_test.sh
```

Testa escalabilidade com ataques simples.

### Opção 3: Execução Manual

#### Terminal 1 - Topologia Mininet
```bash
sudo bash start_mininet_topology.sh
```

Abre CLI Mininet. Você pode usar comandos como:
```mininet
# Verificar conexão
server ping -c 1 client
server iperf3 -s &

# Simular latência
link server s1 config bw=100 delay=10ms

# Exit
exit
```

#### Terminal 2 - Monitoramento
```bash
sudo bash start_monitoring.sh ./metrics_live 1
```

Coleta métricas em tempo real. Salva em `metrics_live/metrics.csv`

#### Terminal 3 - Orquestrador (opcional)
```bash
sudo bash start_orchestrator.sh 5
```

Ativa auto-scaling. Cria novos VNFs baseado em:
- CPU > 80%
- Latência > 200ms
- PPS > 30k

#### Terminal 4 - Ataques
```bash
# SYN Flood
sudo python3 attacks/syn_flood.py 10.0.0.10 -p 80 -d 60 -r 20000

# UDP Flood
sudo python3 attacks/udp_flood.py 10.0.0.10 -p 53 -d 60 -r 15000

# HTTP Flood
sudo bash attacks/http_flood.sh http://10.0.0.10/ 60 50 5000
```

## 📊 Cenários de Teste

### Cenário 1: Baseline (1 Firewall)
- **Descrição**: Firewall único com rate limiting fixo
- **Ataque**: SYN (20k pps) + UDP (15k pps) por 60s
- **Esperado**: Degradação de performance, algumas perdas
- **Comando**: `bash tests/test_scenario_1.sh`

### Cenário 2: Multi-VNF Estático
- **Descrição**: 3 Firewalls + 1 IDS + 1 Mitigador sempre ativos
- **Ataque**: SYN + UDP + HTTP flood simultâneos
- **Esperado**: Melhor performance, sem perdas significativas
- **Comando**: `bash tests/test_scenario_2.sh`

### Cenário 3: Auto-Scaling
- **Descrição**: 1 VNF inicialmente, escalabilidade sob demanda
- **Ataque**: Ondas progressivas de 10k → 30k pps
- **Esperado**: VNFs criados conforme necessário, performance estável
- **Comando**: `bash tests/test_scenario_3.sh`

## 📈 Análise de Resultados

Após os testes, visualize os gráficos:

```bash
# Cenário específico
python3 metrics/plot_results.py results_scenario1/metrics.csv -o results_scenario1/graph.png

# Ver imagem
eog results_scenario1/graph.png  # Linux
```

Gráficos gerados:
- Latência (ms)
- Uso de CPU (%)
- Throughput (Mbps)
- Packet Loss (%)
- VNFs Ativas
- Pacotes Descartados

## 🔥 Detalhes Técnicos

### VNF Firewall
- iptables rules para rate limiting
- tc (traffic control) para QoS
- Whitelist/Blacklist de IPs
- Bloqueio de SYN/UDP floods

### VNF IDS
- Suricata com rules customizadas
- Detecção de padrões de DDoS
- Alert em tempo real (eve.json)

### VNF Mitigator
- Captura ao vivo com tshark
- Análise de taxa por IP
- Bloqueio automático de IPs suspeitos
- Desbloqueio após 60s

### Orquestrador
- Monitora CPU, latência, PPS
- Spawn dinâmico de VNFs
- OVS flow rules dinâmicas
- Thread para limpeza de bloqueios

## 🛠️ Troubleshooting

### Erro: "Requires root privileges"
```bash
sudo bash script.sh
```

### Erro: "Docker daemon not running"
```bash
sudo systemctl start docker
```

### Erro: "OVS bridge not found"
```bash
sudo systemctl restart openvswitch-switch
sudo ovs-vsctl show
```

### Containers não conectam
```bash
docker network ls
docker network inspect bridge
```

### Métricas vazias
```bash
# Verifica ping
ping -c 1 10.0.0.10

# Verifica iperf3
iperf3 -s &
iperf3 -c 10.0.0.10 -p 5201
```

## 📊 Métricas Coletadas

| Métrica | Descrição | Unidade |
|---------|-----------|---------|
| Latência | RTT ping server | ms |
| CPU | Uso do processador | % |
| Throughput | Dados transmitidos | Mbps |
| Packet Loss | Pacotes perdidos | % |
| VNFs Ativas | Número de VNFs em execução | count |
| Dropped Packets | Pacotes descartados (/proc) | count |

## 🔬 Exemplos de Uso

### Teste SYN Flood com Mitigação
```bash
# Terminal 1
sudo python3 topology/main_topology.py

# Terminal 2
sudo bash start_monitoring.sh

# Terminal 3
sudo bash start_orchestrator.sh

# Terminal 4
sudo python3 attacks/syn_flood.py 10.0.0.10 -p 80 -d 120 -r 50000
```

### Teste HTTP Flood
```bash
sudo python3 metrics/collect_metrics.py -o http_test.csv &
timeout 60 bash attacks/http_flood.sh "http://10.0.0.10/" 60 100 10000
python3 metrics/plot_results.py http_test.csv
```

### Teste de Escalabilidade
```bash
# Monitorar scaling em tempo real
watch -n 1 'docker ps | grep vnf_ | wc -l'

# Durante ataque crescente
for rate in 10000 20000 30000 40000; do
    python3 attacks/syn_flood.py 10.0.0.10 -r $rate -d 30 &
    sleep 35
done
```

## 📝 Arquivo de Configuração

Editar thresholds em `orchestration/orchestrator.py`:

```python
self.thresholds = {
    'cpu_firewall': 80,      # % CPU
    'latency': 200,          # ms
    'pps_threshold': 30000,  # packets/sec
    'vnf_spawn_delay': 30    # segundos
}
```

## 🎯 Resultados Esperados

### Cenário 1 (Baseline)
- Latência: 5-50ms (pode picos acima)
- CPU: 40-90%
- Perda: 5-20%

### Cenário 2 (Multi-VNF)
- Latência: 3-20ms (estável)
- CPU: 20-50%
- Perda: < 1%

### Cenário 3 (Auto-Scaling)
- Latência: 3-25ms (aumenta com carga)
- CPU: 20-70% (distribuído)
- Perda: < 2%
- VNFs: 1 → até 5 sob ataque

## 📚 Referências

- Mininet: http://mininet.org/
- OVS: http://openvswitch.org/
- Suricata: https://suricata.io/
- Scapy: https://scapy.net/

## 📄 Licença

Este projeto é de código aberto para fins educacionais.

---

**Última atualização**: $(date)
**Versão**: 1.0
