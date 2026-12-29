#!/usr/bin/env python3
"""Pruebas del validador de contenido.

Uso:
    python3 herramientas/pruebas/probar_validador.py

Parte del contenido real (que debe ser válido), lo copia a una carpeta temporal, estropea
una cosa cada vez y comprueba que el validador falla con código distinto de 0 y dice por qué.
"""

from __future__ import annotations

import io
import json
import shutil
import sys
import tempfile
from contextlib import redirect_stdout
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))
import validar_contenido as validador  # noqa: E402


def validar(carpeta: Path, completo: bool = False) -> tuple[int, str]:
    salida = io.StringIO()
    with redirect_stdout(salida):
        codigo = validador.main(["--dir", str(carpeta)] + (["--completo"] if completo else []))
    return codigo, salida.getvalue()


def caso(nombre: str, fichero: str, estropear, esperado: str, completo: bool = False) -> bool:
    """Copia el contenido real, aplica `estropear` al JSON de `fichero` y espera un fallo."""
    with tempfile.TemporaryDirectory() as temporal:
        carpeta = Path(temporal) / "Recursos"
        shutil.copytree(validador.CARPETA, carpeta)
        ruta = carpeta / fichero
        dato = json.loads(ruta.read_text(encoding="utf-8"))
        estropear(dato)
        ruta.write_text(json.dumps(dato, ensure_ascii=False, indent=2) + "\n", encoding="utf-8", newline="\n")
        codigo, salida = validar(carpeta, completo)
    bien = codigo != 0 and esperado in salida
    print(f"{'ok   ' if bien else 'FALLO'}  {nombre}")
    if not bien:
        print(f"       se esperaba código distinto de 0 y el texto «{esperado}»; código {codigo}, salida:")
        print("       " + salida.replace("\n", "\n       "))
    return bien


def id_duplicado(dato):
    dato["medidas"].append(json.loads(json.dumps(dato["medidas"][0])))


def texto_sin_en(dato):
    del dato["medidas"][0]["porque"]["en"]


def senal_inexistente(dato):
    dato["medidas"][0]["pesos"]["adversario:marciano"] = 10


def palabra_prohibida(dato):
    dato["medidas"][0]["porque"]["es"] = "Con esto tu teléfono queda indetectable."


def condicion_con_dos_claves(dato):
    dato["medidas"][0]["cuando"] = {"siempre": True, "riesgoMin": 2}


def condicion_desconocida(dato):
    dato["medidas"][0]["cuando"] = {"quizas": True}


def titulo_largo(dato):
    dato["medidas"][0]["titulo"]["es"] = "Pon " + "un código muy largo " * 5


def dominio_ajeno(dato):
    dato[0]["url"] = "https://example.com/guia"


def medida_inexistente_en_modo(dato):
    dato[0]["fases"][0]["elementos"].append({"medida": "iphone.no-existe"})


def telefono_con_espacios(dato):
    dato[1]["telefono"] = "0 16"


def sin_una_medida_de_viajes(dato):
    quitar = next(m for m in dato["medidas"] if m["id"] == "viajes.carga")
    dato["medidas"].remove(quitar)


def sin_un_modo(dato):
    dato[:] = [modo for modo in dato if modo["id"] != "viaje-trabajo"]


def modo_con_dos_fases(dato):
    del dato[0]["fases"][2]


def sin_un_recurso(dato):
    dato[:] = [recurso for recurso in dato if recurso["id"] != "int.stopncii"]


def fuente_inexistente_en_propio(dato):
    propio = next(e["propio"] for f in dato[0]["fases"] for e in f["elementos"] if "propio" in e)
    propio["fuentes"] = ["no-existe"]


def paso_largo(dato):
    dato["medidas"][0]["pasos"][0]["en"] = "Open " + "Settings and then " * 12


def main() -> int:
    resultados = []
    for completo in (False, True):
        codigo, salida = validar(validador.CARPETA, completo)
        resultados.append(codigo == 0)
        print(f"{'ok   ' if codigo == 0 else 'FALLO'}  el contenido real es válido{' con --completo' if completo else ''}")
        if codigo != 0:
            print(salida)

    resultados += [
        caso("id duplicado", "medidas.json", id_duplicado, "id repetido «iphone.codigo»"),
        caso("texto sin en", "medidas.json", texto_sin_en, "texto sin «en»"),
        caso("señal inexistente", "medidas.json", senal_inexistente, "señal inexistente «adversario:marciano»"),
        caso("palabra prohibida", "medidas.json", palabra_prohibida, "palabra prohibida «indetectable»"),
        caso("condición con dos claves", "medidas.json", condicion_con_dos_claves, "exactamente una clave"),
        caso("condición desconocida", "medidas.json", condicion_desconocida, "condición desconocida «quizas»"),
        caso("título demasiado largo", "medidas.json", titulo_largo, "el máximo es 60"),
        caso("dirección fuera de la lista blanca", "fuentes.json", dominio_ajeno, "fuera de la lista blanca"),
        caso("modo con medida inexistente", "modos.json", medida_inexistente_en_modo, "medida inexistente «iphone.no-existe»"),
        caso("teléfono con espacios", "recursos.json", telefono_con_espacios, "solo dígitos"),
        caso("fuente inexistente en un propio", "modos.json", fuente_inexistente_en_propio, "fuente inexistente «no-existe»"),
        caso("paso demasiado largo", "medidas.json", paso_largo, "el máximo es 200"),
        # Lo que solo se exige con --completo (catálogo entero del plan).
        caso("--completo: falta una medida de viajes", "medidas.json", sin_una_medida_de_viajes,
             "el área «viajes» tiene 7 medidas; el mínimo es 8", completo=True),
        caso("--completo: falta un modo", "modos.json", sin_un_modo, "falta el modo «viaje-trabajo»", completo=True),
        caso("--completo: modo con dos fases", "modos.json", modo_con_dos_fases, "cada modo tiene tres fases", completo=True),
        caso("--completo: falta un recurso", "recursos.json", sin_un_recurso, "falta el recurso «int.stopncii»", completo=True),
    ]
    fallos = resultados.count(False)
    print(f"{len(resultados) - fallos} de {len(resultados)} pruebas del validador pasan.")
    return 1 if fallos else 0


if __name__ == "__main__":
    sys.exit(main())
