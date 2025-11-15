#!/bin/bash

set -e

RESULTS_DIR="./results"
mkdir -p $RESULTS_DIR
# 
echo "========================================="
echo "Executando Todos os Cenários de Teste"
echo "========================================="
echo "Início: $(date)"
echo ""

# Scenario 1: Baseline
echo "[TESTE 1/3] Cenário Baseline (Firewall Fixo)..."
if [ -f "tests/test_scenario_1.sh" ]; then
    bash tests/test_scenario_1.sh
    cp -r results_scenario1 $RESULTS_DIR/ 2>/dev/null || true
else
    echo "[ERRO] tests/test_scenario_1.sh não encontrado"
fi

echo ""
sleep 15
echo ""

# Scenario 2: Multi-VNF Static
echo "[TESTE 2/3] Cenário Multi-VNF Estático..."
if [ -f "tests/test_scenario_2.sh" ]; then
    bash tests/test_scenario_2.sh
    cp -r results_scenario2 $RESULTS_DIR/ 2>/dev/null || true
else
    echo "[ERRO] tests/test_scenario_2.sh não encontrado"
fi

echo ""
sleep 15
echo ""

# Scenario 3: Auto-Scaling
echo "[TESTE 3/3] Cenário Auto-Scaling..."
if [ -f "tests/test_scenario_3.sh" ]; then
    bash tests/test_scenario_3.sh
    cp -r results_scenario3 $RESULTS_DIR/ 2>/dev/null || true
else
    echo "[ERRO] tests/test_scenario_3.sh não encontrado"
fi

echo ""
echo "========================================="
echo "Consolidando Resultados..."
echo "========================================="

# Cria relatório consolidado
cat > $RESULTS_DIR/CONSOLIDATED_REPORT.txt << 'EOF'
╔════════════════════════════════════════════╗
║   DDoS Defense with NFV - Test Report      ║
╚════════════════════════════════════════════╝

EOF

echo "Data de Execução: $(date)" >> $RESULTS_DIR/CONSOLIDATED_REPORT.txt
echo "" >> $RESULTS_DIR/CONSOLIDATED_REPORT.txt

# Processa resultados de cada cenário
for scenario in scenario1 scenario2 scenario3; do
    if [ -d "$RESULTS_DIR/results_$scenario" ]; then
        echo "▸ Cenário $scenario detectado"
        if [ -f "$RESULTS_DIR/results_$scenario/metrics.csv" ]; then
            echo "  → Métricas coletadas"
        fi
        if [ -f "$RESULTS_DIR/results_$scenario/report.txt" ]; then
            echo "" >> $RESULTS_DIR/CONSOLIDATED_REPORT.txt
            echo "═ Cenário $scenario ═" >> $RESULTS_DIR/CONSOLIDATED_REPORT.txt
            cat "$RESULTS_DIR/results_$scenario/report.txt" >> $RESULTS_DIR/CONSOLIDATED_REPORT.txt
            echo "" >> $RESULTS_DIR/CONSOLIDATED_REPORT.txt
        fi
    fi
done

# Gera gráficos
echo ""
echo "Gerando gráficos..."

for scenario in scenario1 scenario2 scenario3; do
    if [ -f "$RESULTS_DIR/results_$scenario/metrics.csv" ]; then
        echo "→ Processando $scenario..."
        python3 metrics/plot_results.py "$RESULTS_DIR/results_$scenario/metrics.csv" \
            -o "$RESULTS_DIR/results_$scenario/graph.png" 2>/dev/null || true
    fi
done

echo ""
echo "========================================="
echo "✓ Testes Finalizados!"
echo "========================================="
echo ""
echo "Resultados salvos em: $RESULTS_DIR/"
echo "Relatório consolidado: $RESULTS_DIR/CONSOLIDATED_REPORT.txt"
echo ""
echo "Para visualizar gráficos:"
for scenario in scenario1 scenario2 scenario3; do
    if [ -f "$RESULTS_DIR/results_$scenario/graph.png" ]; then
        echo "  • $RESULTS_DIR/results_$scenario/graph.png"
    fi
done
echo ""
echo "Fim: $(date)"
