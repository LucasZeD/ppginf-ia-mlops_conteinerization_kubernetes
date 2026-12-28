# Boas práticas para Kubernetes nos Dias 0, 1 e 2

Proposta de boas práticas para projetar, instalar e manter clusters Kubernetes, com indicação de validade para on-premises, nuvem ou ambos. Parte das recomendações foi verificada em um cluster k3d com três servidores e três agentes.

- [Relatório](TP2_UN2_Kubernetes.pdf), com a proposta, as referências, o passo a passo e as evidências
- [Apresentação](TP2_UN2_Kubernetes.pptx), com fluxogramas, diagramas, tabelas e gráficos editáveis
- [Enunciado](docs/enunciado.md)

## Pré-requisitos

| Ferramenta | Função |
| --- | --- |
| [Docker](https://docs.docker.com/get-started/get-docker/) | Executar os nós do cluster como contêineres. Reservar ao menos 6 GB de memória. |
| [k3d 5](https://k3d.io/stable/#installation) | Criar o cluster k3s dentro do Docker |
| [kubectl](https://kubernetes.io/docs/tasks/tools/) | Operar o cluster |
| Python 3 | Medir a disponibilidade, somente com a biblioteca padrão |
| Bash, curl e openssl | Executar os roteiros. No Windows, usar o Git Bash. |

As portas 8090 e 8091 devem estar livres.

## Execução

Executar os roteiros em ordem, a partir da raiz. Cada um mostra os comandos, grava a saída em `output` e traz comentários com o motivo das etapas.

| Roteiro | Fase | O que verificar |
| --- | --- | --- |
| [01-criar-cluster.sh](scripts/01-criar-cluster.sh) | 0 e 1 | Seis nós em três zonas, etcd saudável e Secrets cifrados |
| [02-instalar.sh](scripts/02-instalar.sh) | 1 | Uma réplica por zona. Diferença entre os overlays on-premises e nuvem |
| [03-rede-permissoes.sh](scripts/03-rede-permissoes.sh) | 1 | Fluxos, leituras de Secret e pod privilegiado recusados |
| [04-armazenamento.sh](scripts/04-armazenamento.sh) | 1 | Registro preservado após recriar o pod do banco |
| [05-falha-servidores.sh](scripts/05-falha-servidores.sh) | 2 | Efeito da perda de um e de dois servidores |
| [06-manutencao-nos.sh](scripts/06-manutencao-nos.sh) | 2 | Disponibilidade com e sem as práticas |
| [07-versao-defeituosa.sh](scripts/07-versao-defeituosa.sh) | 2 | Versão defeituosa contida e desfeita |
| [08-copia-restauracao.sh](scripts/08-copia-restauracao.sh) | 2 | Namespace apagado e recuperado pela cópia do etcd |
| [09-atualizar-cluster.sh](scripts/09-atualizar-cluster.sh) | 2 | Seis nós atualizados da versão 1.35 para a 1.36 |
| [10-remover.sh](scripts/10-remover.sh) | | Remoção do cluster e dos volumes |

```sh
bash scripts/01-criar-cluster.sh
```

Os roteiros usam o arquivo `kubeconfig-praticas`, criado na raiz e ignorado pelo Git. Para consultar o cluster manualmente:

```sh
export KUBECONFIG=kubeconfig-praticas
kubectl get pods -n servico -o wide
```

O roteiro 08 apaga o namespace da prática para demonstrar a restauração. Não apontar os roteiros para outro cluster.

## Estrutura

```text
docs/enunciado.md        enunciado da atividade
docs/latex/              fonte do relatório, referências e figuras
k8s/dia0-projeto/        decisões de projeto, em configuração do k3d
k8s/dia1-instalacao/     base comum e overlays on-premises e nuvem
k8s/testes/              objetos usados nas verificações
scripts/                 roteiros numerados e medição de disponibilidade
output/                  saídas dos comandos e medições em CSV
TP2_UN2_Kubernetes.pdf   proposta e relatório da prática
TP2_UN2_Kubernetes.pptx  apresentação
```

O overlay `nuvem` usa a AWS como exemplo. Foi gerado e comparado, mas não aplicado em um provedor.

## Relatório

Gerar as figuras a partir das saídas (requer Pillow e a fonte Consolas) e compilar com TeX Live:

```sh
python docs/latex/gerar_figuras.py
cd docs/latex
latexmk -pdf -outdir=build relatorio.tex
cp build/relatorio.pdf ../../TP2_UN2_Kubernetes.pdf
```
