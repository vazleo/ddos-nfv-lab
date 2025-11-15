#!/usr/bin/env python3
import csv
import matplotlib.pyplot as plt
import argparse
from datetime import datetime

class ResultPlotter:
    def __init__(self, csv_file):
        self.data = self.load_csv(csv_file)
    
    def load_csv(self, filename):
        """Carrega dados do CSV"""
        data = {
            'timestamp': [],
            'latency': [],
            'cpu': [],
            'throughput': [],
            'packet_loss': [],
            'vnfs': [],
            'dropped': []
        }
        
        try:
            with open(filename, 'r') as f:
                reader = csv.DictReader(f)
                for row in reader:
                    data['timestamp'].append(row['timestamp'])
                    data['latency'].append(float(row['latency_ms']))
                    data['cpu'].append(float(row['cpu_percent']))
                    data['throughput'].append(float(row['throughput_mbps']))
                    data['packet_loss'].append(float(row['packet_loss_percent']))
                    data['vnfs'].append(int(row['num_vnfs']))
                    data['dropped'].append(int(row['dropped_packets']))
        except Exception as e:
            print(f"Erro ao ler {filename}: {e}")
        
        return data
    
    def plot_all(self, output='results.png'):
        """Cria gráficos"""
        fig, axes = plt.subplots(3, 2, figsize=(14, 10))
        fig.suptitle('DDoS Defense with NFV - Metrics', fontsize=16)
        
        x = range(len(self.data['timestamp']))
        
        # Latência
        axes[0, 0].plot(x, self.data['latency'], 'b-', linewidth=2)
        axes[0, 0].set_title('Latência (ms)')
        axes[0, 0].set_ylabel('ms')
        axes[0, 0].grid(True)
        
        # CPU
        axes[0, 1].plot(x, self.data['cpu'], 'r-', linewidth=2)
        axes[0, 1].set_title('CPU Usage (%)')
        axes[0, 1].set_ylabel('%')
        axes[0, 1].grid(True)
        
        # Throughput
        axes[1, 0].plot(x, self.data['throughput'], 'g-', linewidth=2)
        axes[1, 0].set_title('Throughput (Mbps)')
        axes[1, 0].set_ylabel('Mbps')
        axes[1, 0].grid(True)
        
        # Packet Loss
        axes[1, 1].plot(x, self.data['packet_loss'], 'm-', linewidth=2)
        axes[1, 1].set_title('Packet Loss (%)')
        axes[1, 1].set_ylabel('%')
        axes[1, 1].grid(True)
        
        # VNFs Ativas
        axes[2, 0].plot(x, self.data['vnfs'], 'c-', linewidth=2, marker='o')
        axes[2, 0].set_title('Active VNFs')
        axes[2, 0].set_ylabel('Count')
        axes[2, 0].grid(True)
        
        # Pacotes Descartados
        axes[2, 1].plot(x, self.data['dropped'], 'orange', linewidth=2)
        axes[2, 1].set_title('Dropped Packets')
        axes[2, 1].set_ylabel('Count')
        axes[2, 1].grid(True)
        
        plt.tight_layout()
        plt.savefig(output, dpi=150)
        print(f"[PLOT] Gráfico salvo em: {output}")
        
        # Estatísticas
        self.print_statistics()
    
    def print_statistics(self):
        """Imprime estatísticas"""
        print("\n===== ESTATÍSTICAS =====")
        print(f"Latência média: {sum(self.data['latency'])/len(self.data['latency']):.2f}ms")
        print(f"Latência máxima: {max(self.data['latency']):.2f}ms")
        print(f"CPU média: {sum(self.data['cpu'])/len(self.data['cpu']):.2f}%")
        print(f"CPU máxima: {max(self.data['cpu']):.2f}%")
        print(f"Throughput médio: {sum(self.data['throughput'])/len(self.data['throughput']):.2f} Mbps")
        print(f"Perda de pacotes média: {sum(self.data['packet_loss'])/len(self.data['packet_loss']):.2f}%")
        print(f"VNFs máximas: {max(self.data['vnfs'])}")

if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('csv_file', help='CSV com métricas')
    parser.add_argument('-o', '--output', default='results.png', help='Arquivo de saída')
    
    args = parser.parse_args()
    
    plotter = ResultPlotter(args.csv_file)
    plotter.plot_all(args.output)
