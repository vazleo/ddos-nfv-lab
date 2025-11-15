#!/usr/bin/env python3
import subprocess
import time
import json
from collections import defaultdict
from datetime import datetime
import threading

class MitigatorVNF:
    def __init__(self, pcap_interface='eth0', threshold_pps=30000):
        self.interface = pcap_interface
        self.threshold = threshold_pps
        self.packet_counts = defaultdict(int)
        self.running = True
        self.suspicious_ips = {}
    
    def execute(self, cmd):
        """Executa comando shell"""
        try:
            result = subprocess.run(cmd, shell=True, capture_output=True, text=True, timeout=5)
            return result.returncode == 0
        except:
            return False
    
    def start_packet_capture(self):
        """Inicia captura de tráfego com tshark"""
        print(f"[MITIGATOR {datetime.now()}] Iniciando captura em {self.interface}")
        
        cmd = f"""
        tshark -i {self.interface} -n \
        -T fields -e ip.src -e tcp.flags -e frame.len \
        -E separator=',' -E quote=d -E occurrence=f \
        2>/dev/null
        """
        
        try:
            proc = subprocess.Popen(cmd, shell=True, stdout=subprocess.PIPE, 
                                   stderr=subprocess.PIPE, text=True, bufsize=1)
            self.process_stream(proc)
        except Exception as e:
            print(f"[MITIGATOR] Erro: {e}")
    
    def process_stream(self, proc):
        """Processa stream de pacotes em tempo real"""
        packet_window = defaultdict(lambda: {'count': 0, 'bytes': 0})
        window_start = time.time()
        
        for line in proc.stdout:
            if not self.running:
                break
            
            try:
                parts = line.strip().split(',')
                if len(parts) < 3:
                    continue
                
                src_ip = parts[0]
                flags = parts[1] if len(parts) > 1 else ""
                pkt_len = int(parts[2]) if len(parts) > 2 else 0
                
                packet_window[src_ip]['count'] += 1
                packet_window[src_ip]['bytes'] += pkt_len
                
                # Janela de 1 segundo
                elapsed = time.time() - window_start
                if elapsed >= 1.0:
                    self.analyze_window(packet_window, elapsed)
                    packet_window = defaultdict(lambda: {'count': 0, 'bytes': 0})
                    window_start = time.time()
                    
            except Exception as e:
                pass
    
    def analyze_window(self, data, window_size):
        """Analisa dados da janela"""
        for ip, stats in data.items():
            pps = stats['count'] / window_size
            bps = (stats['bytes'] * 8) / window_size
            
            if pps > self.threshold:
                print(f"[MITIGATOR] ALERTA! {ip}: {pps:.0f} pps ({bps/1e6:.2f} Mbps)")
                self.mitigate_ip(ip)
            
            if ip in self.suspicious_ips:
                self.suspicious_ips[ip]['count'] += stats['count']
                self.suspicious_ips[ip]['bytes'] += stats['bytes']
    
    def mitigate_ip(self, attacker_ip):
        """Aplica mitigação para IP"""
        if attacker_ip in self.suspicious_ips:
            if self.suspicious_ips[attacker_ip]['blocked']:
                return
        
        print(f"[MITIGATOR] Bloqueando {attacker_ip}")
        
        # Bloqueia via iptables
        self.execute(f"iptables -I FORWARD 1 -s {attacker_ip} -j DROP")
        
        # Rate limit
        self.execute(f"iptables -I FORWARD 2 -s {attacker_ip} -m limit --limit 100/s -j ACCEPT")
        
        self.suspicious_ips[attacker_ip] = {
            'blocked': True,
            'count': 0,
            'bytes': 0,
            'timestamp': datetime.now()
        }
    
    def unblock_ip(self, ip_addr):
        """Remove bloqueio após periodo"""
        print(f"[MITIGATOR] Desbloqueando {ip_addr}")
        self.execute(f"iptables -D FORWARD -s {ip_addr} -j DROP")
        self.execute(f"iptables -D FORWARD -s {ip_addr} -m limit --limit 100/s -j ACCEPT")
        del self.suspicious_ips[ip_addr]
    
    def unblock_thread(self):
        """Thread para remover bloqueios após 60 segundos"""
        while self.running:
            now = datetime.now()
            for ip, data in list(self.suspicious_ips.items()):
                if (now - data['timestamp']).seconds > 60:
                    self.unblock_ip(ip)
            time.sleep(10)
    
    def start(self):
        """Inicia threads do mitigador"""
        t1 = threading.Thread(target=self.start_packet_capture, daemon=True)
        t2 = threading.Thread(target=self.unblock_thread, daemon=True)
        
        t1.start()
        t2.start()
        
        try:
            while True:
                time.sleep(1)
        except KeyboardInterrupt:
            print("\n[MITIGATOR] Parando...")
            self.running = False
            t1.join(timeout=2)
            t2.join(timeout=2)

if __name__ == '__main__':
    import argparse
    
    parser = argparse.ArgumentParser()
    parser.add_argument('--interface', default='eth0')
    parser.add_argument('--threshold', type=int, default=30000)
    
    args = parser.parse_args()
    
    mitigation = MitigatorVNF(args.interface, args.threshold)
    mitigation.start()
