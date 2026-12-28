"""Converter as saídas da pasta output em figuras para o relatório.

Desenhar somente texto gravado durante a execução. Os recortes omitem linhas, mas
não alteram o conteúdo das linhas mantidas.
"""
import re
import textwrap
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

RAIZ = Path(__file__).resolve().parents[2]
DESTINO = RAIZ / "docs" / "latex" / "figuras"
FONTE = ImageFont.truetype("consola.ttf", 26)
FUNDO, TEXTO = "#0c0c0c", "#cccccc"
COMANDO, NOTA, ERRO = "#f9f1a5", "#8ab4f8", "#ff8a80"
RECUSA = re.compile(r"forbidden|violate|error|sem conexão|unable|ImagePullBackOff|NotReady", re.I)

# Associar cada figura ao arquivo de origem, aos comandos mantidos e às linhas
# omitidas. A lista vazia de comandos mantém o arquivo inteiro.
FIGURAS = {
    "cluster": ("01-cluster", ["get nodes", "readyz", "secrets-encrypt"], r"level=warning"),
    "instalacao": ("02-instalacao", ["get pods", "get service", "curl"], None),
    "overlays": ("03-overlays", [], None),
    "rede": ("04-rede", [], r"command terminated"),
    "permissoes": ("05-permissoes", [], None),
    "armazenamento": ("06-armazenamento", [], r"^Waiting|^partitioned"),
    "falha-servidores": ("07-falha-servidores", [], None),
    "manutencao": ("08-manutencao-nos", ["agent-2"], None),
    "versao": ("09-versao-defeituosa", [], r"^Warning"),
    "restauracao": ("10-copia-restauracao", [], r"level=warning"),
    "atualizacao": ("11-atualizacao", ["get nodes", "get pods"], None),
}


def recortar(arquivo, comandos, omitir):
    """Manter as notas e os blocos dos comandos selecionados."""
    linhas, manter = [], True
    for linha in (RAIZ / "output" / f"{arquivo}.txt").read_text("utf-8").splitlines():
        if linha.startswith("$ "):
            manter = not comandos or any(c in linha for c in comandos)
        elif linha.startswith("# "):
            manter = True
        if manter and not (omitir and re.search(omitir, linha)):
            # Separar os comandos e evitar linhas vazias repetidas.
            if linha.startswith("$ ") and linhas and linhas[-1] and linhas[-1][0] != "#":
                linhas.append("")
            if linha.strip() or (linhas and linhas[-1].strip()):
                linhas.append(linha.rstrip())
    while linhas and not linhas[-1]:
        linhas.pop()
    return linhas


def desenhar(nome, linhas, largura=140):
    """Desenhar as linhas, quebrando as que excedem a largura do quadro."""
    quadro = []
    for linha in linhas:
        cor = (COMANDO if linha.startswith("$ ") else NOTA if linha.startswith("# ")
               else ERRO if RECUSA.search(linha) else TEXTO)
        partes = textwrap.wrap(linha, largura, subsequent_indent="    ", drop_whitespace=False,
                               replace_whitespace=False) or [""]
        quadro += [(p, cor) for p in partes]
    avanco, altura = FONTE.getlength("M"), 34
    colunas = max(len(p) for p, _ in quadro)
    imagem = Image.new("RGB", (int(colunas * avanco) + 48, len(quadro) * altura + 40), FUNDO)
    pincel = ImageDraw.Draw(imagem)
    for i, (parte, cor) in enumerate(quadro):
        pincel.text((24, 20 + i * altura), parte, font=FONTE, fill=cor)
    imagem.save(DESTINO / f"{nome}.png", optimize=True)
    print(nome, imagem.size)


DESTINO.mkdir(parents=True, exist_ok=True)
for nome, (arquivo, comandos, omitir) in FIGURAS.items():
    if (RAIZ / "output" / f"{arquivo}.txt").exists():
        desenhar(nome, recortar(arquivo, comandos, omitir))
