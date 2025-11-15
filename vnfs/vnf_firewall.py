#!/usr/bin/env python3
import subprocess
import sys
import argparse
from datetime import datetime

class FirewallVNF:
    def __init__(self, interface='eth0', rate_limit_pps=50000):
        self.interface = interface
        self.rate_limit_pps = rate_limit_pps
        self.rules = []
    
    def execute(self, cmd):
        """Executa comando com privilégios"""
        try:
            result = subprocess.run(cmd, shell=True, capture_output=True, text=True)
            return result.returncode == 0
        except Exception as e:
            print(f"[FW] Erro: {e}")
            return False
    
    def init_firewall(self):
        """Limpa e inicializa firewall"""
        print(f"[FW {datetime.now()}] Inicializando firewall em {self.interface}")
        
        self.execute("iptables -F")
        self.execute("iptables -X")
        self.execute("iptables -Z")
        self.execute("iptables -P INPUT ACCEPT")
        self.execute("iptables -P FORWARD ACCEPT")
        self.execute("iptables -P OUTPUT ACCEPT")
        
        # Habilita forwarding
        self.execute("sysctl -w net.ipv4.ip_forward=1")
    
    def add_rate_limit(self):
        """Rate limiting com tc"""
        print(f"[FW] Aplicando rate limit: {self.rate_limit_pps} pps")
        
        self.execute(f"tc qdisc del dev {self.interface} root 2>/dev/null")
        self.execute(f"tc qdisc add dev {self.interface} root handle 1: htb default 10")
        self.execute(f"tc class add dev {self.interface} parent 1: classid 1:10 htb rate {self.rate_limit_pps}kbit")
        self.execute(f"tc filter add dev {self.interface} parent 1: protocol ip prio 1 u32 match ip src 0.0.0.0/0 flowid 1:10")
    
    def block_syn_flood(self, threshold=50000):
        """Detecta e bloqueia SYN flood"""
        print(f"[FW] Proteção SYN Flood: {threshold} pps")
        
        self.execute(f"iptables -A FORWARD -p tcp --syn -m limit --limit {threshold}/s --limit-burst 100 -j ACCEPT")
        self.execute("iptables -A FORWARD -p tcp --syn -j DROP")
    
    def block_udp_flood(self, threshold=50000):
        """Detecta e bloqueia UDP flood"""
        print(f"[FW] Proteção UDP Flood: {threshold} pps")
        
        self.execute(f"iptables -A FORWARD -p udp -m limit --limit {threshold}/s --limit-burst 100 -j ACCEPT")
        self.execute("iptables -A FORWARD -p udp -j DROP")
    
    def whitelist_client(self, client_ip):
        """Whitelist para clientes legítimos"""
        print(f"[FW] Adicionando à whitelist: {client_ip}")
        self.execute(f"iptables -I FORWARD 1 -s {client_ip} -j ACCEPT")
        self.rules.append(('whitelist', client_ip))
    
    def blacklist_attacker(self, attacker_ip):
        """Blacklist para atacantes"""
        print(f"[FW] Bloqueando: {attacker_ip}")
        self.execute(f"iptables -A FORWARD -s {attacker_ip} -j DROP")
        self.rules.append(('blacklist', attacker_ip))
    
    def show_stats(self):
        """Mostra estatísticas"""
        result = subprocess.run("iptables -L -n -v", shell=True, capture_output=True, text=True)
        print("[FW Stats]")
        print(result.stdout)

if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('--interface', default='eth0')
    parser.add_argument('--rate-limit', type=int, default=50000)
    parser.add_argument('--action', choices=['init', 'syn', 'udp', 'whitelist', 'blacklist', 'stats'])
    parser.add_argument('--ip')
    
    args = parser.parse_args()
    
    fw = FirewallVNF(args.interface, args.rate_limit)
    
    if args.action == 'init':
        fw.init_firewall()
        fw.add_rate_limit()
    elif args.action == 'syn':
        fw.block_syn_flood()
    elif args.action == 'udp':
        fw.block_udp_flood()
    elif args.action == 'whitelist':
        if args.ip:
            fw.whitelist_client(args.ip)
    elif args.action == 'blacklist':
        if args.ip:
            fw.blacklist_attacker(args.ip)
    elif args.action == 'stats':
        fw.show_stats()
