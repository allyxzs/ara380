#!/usr/bin/env python3
"""Gera assets/demo.gif e assets/print.png (820x460) da demo real.

Estilo: página de catálogo de leilão impresso — papel creme, serifada,
filete duplo, número de lote. Sem gradientes nem efeitos.
"""
import subprocess
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

RAIZ = Path(__file__).resolve().parent.parent
LARG, ALT = 820, 460
PAPEL = (247, 241, 227)
TINTA = (43, 33, 24)
VERMELHO = (122, 46, 46)
OURO = (179, 155, 120)


def fonte(tamanho, negrito=False):
    nomes = [
        "/usr/share/fonts/truetype/dejavu/DejaVuSerif-Bold.ttf" if negrito
        else "/usr/share/fonts/truetype/dejavu/DejaVuSerif.ttf",
        "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf",
    ]
    for nome in nomes:
        try:
            return ImageFont.truetype(nome, tamanho)
        except OSError:
            continue
    return ImageFont.load_default()


def quadro(linhas, destaque=None):
    img = Image.new("RGB", (LARG, ALT), PAPEL)
    d = ImageDraw.Draw(img)
    d.rectangle([14, 14, LARG - 15, ALT - 15], outline=VERMELHO, width=2)
    d.rectangle([22, 22, LARG - 23, ALT - 23], outline=OURO, width=1)
    d.text((LARG // 2, 44), "CATÁLOGO · LOTE 380 · TEORIA DOS LEILÕES",
           font=fonte(15), fill=VERMELHO, anchor="mm")
    d.line([60, 64, LARG - 60, 64], fill=OURO, width=1)
    y = 84
    for i, linha in enumerate(linhas):
        cor = VERMELHO if i == destaque else TINTA
        f = fonte(15, negrito=linha.startswith("LOTE"))
        d.text((56, y), linha, font=f, fill=cor)
        y += 24
        if y > ALT - 48:
            break
    d.text((LARG // 2, ALT - 34), "ARA 380 · O preço nasce da disputa",
           font=fonte(14), fill=VERMELHO, anchor="mm")
    return img


def main():
    demo = subprocess.run([str(RAIZ / "bin" / "ara380"), "demo"],
                          capture_output=True, text=True, check=True).stdout
    linhas = [l for l in demo.splitlines() if l.strip()]
    # print.png: primeira página do catálogo (linhas iniciais da demo)
    quadro(linhas[:14]).save(RAIZ / "assets" / "print.png")
    # demo.gif: páginas revelando os lotes, ~15 s no total
    paginas = [linhas[i:i + 13] for i in range(0, len(linhas), 13)]
    quadros = []
    for pagina in paginas:
        for corte in range(2, len(pagina) + 1, 2):
            quadros.append(quadro(pagina[:corte], destaque=corte - 1))
        quadros.append(quadro(pagina))
    duracao = max(300, 15000 // len(quadros))
    quadros[0].save(RAIZ / "assets" / "demo.gif", save_all=True,
                    append_images=quadros[1:], duration=duracao, loop=0)
    print(f"{len(quadros)} quadros, {duracao} ms cada, "
          f"total {len(quadros) * duracao / 1000:.1f} s")
    return 0


if __name__ == "__main__":
    sys.exit(main())
