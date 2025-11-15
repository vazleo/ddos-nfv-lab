#!/usr/bin/env python3
import subprocess
import time
import csv
import json
import threading
from datetime import datetime
from collections import deque

class MetricsCollector:
    def __init__(self, output_file='metrics.csv'):
        self.output_file = output_file
        self.running = True
        self.metrics = deque()
        self.csv_file = open(output_file, 'w', newline='')
        self.csv_writer = csv.writer(self.csv_file)
        self.csv_writer.writerow(['timestamp', 'latency_ms', 'cpu_percent', 'throughput_mbps', 
                                 'packet_loss_percent', 'num_vnfs', 'dropped_packets'])
    
    def get_latency(self, target_ip='10.0.0.10'):
        """Ping latency"""
        try:
            result = subprocess.run(f"ping -c 1 -W 1 {target_ip} | tail -1 | awk -F'/' '{{print $5}}'",
                                   shell=True, capture_output=True, text=True, timeout=2)
            return float(result.stdout.strip()) if result.stdout.strip() else 0
        except:
            return 0
    
    def get_cpu_usage(self):
        """CPU do sistema"""
        try:
            result = subprocess.run("top -bn1 | grep 'Cpu(s)' | awk '{print $2}'",
                                   shell=True, capture_output=True, text=True)
            cpu_str = result.stdout.strip().replace('%us', '')
            return float(cpu_str) if cpu_str else 0
        except:
            return 0
    
    def get_throughput(self, target_ip='10.0.0.10'):
        """Throughput com iperf3"""
        try:
            result = subprocess.run(f"timeout 1 iperf3 -c {target_ip} -p 5201 -t 1 -J 2>/dev/null | jq '.end.sum_received.bits_per_second'",
                                   shell=True, capture_output=True, text=True)
            bps = float(result.stdout.strip()) if result.stdout.strip() else 0
            return bps / 1e6
        except:
            return 0
    
    def get_packet_loss(self, target_ip='10.0.0.10'):
        """Packet loss do ping"""
        try:
            result = subprocess.run(f"ping -c 10 -W 1 {target_ip} | tail -2 | head -1 | awk '{{print $6}}'",
                                   shell=True, capture_output=True, text=True)
            loss_str = result.stdout.strip().replace('%', '')
            return float(loss_str) if loss_str else 0
        except:
            return 0
    
    def get_active_vnfs(self):
        """Número de VNFs ativas"""
        try:
            result = subprocess.run("docker ps | grep vnf_ | wc -l",
                                   shell=True, capture_output=True, text=True)
            return int(result.stdout.strip()) or 0
        except:
            return 0
    
    def get_dropped_packets(self):
        """Pacotes descartados"""
        try:
            result = subprocess.run("cat /proc/net/snmp | grep Ip | awk '{print $16}' | tail -1",
                                   shell=True, capture_output=True, text=True)
            return int(result.stdout.strip()) or 0
        except:
            return 0
    
    def collect(self):
        """Coleta todas as métricas"""
        while self.running:
            try:
                latency = self.get_latency()
                cpu = self.get_cpu_usage()
                throughput = self.get_throughput()
                packet_loss = self.get_packet_loss()
                vnfs = self.get_active_vnfs()
                dropped = self.get_dropped_packets()
                
                timestamp = datetime.now().isoformat()
                
                self.csv_writer.writerow([
                    timestamp, 
                    f"{latency:.2f}",
                    f"{cpu:.2f}",
                    f"{throughput:.2f}",
                    f"{packet_loss:.2f}",
                    vnfs,
                    dropped
                ])
                self.csv_file.flush()
                
                print(f"[METRICS] {timestamp} | LAT: {latency:.1f}ms | CPU: {cpu:.1f}% | THR: {throughput:.2f}Mb/s | LOSS: {packet_loss:.1f}% | VNFs: {vnfs}")
                
                time.sleep(1)
            except KeyboardInterrupt:
                break
            except Exception as e:
                print(f"[METRICS] Erro: {e}")
                time.sleep(1)
    
    def stop(self):
        """Para coleta"""
        self.running = False
        self.csv_file.close()

if __name__ == '__main__':
    import argparse
    
    parser = argparse.ArgumentParser()
    parser.add_argument('-o', '--output', default='metrics.csv')
    parser.add_argument('-t', '--target', default='10.0.0.10')
    
    args = parser.parse_args()
    
    collector = MetricsCollector(args.output)
    
    try:
        collector.collect()
    except KeyboardInterrupt:
        collector.stop()
        print(f"\n[METRICS] Salvo em: {args.output}")
