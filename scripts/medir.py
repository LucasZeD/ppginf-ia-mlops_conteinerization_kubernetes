"""Medir a disponibilidade das duas APIs durante uma manutenção.

Enviar um pedido a cada 100 ms para cada endereço, sempre em uma conexão nova, e
gravar o resultado em CSV. Encerrar quando o arquivo de parada for criado.
"""
import csv
import sys
import threading
import time
import urllib.request
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ALVOS = {"com-praticas": "http://127.0.0.1:8090", "sem-praticas": "http://127.0.0.1:8091"}
INTERVALO = 0.1
LIMITE = 1.0  # Considerar falha a resposta que ultrapassar um segundo.

destino, parada = Path(sys.argv[1]), Path(sys.argv[2])
parada.unlink(missing_ok=True)
linhas, trava, inicio = [], threading.Lock(), time.monotonic()


def pedir(nome, url):
    """Executar um pedido e registrar o instante, o sucesso e a duração."""
    t = time.monotonic()
    try:
        with urllib.request.urlopen(url, timeout=LIMITE) as resposta:
            ok = resposta.status == 200
    except OSError:
        ok = False
    fim = time.monotonic()
    with trava:
        linhas.append((nome, round(t - inicio, 2), int(ok), round((fim - t) * 1000, 1)))


# Usar várias threads para que um pedido lento não atrase os seguintes.
with ThreadPoolExecutor(40) as fila:
    while not parada.exists():
        for alvo in ALVOS.items():
            fila.submit(pedir, *alvo)
        time.sleep(INTERVALO)
parada.unlink(missing_ok=True)

with destino.open("w", newline="", encoding="utf-8") as arquivo:
    escritor = csv.writer(arquivo)
    escritor.writerow(("alvo", "segundo", "sucesso", "ms"))
    escritor.writerows(sorted(linhas, key=lambda r: r[1]))
for nome in ALVOS:
    dados = [r for r in linhas if r[0] == nome]
    falhas = sum(1 for r in dados if not r[2])
    print(f"{nome}: {len(dados)} pedidos, {falhas} falhas, "
          f"{100 * (1 - falhas / len(dados)):.2f}% atendidos")
