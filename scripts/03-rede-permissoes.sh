#!/usr/bin/env bash
# Dia 1. Verificar o isolamento de rede e as permissões por meio de tentativas que
# devem funcionar e de tentativas que devem ser recusadas.
source "$(dirname "$0")/comum.sh"
gravar_em 04-rede
kubectl apply -f k8s/testes/intruso.yaml >/dev/null
kubectl wait -n servico --for=condition=Ready pod/intruso --timeout=60s >/dev/null
# Aguardar a programação das regras do novo pod no agente de rede.
sleep 5
nota "Fluxo permitido, da API para o banco"
executar "kubectl exec -n servico deploy/api -- nc -zv -w 3 banco 5432"
nota "Fluxo recusado, de um pod sem o rótulo da API para o banco"
executar "kubectl exec -n servico intruso -- nc -zv -w 3 banco 5432 || echo 'sem conexão'"
# Atribuir o rótulo ao mesmo pod. A conexão deve abrir, o que comprova que a recusa
# anterior decorreu da política, e não de falha do banco ou do DNS.
nota "Controle, mesmo pod após receber o rótulo da API"
executar kubectl label pod intruso app=api -n servico
sleep 5
executar "kubectl exec -n servico intruso -- nc -zv -w 3 banco 5432"
nota "Fluxo recusado, da API para a internet"
executar "kubectl exec -n servico deploy/api -- nc -zv -w 3 1.1.1.1 443 || echo 'sem conexão'"
# Repetir em um namespace sem políticas para confirmar que o cluster acessa a internet.
nota "Controle, mesmo destino a partir de um namespace sem políticas"
kubectl run controle -n default --image=nginxinc/nginx-unprivileged:1.29.8-alpine --command -- sleep 300 >/dev/null
kubectl wait -n default --for=condition=Ready pod/controle --timeout=60s >/dev/null
executar "kubectl exec -n default controle -- nc -zv -w 3 1.1.1.1 443"
kubectl delete pod intruso -n servico --now >/dev/null
kubectl delete pod controle -n default --now >/dev/null

gravar_em 05-permissoes
ID="--as=ana --as-group=equipe-servico"
nota "Integrante da equipe-servico"
executar "kubectl auth can-i patch deployments -n servico $ID"
executar "kubectl auth can-i get secrets -n servico $ID"
executar "kubectl auth can-i patch deployments -n kube-system $ID"
executar "kubectl get secret banco -n servico $ID"
nota "Pod privilegiado em namespace com perfil restrito"
executar kubectl apply -f k8s/testes/pod-privilegiado.yaml
