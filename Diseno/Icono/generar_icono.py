#!/usr/bin/env python3
"""Icono de Parapeto: una torre almenada blanca sobre ámbar. Escribe las tres variantes
(claro, oscuro, tintado) en Assets.xcassets y el glifo suelto para la pantalla de bloqueo.

Glifo: «castle-turret» (fill) de Phosphor Icons 2.1.1, licencia MIT, (c) 2023 Phosphor Icons.
Corregido: más grande y centrado por su masa. Necesita rsvg-convert y Pillow.
Uso: python3 Diseno/Icono/generar_icono.py"""
import pathlib
import subprocess

from PIL import Image

AQUI = pathlib.Path(__file__).resolve().parent
RECURSOS = AQUI.parent.parent / "Parapeto" / "Recursos" / "Assets.xcassets"
TRAZO = (
    "M216,216H200V115.31L211.31,104A15.86,15.86,0,0,0,216,92.69V48a16,16,0,0,0-16-16H180a8,8,0,0,0-8,8"
    "V64H148V40a8,8,0,0,0-8-8H116a8,8,0,0,0-8,8V64H84V40a8,8,0,0,0-8-8H56A16,16,0,0,0,40,48V92.69"
    "A15.86,15.86,0,0,0,44.69,104L56,115.31V216H40a8,8,0,0,0,0,16H216a8,8,0,0,0,0-16Z"
    "M112,168a16,16,0,0,1,32,0v48H112Z"
)
CAJA = (32, 32, 224, 232)  # izquierda, arriba, derecha, abajo del dibujo, sobre 256
ALTO = 600                 # alto del glifo sobre 1024
SUBE = 8                   # centrado óptico: la base pesa

# nombre: (fondo arriba, fondo abajo, glifo arriba, glifo abajo)
VARIANTES = {
    "AppIcon-claro": ("#F08A24", "#CC5E08", "#ffffff", "#ffffff"),
    "AppIcon-oscuro": ("#26282a", "#141516", "#FFC46B", "#EE9A2E"),
    "AppIcon-tintado": ("#000000", "#000000", "#ffffff", "#c4c4c4"),
}


def svg(fondo1, fondo2, glifo1, glifo2):
    x0, y0, x1, y1 = CAJA
    k = ALTO / (y1 - y0)
    dx, dy = 512 - k * (x0 + x1) / 2, 512 - SUBE - k * (y0 + y1) / 2
    return f"""<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024">
<defs>
<linearGradient id="f" x1="0" y1="0" x2="0" y2="1"><stop stop-color="{fondo1}"/><stop offset="1" stop-color="{fondo2}"/></linearGradient>
<linearGradient id="g" x1="0" y1="0" x2="0" y2="1"><stop stop-color="{glifo1}"/><stop offset="1" stop-color="{glifo2}"/></linearGradient>
</defs>
<rect width="1024" height="1024" fill="url(#f)"/>
<path transform="translate({dx:.2f} {dy:.2f}) scale({k:.4f})" fill="url(#g)" fill-rule="evenodd" d="{TRAZO}"/>
</svg>
"""


def main():
    for nombre, colores in VARIANTES.items():
        origen = AQUI / f"{nombre}.svg"
        origen.write_text(svg(*colores), encoding="utf-8")
        destino = RECURSOS / "AppIcon.appiconset" / f"{nombre}.png"
        subprocess.run(["rsvg-convert", "-w", "1024", str(origen), "-o", str(destino)], check=True)
        # Sin canal alfa: App Store Connect lo rechaza.
        Image.open(destino).convert("RGB").save(destino)

    x0, y0, x1, y1 = CAJA
    (RECURSOS / "torre.imageset" / "torre.svg").write_text(
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{x1 - x0}" height="{y1 - y0}" '
        f'viewBox="{x0} {y0} {x1 - x0} {y1 - y0}"><path fill-rule="evenodd" d="{TRAZO}"/></svg>\n',
        encoding="utf-8",
    )


if __name__ == "__main__":
    main()
