#!/usr/bin/env bash
# Dia 2. Copiar o etcd, apagar o namespace do serviço e restaurar o cluster.
source "$(dirname "$0")/comum.sh"
gravar_em 10-copia-restauracao
S=k3d-$CLUSTER-server
IMAGEM=$(docker inspect -f '{{.Config.Image}}' $S-0)
aguardar_nos || exit 1
NOME=antes-$(date +%H%M%S)
executar "docker exec $S-0 k3s etcd-snapshot save --name $NOME 2>&1 | grep -oE 'Snapshot .* saved|level=fatal.*'"
# Interromper se a cópia não existir. Excluir dados sem cópia seria irreversível.
ARQUIVO=$(docker exec $S-0 sh -c "ls /var/lib/rancher/k3s/server/db/snapshots/$NOME* 2>/dev/null")
[ -n "$ARQUIVO" ] || { echo "Cópia não encontrada, etapa interrompida" >&2; exit 1; }
nota "Simulação de exclusão acidental"
executar kubectl delete namespace servico --timeout=120s
executar kubectl get pods -n servico
executar "kubectl get pv -o custom-columns=RECLAIM:.spec.persistentVolumeReclaimPolicy,ESTADO:.status.phase"
nota "Restauração a partir da cópia"
# Parar todos os servidores, pois a restauração define um novo histórico do etcd.
executar docker stop $S-0 $S-1 $S-2
# Restaurar em um contêiner temporário que usa os volumes e o IP do primeiro servidor.
IP=$(docker inspect -f '{{(index .NetworkSettings.Networks "k3d-praticas").IPAMConfig.IPv4Address}}' $S-0 2>/dev/null)
TOKEN=$(docker inspect -f '{{range .Config.Env}}{{println .}}{{end}}' $S-0 | sed -n 's/^K3S_TOKEN=//p')
echo "\$ k3s server --cluster-reset --cluster-reset-restore-path=$ARQUIVO" | tee -a "$SAIDA"
docker run --rm --privileged --name restaurar --hostname $S-0 --network k3d-$CLUSTER ${IP:+--ip $IP} \
  --volumes-from $S-0 -e K3S_TOKEN="$TOKEN" "$IMAGEM" server --secrets-encryption \
  --cluster-reset --cluster-reset-restore-path="$ARQUIVO" > output/.restauracao 2>&1
grep -oE 'level=(info|fatal) msg="(Managed etcd|Restor|.*reset).*' output/.restauracao | cut -c1-220 | tee -a "$SAIDA"
# Descartar os dados dos demais servidores, que devem ingressar no etcd restaurado.
for n in 1 2; do
  docker run --rm --volumes-from $S-$n --entrypoint sh "$IMAGEM" -c 'rm -rf /var/lib/rancher/k3s/server/db/etcd'
done
# Religar um servidor por vez, pois cada ingresso altera a composição do etcd.
for n in 0 1 2; do
  executar docker start $S-$n
  sleep 12
done
aguardar_nos
kubectl rollout status deployment/api -n servico --timeout=120s
kubectl rollout status statefulset/banco -n servico --timeout=120s
executar kubectl get nodes
executar kubectl get pods,pvc -n servico
executar "kubectl exec -n servico banco-0 -- psql -U postgres -c 'SELECT * FROM experimento'"
