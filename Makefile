.PHONY: setup test quick clean monitor orchestrate help

help:
	@echo "DDoS Defense NFV - Makefile"
	@echo ""
	@echo "Targets:"
	@echo "  make setup         - Instala dependências"
	@echo "  make test          - Executa todos os 3 cenários"
	@echo "  make quick         - Teste rápido (5 min)"
	@echo "  make topology      - Inicia Mininet"
	@echo "  make monitor       - Coleta de métricas"
	@echo "  make orchestrate   - Auto-scaling"
	@echo "  make attack-syn    - SYN Flood"
	@echo "  make attack-udp    - UDP Flood"
	@echo "  make attack-http   - HTTP Flood"
	@echo "  make clean         - Remove resultados"
	@echo ""

setup:
	sudo bash setup.sh

test:
	sudo bash run_all_tests.sh

quick:
	sudo bash quick_test.sh

topology:
	sudo bash start_mininet_topology.sh

monitor:
	sudo bash start_monitoring.sh

orchestrate:
	sudo bash start_orchestrator.sh

attack-syn:
	sudo python3 attacks/syn_flood.py 10.0.0.10 -p 80 -d 60 -r 20000

attack-udp:
	sudo python3 attacks/udp_flood.py 10.0.0.10 -p 53 -d 60 -r 15000

attack-http:
	sudo bash attacks/http_flood.sh "http://10.0.0.10/" 60 50 5000

clean:
	rm -rf results/ results_scenario* metrics_live/ *.csv *.png
	docker stop $$(docker ps | grep vnf_ | awk '{print $$1}') 2>/dev/null || true
	sudo mn -c 2>/dev/null || true

plot:
	@if [ -f "results_scenario1/metrics.csv" ]; then \
		python3 metrics/plot_results.py results_scenario1/metrics.csv -o results_scenario1/graph.png; \
	fi
	@if [ -f "results_scenario2/metrics.csv" ]; then \
		python3 metrics/plot_results.py results_scenario2/metrics.csv -o results_scenario2/graph.png; \
	fi
	@if [ -f "results_scenario3/metrics.csv" ]; then \
		python3 metrics/plot_results.py results_scenario3/metrics.csv -o results_scenario3/graph.png; \
	fi
