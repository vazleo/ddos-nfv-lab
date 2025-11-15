#!/usr/bin/env python3
import subprocess
import time
import psutil
import threading
import json
from datetime import datetime
from collections import deque

class NFVOrchestrator:
    def __init__(self, ovs_bridge='s1'):
        self.bridge = ovs_bridge
        self.vnfs_active = {'firewall': 1, 'ids': 1, 'mitigator': 1}
        self.metrics = deque(maxlen=60)
        self.thresholds = {
            'cpu_firewall': 80,
            'latency': 200,
            'pps_threshold': 30000,
            'vnf_spawn_delay': 30
        }
        self.last_spawn = {'firewall': 0, 'ids': 0, 'mitigator': 0}
    
    def execute(self, cmd):
        """Executa comando"""
        try:
            result = subprocess.run(cmd, shell=True, capture_output=True, text=True, timeout=5)
            return result.returncode == 0, result.stdout, result.stderr
        except:
            return False, "", ""
    
    def get_cpu_usage(self, vnf_name):
        """CPU de um VNF específico"""
        try:
            result = subprocess.run(f"ps aux | grep {vnf_name} | grep -v grep | awk '{{print $3}}'",
                                   shell=True, capture_output=True, text=True)
            cpu = float(result.stdout.strip().split('\n')[0]) if result.stdout.strip() else 0
            return cpu
        except:
            return 0
    
    def get_switch_stats(self):
        """Estatísticas do switch OVS"""
        success, output, _ = self.execute(f"ovs-vsctl get-stats {self.bridge}")
        
        try:
            lines = output.strip().split('\n')
            stats = {}
            for line in lines:
                if ':' in line:
                    key, val = line.split(':', 1)
                    stats[key.strip()] = int(val.strip())
            return stats
        except:
            return {}
    
    def get_server_latency(self, server_ip='10.0.0.10'):
        """Latência ping para servidor"""
        try:
            result = subprocess.run(f"ping -c 1 -W 1 {server_ip} | tail -1 | awk -F'/' '{{print $5}}'",
                                   shell=True, capture_output=True, text=True, timeout=2)
            latency = float(result.stdout.strip()) if result.stdout.strip() else 0
            return latency
        except:
            return 0
    
    def spawn_vnf(self, vnf_type, vnf_id):
        """Cria nova VNF"""
        print(f"[ORCHESTRATOR] Criando {vnf_type} #{vnf_id}")
        
        if vnf_type == 'firewall':
            container_name = f"vnf_fw{vnf_id}"
            cmd = f"docker run -d --name {container_name} --network=host firewall_image python /vnf_firewall.py"
        
        elif vnf_type == 'ids':
            container_name = f"vnf_ids{vnf_id}"
            cmd = f"docker run -d --name {container_name} --network=host ids_image bash /vnf_ids.sh eth0"
        
        elif vnf_type == 'mitigator':
            container_name = f"vnf_mitigator{vnf_id}"
            cmd = f"docker run -d --name {container_name} --network=host mitigator_image python /vnf_mitigator.py"
        
        success, cid, err = self.execute(cmd)
        
        if success:
            print(f"[ORCHESTRATOR] {vnf_type} criado: {cid[:12]}")
            self.vnfs_active[vnf_type] += 1
            self.last_spawn[vnf_type] = time.time()
            
            # Adiciona ao switch
            self.add_vnf_to_switch(container_name)
            return True
        else:
            print(f"[ORCHESTRATOR] Erro ao criar {vnf_type}: {err}")
            return False
    
    def add_vnf_to_switch(self, container_name):
        """Conecta VNF ao switch OVS"""
        try:
            # Cria interface virtual
            subprocess.run(f"ovs-docker add-port {self.bridge} eth1 {container_name} --ipaddress=10.0.0.{100+self.vnfs_active['firewall']}/24",
                          shell=True, timeout=5)
            print(f"[ORCHESTRATOR] {container_name} conectado ao switch")
        except:
            pass
    
    def check_scaling_conditions(self):
        """Verifica se deve escalar"""
        current_time = time.time()
        
        # Coleta métricas
        cpu_fw = self.get_cpu_usage('vnf_firewall')
        latency = self.get_server_latency()
        stats = self.get_switch_stats()
        
        self.metrics.append({
            'timestamp': datetime.now(),
            'cpu_fw': cpu_fw,
            'latency': latency,
            'stats': stats
        })
        
        # Condição 1: CPU firewall alta
        if cpu_fw > self.thresholds['cpu_firewall']:
            if (current_time - self.last_spawn['firewall']) > self.thresholds['vnf_spawn_delay']:
                print(f"[ORCHESTRATOR] CPU ALTO: {cpu_fw}% > {self.thresholds['cpu_firewall']}%")
                self.spawn_vnf('firewall', self.vnfs_active['firewall'] + 1)
        
        # Condição 2: Latência alta
        if latency > self.thresholds['latency']:
            if (current_time - self.last_spawn['mitigator']) > self.thresholds['vnf_spawn_delay']:
                print(f"[ORCHESTRATOR] LATÊNCIA ALTA: {latency}ms > {self.thresholds['latency']}ms")
                self.spawn_vnf('mitigator', self.vnfs_active['mitigator'] + 1)
        
        # Condição 3: Alto PPS (packets por segundo)
        if 'tx_packets' in stats:
            pps = stats.get('tx_packets', 0)
            if pps > self.thresholds['pps_threshold']:
                if (current_time - self.last_spawn['ids']) > self.thresholds['vnf_spawn_delay']:
                    print(f"[ORCHESTRATOR] PPS ALTO: {pps} > {self.thresholds['pps_threshold']}")
                    self.spawn_vnf('ids', self.vnfs_active['ids'] + 1)
    
    def monitoring_loop(self, interval=5):
        """Loop de monitoramento"""
        print("[ORCHESTRATOR] Iniciando monitoramento...")
        
        while True:
            try:
                self.check_scaling_conditions()
                print(f"[{datetime.now()}] Firewall: {self.vnfs_active['firewall']}, IDS: {self.vnfs_active['ids']}, Mitigator: {self.vnfs_active['mitigator']}")
                time.sleep(interval)
            except KeyboardInterrupt:
                print("\n[ORCHESTRATOR] Parando...")
                break
            except Exception as e:
                print(f"[ORCHESTRATOR] Erro: {e}")
                time.sleep(interval)
    
    def start(self):
        """Inicia orquestrador"""
        t = threading.Thread(target=self.monitoring_loop, daemon=True)
        t.start()
        return t

if __name__ == '__main__':
    orchestrator = NFVOrchestrator('s1')
    t = orchestrator.start()
    t.join()
