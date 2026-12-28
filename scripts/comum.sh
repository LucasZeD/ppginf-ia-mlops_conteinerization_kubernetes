# Reunir as funções usadas por todos os roteiros. Carregar com "source".
cd "$(dirname "${BASH_SOURCE[0]}")/.." || exit 1
# Usar um kubeconfig exclusivo para não alterar o acesso a outros clusters. Manter o
# caminho relativo, que funciona tanto no Linux quanto no Git Bash.
export KUBECONFIG=kubeconfig-praticas
# Impedir que o Git Bash converta caminhos de contêiner em caminhos do Windows.
export MSYS_NO_PATHCONV=1
CLUSTER=praticas
mkdir -p output

# Definir o arquivo que recebe a saída da etapa e iniciar seu conteúdo.
gravar_em() { SAIDA="output/$1.txt"; : > "$SAIDA"; }
# Escrever uma observação no arquivo de saída.
nota() { echo "# $*" | tee -a "$SAIDA"; }
# Mostrar o comando, executar e gravar a saída. Os testes de recusa retornam erro
# por definição, portanto a função não interrompe o roteiro.
executar() {
  echo "\$ $*" | tee -a "$SAIDA"
  # Retirar os códigos de cor para manter o arquivo legível.
  eval "$*" 2>&1 | sed 's/\x1b\[[0-9;]*m//g' | tee -a "$SAIDA"
  echo | tee -a "$SAIDA"
}
# Aguardar a API e todos os nós. Exigir cinco consultas seguidas com sucesso, pois a
# API pode responder uma vez e voltar a falhar enquanto o etcd elege um líder.
aguardar_nos() {
  local seguidas=0
  for _ in $(seq 120); do
    if kubectl get --raw=/readyz --request-timeout=3s >/dev/null 2>&1 &&
      kubectl wait --for=condition=Ready nodes --all --timeout=2s >/dev/null 2>&1; then
      seguidas=$((seguidas + 1))
      [ "$seguidas" -ge 5 ] && return 0
    else
      seguidas=0
    fi
    sleep 1
  done
  echo "Cluster indisponível após a espera" >&2
  return 1
}
