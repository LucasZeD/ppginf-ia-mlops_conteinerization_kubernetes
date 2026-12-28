#!/usr/bin/env bash
# Dia 2. Esvaziar os agentes, um por vez, e medir as duas APIs durante o processo.
source "$(dirname "$0")/comum.sh"
gravar_em 08-manutencao-nos
kubectl apply -f k8s/testes/sem-praticas.yaml >/dev/null
kubectl rollout status deployment/api -n sem-praticas --timeout=60s >/dev/null
# Iniciar a medição somente após vinte respostas seguidas de cada API. Sem essa espera,
# falhas da instalação seriam contadas como falhas da manutenção.
for porta in 8090 8091; do
  seguidas=0
  for _ in $(seq 300); do
    if curl -sf -m 1 http://localhost:$porta >/dev/null; then seguidas=$((seguidas + 1)); else seguidas=0; fi
    [ "$seguidas" -ge 20 ] && break
    sleep 0.1
  done
  [ "$seguidas" -ge 20 ] || { echo "API da porta $porta instável, medição cancelada" >&2; exit 1; }
done
python scripts/medir.py output/disponibilidade-drain.csv output/.parar > output/.resumo &
sleep 5
for n in 0 1 2; do
  # Bloquear novos pods no nó e remover os existentes, respeitando o PDB.
  executar kubectl drain k3d-$CLUSTER-agent-$n --ignore-daemonsets --delete-emptydir-data --timeout=120s
  # Representar a janela de manutenção do nó antes de devolvê-lo ao cluster.
  sleep 5
  executar kubectl uncordon k3d-$CLUSTER-agent-$n
  kubectl rollout status deployment/api -n servico --timeout=60s >/dev/null
done
sleep 3
touch output/.parar; wait
nota "Resultado da medição durante a manutenção dos três agentes"
cat output/.resumo | tee -a "$SAIDA"; rm -f output/.resumo
