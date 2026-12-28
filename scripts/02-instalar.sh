#!/usr/bin/env bash
# Dia 1. Instalar o serviço de forma declarativa e conferir o overlay da nuvem.
source "$(dirname "$0")/comum.sh"
gravar_em 02-instalacao
# Baixar as imagens em todos os agentes, em paralelo, para que o tempo de download
# não afete as medições das etapas seguintes.
for n in 0 1 2; do
  docker exec k3d-$CLUSTER-agent-$n sh -c \
    'crictl pull nginxinc/nginx-unprivileged:1.29.8-alpine && crictl pull postgres:16-alpine' >/dev/null &
done
wait
# Criar o namespace e gerar a senha no momento da instalação, fora do Git.
kubectl apply -f k8s/dia1-instalacao/base/namespace.yaml
kubectl get secret banco -n servico >/dev/null 2>&1 ||
  kubectl create secret generic banco -n servico --from-literal=senha="$(openssl rand -hex 16)"
executar kubectl apply -k k8s/dia1-instalacao/on-premises
executar kubectl rollout status deployment/api -n servico --timeout=180s
executar kubectl rollout status statefulset/banco -n servico --timeout=180s
executar kubectl get pods -n servico -o wide
executar kubectl get service,pdb,resourcequota,pvc -n servico
executar "for i in 1 2 3 4; do curl -s http://localhost:8090; done"
# Comparar os overlays. Somente classe de armazenamento e Service devem mudar.
gravar_em 03-overlays
executar "diff <(kubectl kustomize k8s/dia1-instalacao/on-premises) <(kubectl kustomize k8s/dia1-instalacao/nuvem)"
