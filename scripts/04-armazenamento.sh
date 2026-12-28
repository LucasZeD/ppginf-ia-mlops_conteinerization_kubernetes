#!/usr/bin/env bash
# Dia 1. Gravar um registro, apagar o pod do banco e confirmar a permanência.
source "$(dirname "$0")/comum.sh"
gravar_em 06-armazenamento
SQL="kubectl exec -n servico banco-0 -- psql -U postgres -c"
executar "$SQL 'CREATE TABLE IF NOT EXISTS experimento (id int PRIMARY KEY, nome text)'"
executar "$SQL \"INSERT INTO experimento VALUES (1, 'modelo-base') ON CONFLICT DO NOTHING\""
executar kubectl delete pod banco-0 -n servico
executar kubectl rollout status statefulset/banco -n servico --timeout=120s
executar "$SQL 'SELECT * FROM experimento'"
executar "kubectl get pv -o custom-columns=RECLAIM:.spec.persistentVolumeReclaimPolicy,ESTADO:.status.phase,CLASSE:.spec.storageClassName,PVC:.spec.claimRef.name"
