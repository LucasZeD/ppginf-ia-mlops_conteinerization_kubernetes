#!/usr/bin/env bash
# Dia 2. Atualizar o k3s da série 1.35 para a 1.36, um nó por vez.
source "$(dirname "$0")/comum.sh"
gravar_em 11-atualizacao
NOVA=rancher/k3s:v1.36.8-k3s1
docker pull -q $NOVA
docker rm -f origem-k3s >/dev/null 2>&1
docker create --name origem-k3s $NOVA >/dev/null
TMP=$(mktemp -d)
docker cp origem-k3s:/bin - > "$TMP/bin.tar"
executar kubectl get nodes
executar docker exec k3d-$CLUSTER-server-0 k3s etcd-snapshot save --name pre-atualizacao
python scripts/medir.py output/disponibilidade-atualizacao.csv output/.parar > output/.resumo &
# Atualizar primeiro os servidores. O kubelet não pode ser mais novo que a API.
for no in server-0 server-1 server-2 agent-0 agent-1 agent-2; do
  NO=k3d-$CLUSTER-$no
  nota "Atualização de $no"
  kubectl drain $NO --ignore-daemonsets --delete-emptydir-data --timeout=120s >/dev/null 2>&1
  docker stop $NO >/dev/null
  # Substituir os binários com o nó parado, como no procedimento manual do k3s.
  docker cp - $NO:/ < "$TMP/bin.tar"
  docker start $NO >/dev/null
  # Seguir para o próximo nó somente quando a nova versão estiver em execução.
  for _ in $(seq 60); do
    kubectl get node $NO --no-headers 2>/dev/null | grep -q ' Ready.*v1.36' && break
    sleep 1
  done
  kubectl uncordon $NO >/dev/null
  aguardar_nos
  kubectl rollout status deployment/api -n servico --timeout=90s >/dev/null
  executar kubectl get node $NO
done
touch output/.parar; wait
docker rm origem-k3s >/dev/null; rm -rf "$TMP"
executar kubectl get nodes
executar kubectl get pods -n servico
nota "Resultado da medição durante a atualização dos seis nós"
cat output/.resumo | tee -a "$SAIDA"; rm -f output/.resumo

# Registrar a configuração e os erros do balanceador do k3d, que explicam a duração
# das interrupções medidas nas etapas 06 e 09.
gravar_em 12-balanceador
executar "docker exec k3d-$CLUSTER-serverlb cat /etc/nginx/nginx.conf | grep 'server k3d.*30081'"
nota "Erros agrupados por tipo e porta. 30080 com as práticas, 30081 sem elas"
executar "docker logs k3d-$CLUSTER-serverlb 2>&1 | grep -E '\[(error|warn)\].*:3008' | sed -E 's/.*\*[0-9]+ //; s/ while.*server: 0.0.0.0:/ | porta /; s/, upstream.*//' | sort | uniq -c"
