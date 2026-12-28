#!/usr/bin/env bash
# Dia 2. Publicar uma imagem inexistente, observar a contenção e desfazer.
source "$(dirname "$0")/comum.sh"
gravar_em 09-versao-defeituosa
kubectl rollout status deployment/api -n servico --timeout=60s >/dev/null
executar kubectl set image deployment/api api=nginxinc/nginx-unprivileged:0.0.0 -n servico
executar kubectl rollout status deployment/api -n servico --timeout=20s
executar kubectl get pods -n servico -l app=api
executar "curl -s http://localhost:8090"
executar kubectl rollout undo deployment/api -n servico
executar kubectl rollout status deployment/api -n servico --timeout=60s
