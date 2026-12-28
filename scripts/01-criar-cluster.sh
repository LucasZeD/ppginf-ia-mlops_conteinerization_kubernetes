#!/usr/bin/env bash
# Dias 0 e 1. Criar o cluster descrito em k8s/dia0-projeto/cluster.yaml.
source "$(dirname "$0")/comum.sh"
gravar_em 01-cluster
executar "k3d cluster create --config k8s/dia0-projeto/cluster.yaml 2>&1 | grep INFO"
k3d kubeconfig get "$CLUSTER" > "$KUBECONFIG"
aguardar_nos
# Conferir papéis, zonas e versão dos seis nós.
executar kubectl get nodes -L topology.kubernetes.io/zone
# Confirmar a integridade do etcd e a cifragem dos Secrets.
executar "kubectl get --raw='/readyz?verbose' | grep -E 'etcd|readyz'"
executar docker exec k3d-$CLUSTER-server-0 k3s secrets-encrypt status
