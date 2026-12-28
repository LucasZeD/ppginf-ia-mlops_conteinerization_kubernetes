#!/usr/bin/env bash
# Remover o cluster, os volumes e o kubeconfig da prática.
source "$(dirname "$0")/comum.sh"
k3d cluster delete "$CLUSTER"
rm -f "$KUBECONFIG"
