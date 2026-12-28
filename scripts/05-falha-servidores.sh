#!/usr/bin/env bash
# Dia 2. Desligar um servidor, com maioria preservada, e depois um segundo, sem
# maioria, para observar o que cada perda interrompe.
source "$(dirname "$0")/comum.sh"
gravar_em 07-falha-servidores
# Fechar a mensagem de estado em uma função, pois ela se repete em cada situação.
situacao() {
  executar "kubectl get --raw=/readyz --request-timeout=8s"
  executar "curl -s -m 3 http://localhost:8090"
}
nota "Um servidor desligado, dois de três membros do etcd"
executar docker stop k3d-$CLUSTER-server-2
# O plano de controle marca o nó como NotReady após cerca de 40 s sem notícias dele.
for _ in $(seq 70); do
  kubectl get node k3d-$CLUSTER-server-2 --no-headers | grep -q NotReady && break
  sleep 1
done
situacao
executar kubectl get nodes
nota "Dois servidores desligados, um de três membros do etcd"
executar docker stop k3d-$CLUSTER-server-1
sleep 15
situacao
nota "Servidores religados"
executar docker start k3d-$CLUSTER-server-1 k3d-$CLUSTER-server-2
sleep 10
aguardar_nos
situacao
executar kubectl get nodes
