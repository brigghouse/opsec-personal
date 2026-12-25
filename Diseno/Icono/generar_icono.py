#!/usr/bin/env python3
"""Parapeto · genera el icono de la app.

Uso:  python3 Diseno/Icono/generar_icono.py [directorio_de_comprobacion]
Escribe junto a este fichero  parapeto-icono.svg  y  parapeto-icono-1024.png  (RGB, sin alfa).
Si se pasa un directorio, deja allí reducciones a 60, 120 y 180 px y una hoja de comprobación.
Necesita rsvg-convert (librsvg) y Pillow. Dibujo propio del Diseñador, CC0.

Idea: un abrigo de piedra seca visto desde arriba. Siete piedras desiguales puestas en
herradura, del lado del que sopla el viento, y la lumbre que resguardan. La herradura queda
abierta: un parapeto no encierra. Sin degradados, sin texto, sin transparencia.
"""
import math
import pathlib
import subprocess
import sys

from PIL import Image, ImageDraw

AQUI = pathlib.Path(__file__).resolve().parent
LADO = 1024
SUELO = "#201E1C"
LUMBRE = "#F2A065"
CLARA, MEDIA, GRIS = "#F7F4EF", "#E5E1DA", "#D6D1C8"
CENTRO = (532.0, 532.0)          # centro de la herradura
RADIO = 318.0                    # del centro al eje de las piedras
JUNTA = 28.0                     # separación entre piedras, medida sobre el eje
EJE = 225.0                      # hacia dónde mira el lomo: arriba a la izquierda (grados, y hacia abajo)
# (largo sobre el eje, fondo hacia fuera, desplazamiento radial, radio de esquina, color)
PIEDRAS = [
    (164.0, 136.0,  0.0, 50.0, GRIS),
    (138.0, 160.0,  8.0, 55.0, CLARA),
    (190.0, 134.0, -6.0, 48.0, MEDIA),
    (152.0, 166.0, 10.0, 59.0, CLARA),
    (182.0, 138.0, -4.0, 50.0, GRIS),
    (132.0, 156.0,  6.0, 55.0, MEDIA),
    (164.0, 130.0,  0.0, 48.0, CLARA),
]
LUMBRE_CENTRO = (554.0, 554.0)
LUMBRE_RADIO = 92.0


def colocar():
    """Devuelve (cx, cy, grados, largo, fondo, esquina, color) de cada piedra."""
    total = sum(p[0] for p in PIEDRAS) + JUNTA * (len(PIEDRAS) - 1)
    a = math.radians(EJE) - total / RADIO / 2          # ángulo del borde de la primera piedra
    fuera = []
    for largo, fondo, radial, esquina, color in PIEDRAS:
        medio = a + largo / RADIO / 2
        r = RADIO + radial
        fuera.append((CENTRO[0] + r * math.cos(medio), CENTRO[1] + r * math.sin(medio),
                      math.degrees(medio) + 90.0, largo, fondo, esquina, color))
        a += (largo + JUNTA) / RADIO
    return fuera


def svg():
    s = ['<?xml version="1.0" encoding="UTF-8"?>',
         '<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 %d %d">' % ((LADO,) * 4),
         '  <title>Parapeto</title>',
         '  <rect width="%d" height="%d" fill="%s"/>' % (LADO, LADO, SUELO)]
    for cx, cy, giro, largo, fondo, esquina, color in colocar():
        s.append('  <rect x="%.1f" y="%.1f" width="%.0f" height="%.0f" rx="%.0f" fill="%s" '
                 'transform="rotate(%.2f %.1f %.1f)"/>'
                 % (cx - largo / 2, cy - fondo / 2, largo, fondo, esquina, color, giro, cx, cy))
    s.append('  <circle cx="%.0f" cy="%.0f" r="%.0f" fill="%s"/>' % (LUMBRE_CENTRO + (LUMBRE_RADIO, LUMBRE)))
    s.append('</svg>')
    return "\n".join(s) + "\n"


def main():
    ruta_svg = AQUI / "parapeto-icono.svg"
    ruta_png = AQUI / "parapeto-icono-1024.png"
    ruta_svg.write_text(svg(), encoding="utf-8")
    subprocess.run(["rsvg-convert", "-w", str(LADO), "-h", str(LADO), str(ruta_svg), "-o", str(ruta_png)], check=True)
    img = Image.open(ruta_png).convert("RGB")           # quita el canal alfa
    img.save(ruta_png)
    assert img.size == (LADO, LADO) and img.mode == "RGB"
    print("icono:", ruta_png, img.size, img.mode)
    if len(sys.argv) > 1:
        salida = pathlib.Path(sys.argv[1])
        salida.mkdir(parents=True, exist_ok=True)
        hoja = Image.new("RGB", (60 + 120 + 180 + 4 * 24, 180 + 48), "#FFFFFF")
        x = 24
        for lado in (60, 120, 180):
            peq = img.resize((lado, lado), Image.LANCZOS)
            peq.save(salida / ("comprobacion-%d.png" % lado))
            # máscara de esquinas parecida a la del sistema, solo para mirar
            mascara = Image.new("L", (lado * 4, lado * 4), 0)
            ImageDraw.Draw(mascara).rounded_rectangle((0, 0, lado * 4 - 1, lado * 4 - 1),
                                                      radius=int(lado * 4 * 0.225), fill=255)
            hoja.paste(peq, (x, 24), mascara.resize((lado, lado), Image.LANCZOS))
            x += lado + 24
        hoja.save(salida / "comprobacion-hoja.png")
        print("comprobación en", salida)


if __name__ == "__main__":
    main()
