#!/usr/bin/env python3
from mininet.net import Mininet
from mininet.node import OVSSwitch, Node
from mininet.link import TCLink
from mininet.cli import CLI
from mininet.log import setLogLevel, info
import subprocess
import time
import os

class VNFContainer(Node):
    """Classe para VNFs rodando como containers"""
    def __init__(self, name, image, *args, **kwargs):
        self.image = image
        self.container_id = None
        super().__init__(name, *args, **kwargs)
    
    def start(self):
        """Inicia container Docker"""
        cmd = f"docker run -d --name {self.name} --network=host {self.image} tail -f /dev/null"
        self.container_id = subprocess.check_output(cmd, shell=True).decode().strip()
        info(f"[VNF] {self.name} iniciado com ID: {self.container_id}\n")
    
    def stop(self):
        """Para container"""
        if self.container_id:
            os.system(f"docker stop {self.container_id} 2>/dev/null")
            os.system(f"docker rm {self.container_id} 2>/dev/null")

def create_topology():
    net = Mininet(switch=OVSSwitch, link=TCLink)
    
    # Hosts
    server = net.addHost('server', ip='10.0.0.10/24')
    client = net.addHost('client', ip='10.0.0.20/24')
    attacker_syn = net.addHost('attacker_syn', ip='10.0.0.30/24')
    attacker_udp = net.addHost('attacker_udp', ip='10.0.0.31/24')
    attacker_http = net.addHost('attacker_http', ip='10.0.0.32/24')
    
    # Switch
    s1 = net.addSwitch('s1')
    
    # VNFs (containers)
    vnf_fw1 = net.addHost('vnf_fw1', ip='10.0.0.100/24', cls=Node)
    vnf_fw2 = net.addHost('vnf_fw2', ip='10.0.0.101/24', cls=Node)
    vnf_ids = net.addHost('vnf_ids', ip='10.0.0.102/24', cls=Node)
    vnf_mitigator = net.addHost('vnf_mitigator', ip='10.0.0.103/24', cls=Node)
    
    # Links
    net.addLink(server, s1, bw=100)
    net.addLink(client, s1, bw=100)
    net.addLink(attacker_syn, s1, bw=100)
    net.addLink(attacker_udp, s1, bw=100)
    net.addLink(attacker_http, s1, bw=100)
    net.addLink(vnf_fw1, s1, bw=100)
    net.addLink(vnf_fw2, s1, bw=100)
    net.addLink(vnf_ids, s1, bw=100)
    net.addLink(vnf_mitigator, s1, bw=100)
    
    return net

if __name__ == '__main__':
    setLogLevel('info')
    net = create_topology()
    net.start()
    
    info("\n[Topologia] Sistema iniciado. Digite 'exit' para sair.\n")
    CLI(net)
    
    net.stop()
