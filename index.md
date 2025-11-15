# Defesa contra DDoS usando NFV - Parte Prática Completa

## Estrutura do Projeto

```
├── topology/              # Topologia Mininet
├── vnfs/                  # Virtual Network Functions (Firewall, IDS, Mitigator)
├── scripts/               # Scripts auxiliares
├── attacks/               # Scripts de ataque (SYN, UDP, HTTP)
├── orchestration/         # Auto-scaling automático
├── tests/                 # 3 Cenários de teste
├── metrics/               # Coleta e análise de métricas
└── setup.sh, run_all_tests.sh, start_*.sh (scripts de inicialização)
```

## Quick Start

```bash
# 1. Setup
sudo bash setup.sh

# 2. Executar todos os testes
sudo bash run_all_tests.sh

# 3. Ver resultados
python3 metrics/plot_results.py results/results_scenario1/metrics.csv -o graph.png
```

## Resumo dos Arquivos Gerados

### Topologia
- **main_topology.py**: Mininet com 8 hosts + 1 switch OVS

### VNFs
- **vnf_firewall.py**: Firewall com iptables + rate limiting
- **vnf_ids.sh**: Suricata IDS com regras de DDoS
- **vnf_mitigator.py**: Detector de anomalias + bloqueio automático

### Ataques
- **syn_flood.py**: SYN Flood com Scapy (até 100k pps)
- **udp_flood.py**: UDP Flood com socket
- **http_flood.sh**: HTTP Flood com Apache Bench

### Orquestração
- **orchestrator.py**: Auto-scaling baseado em CPU, latência, PPS

### Testes
- **test_scenario_1.sh**: Baseline (1 FW fixo)
- **test_scenario_2.sh**: 3 FW + 1 IDS + 1 Mitigador (estático)
- **test_scenario_3.sh**: Auto-scaling sob demanda

### Métricas
- **collect_metrics.py**: Coleta latência, CPU, throughput, packet loss
- **plot_results.py**: Gera gráficos com matplotlib

## Cenários de Teste

### Cenário 1: Baseline
- 1 Firewall fixo com rate limiting
- SYN: 20k pps + UDP: 15k pps
- Resultado esperado: Degradação 5-20% loss

### Cenário 2: Multi-VNF Estático
- 3 Firewalls + 1 IDS + 1 Mitigador sempre ativos
- SYN + UDP + HTTP floods simultâneos
- Resultado esperado: < 1% loss, latência estável

### Cenário 3: Auto-Scaling
- 1 VNF inicial, escalabilidade sob demanda
- Ondas progressivas de 10k → 50k pps
- Resultado esperado: VNFs criados conforme necessário

## Métricas Coletadas

- Latência (ping RTT em ms)
- CPU Usage (%)
- Throughput (Mbps)
- Packet Loss (%)
- VNFs Ativas (count)
- Dropped Packets (count)

## Gráficos Gerados

Os scripts geram automaticamente:
1. Latência vs Tempo
2. CPU vs Tempo
3. Throughput vs Tempo
4. Packet Loss vs Tempo
5. VNFs Ativas vs Tempo
6. Dropped Packets vs Tempo

## Uso via Makefile

```bash
make setup          # Setup
make test           # Todos os testes
make quick          # Teste rápido
make topology       # Inicia Mininet
make monitor        # Coleta de métricas
make orchestrate    # Auto-scaling
make clean          # Remove resultados
```

## Arquivos de Configuração

- **setup.sh**: Instala mininet, docker, python packages
- **run_all_tests.sh**: Executa 3 cenários sequencialmente
- **start_mininet_topology.sh**: Inicia topologia
- **start_orchestrator.sh**: Inicia orquestrador
- **start_monitoring.sh**: Coleta de métricas
- **quick_test.sh**: Teste de 5 minutos

---

Para documentação completa, veja **README.md**
