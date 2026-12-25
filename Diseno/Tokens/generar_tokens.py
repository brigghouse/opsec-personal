#!/usr/bin/env python3
"""Parapeto · genera Colores.xcassets y contraste.md a partir de tokens.json.

Uso:  python3 Diseno/Tokens/generar_tokens.py
Sin dependencias. Sale con código 1 si algún par no alcanza su mínimo (WCAG 2.x).
"""
import json
import pathlib
import sys

AQUI = pathlib.Path(__file__).resolve().parent
datos = json.loads((AQUI / "tokens.json").read_text(encoding="utf-8"))
colores = datos["colores"]


def canal(v):
    v /= 255
    return v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4


def luminancia(hexa):
    r, g, b = (int(hexa[i:i + 2], 16) for i in (1, 3, 5))
    return 0.2126 * canal(r) + 0.7152 * canal(g) + 0.0722 * canal(b)


def contraste(a, b):
    la, lb = sorted((luminancia(a), luminancia(b)), reverse=True)
    return (la + 0.05) / (lb + 0.05)


def componente(hexa, modo=None):
    r, g, b = hexa[1:3], hexa[3:5], hexa[5:7]
    c = {"idiom": "universal"}
    if modo:
        c["appearances"] = [{"appearance": "luminosity", "value": modo}]
    c["color"] = {"color-space": "srgb", "components": {
        "red": "0x" + r.upper(), "green": "0x" + g.upper(), "blue": "0x" + b.upper(), "alpha": "1.000"}}
    return c


cat = AQUI / "Colores.xcassets"
cat.mkdir(exist_ok=True)
info = {"author": "xcode", "version": 1}
(cat / "Contents.json").write_text(json.dumps({"info": info}, indent=2) + "\n", encoding="utf-8")
for nombre, c in colores.items():
    d = cat / (nombre + ".colorset")
    d.mkdir(exist_ok=True)
    cuerpo = {"colors": [componente(c["claro"]), componente(c["oscuro"], "dark")], "info": info}
    (d / "Contents.json").write_text(json.dumps(cuerpo, indent=2) + "\n", encoding="utf-8")

lineas = ["# Contrastes medidos · Parapeto", "",
          "Generado por `generar_tokens.py` (WCAG 2.x, luminancia relativa sRGB). No editar a mano.", "",
          "| Encima | Debajo | Tipo | Mínimo | Claro | Oscuro | Resultado |", "|---|---|---|---|---|---|---|"]
fallos = 0
for encima, debajo, minimo, tipo in datos["pares"]:
    cl = contraste(colores[encima]["claro"], colores[debajo]["claro"])
    os_ = contraste(colores[encima]["oscuro"], colores[debajo]["oscuro"])
    bien = cl >= minimo and os_ >= minimo
    fallos += 0 if bien else 1
    lineas.append("| `%s` | `%s` | %s | %.1f | %.2f | %.2f | %s |" % (
        encima, debajo, tipo, minimo, cl, os_, "cumple" if bien else "**NO CUMPLE**"))
(AQUI / "contraste.md").write_text("\n".join(lineas) + "\n", encoding="utf-8")
print("\n".join(lineas[4:]))
print("\n%d colores, %d pares, %d fallos" % (len(colores), len(datos["pares"]), fallos))
sys.exit(1 if fallos else 0)
