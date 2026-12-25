#!/usr/bin/env python3
"""Comprueba el catálogo real contra los perfiles de prueba de PLAN.md, sección 6.5.

Uso:
    python3 herramientas/pruebas/probar_perfiles.py

Repite en Python las reglas de las secciones 5.1 (perfil) y 6.4 (plan) para que quien
escribe contenido vea en segundos, sin compilar Swift, si un cambio de pesos o de niveles
rompe alguna propiedad. La referencia sigue siendo el paquete Nucleo y sus pruebas
(`CatalogoTests`): si los dos discrepan, manda Swift y hay que corregir este fichero.
"""

from __future__ import annotations

import json
import random
import sys
from pathlib import Path

CARPETA = Path(__file__).resolve().parent.parent.parent / "Nucleo" / "Sources" / "Nucleo" / "Recursos"
VERSION_IOS = (26, 5)
PREFIJOS = {"activos": "activo", "adversarios": "adversario", "acceso": "acceso", "contexto": "contexto"}
# Valores por defecto de la sección 5.1 cuando se salta una pregunta.
DEFECTO = {"activos": ["cuentas"], "adversarios": ["nose"]}
VALOR_DEFECTO = {"consecuencia": 2, "probabilidad": 1, "esfuerzo": 2}


def cargar(nombre: str):
    return json.loads((CARPETA / nombre).read_text(encoding="utf-8"))


def perfil(cuestionario: dict, elegidas: dict, usa=(), pais="otro") -> dict:
    preguntas = {p["id"]: p for p in cuestionario["preguntas"]}

    def opciones(pregunta: str) -> list[dict]:
        ids = elegidas.get(pregunta) or DEFECTO.get(pregunta, [])
        return [o for o in preguntas[pregunta]["opciones"] if o["id"] in ids]

    def valor(pregunta: str) -> int:
        marcadas = opciones(pregunta)
        return marcadas[0]["valor"] if marcadas else VALOR_DEFECTO[pregunta]

    adversarios = opciones("adversarios")
    concretos = [o for o in adversarios if not o.get("excluyente")]
    adversarios = concretos or adversarios
    senales = {f"{PREFIJOS[p]}:{o['id']}" for p in PREFIJOS for o in (adversarios if p == "adversarios" else opciones(p))}
    if "adversario:conocido" not in senales:
        senales = {s for s in senales if not s.startswith("acceso:")}
    senales |= {f"usa:{u}" for u in usa} | {f"pais:{pais}"}

    capacidad = max(o["valor"] for o in adversarios)
    riesgo = min(4, max(capacidad, valor("consecuencia")) + (1 if valor("probabilidad") == 3 else 0))
    sigilo = "adversario:conocido" in senales and bool(senales & {"acceso:ahora", "acceso:nose"})
    if sigilo:
        riesgo = max(riesgo, 3)
        senales.add("sigilo")
    tolerancia = valor("esfuerzo")
    if riesgo == 4:
        tolerancia = max(tolerancia, 2)
    coste_max = {1: 2 if riesgo >= 3 else 1, 2: 3 if riesgo == 4 else 2, 3: 3}[tolerancia]
    return {"riesgo": riesgo, "tolerancia": tolerancia, "costeMax": coste_max, "sigilo": sigilo, "senales": senales}


def cumple(condicion: dict, p: dict) -> bool:
    (clave, valor), = condicion.items()
    if clave == "siempre":
        return True
    if clave == "tiene":
        return valor in p["senales"]
    if clave == "riesgoMin":
        return p["riesgo"] >= valor
    if clave == "toleranciaMin":
        return p["tolerancia"] >= valor
    if clave == "todos":
        return all(cumple(c, p) for c in valor)
    if clave == "alguno":
        return any(cumple(c, p) for c in valor)
    if clave == "no":
        return not cumple(valor, p)
    raise ValueError(clave)


def version(cadena: str) -> tuple:
    return tuple(int(parte) for parte in cadena.split("."))


def plan(medidas: list[dict], p: dict) -> dict:
    """Tramos de 6.4 para un estado vacío (nada hecho, descartado ni pospuesto)."""
    def puntos(m: dict) -> int:
        suma = sum(peso for senal, peso in m["pesos"].items() if senal in p["senales"])
        return (30 * m["impacto"] + min(45, suma) + (10 if m["minutos"] <= 5 else 0)
                + (5 if m["nivelMin"] == 1 else 0) - m["coste"] * {1: 12, 2: 6, 3: 2}[p["tolerancia"]])

    aplicables = [m for m in medidas if p["riesgo"] >= m["nivelMin"] and cumple(m["cuando"], p)]
    aplicables.sort(key=lambda m: (-puntos(m), m["minutos"], m["id"]))
    tramos = {"empieza": [], "despues": [], "conCuidado": [], "masAdelante": []}
    for m in aplicables:
        if (m["iosMin"] and version(m["iosMin"]) > VERSION_IOS) or m["coste"] > p["costeMax"]:
            tramos["masAdelante"].append(m["id"])
        elif p["sigilo"] and m["visible"]:
            tramos["conCuidado"].append(m["id"])
        elif m["minutos"] <= 15 and len(tramos["empieza"]) < 5:
            tramos["empieza"].append(m["id"])
        else:
            tramos["despues"].append(m["id"])
    return tramos


PERFILES = {
    "A": ({"activos": ["cuentas"], "adversarios": ["oportunista"], "consecuencia": ["perdida"],
           "probabilidad": ["prevenir"], "esfuerzo": ["minimo"]}, []),
    "B": ({"activos": ["ubicacion", "comunicaciones"], "adversarios": ["conocido"], "acceso": ["ahora"],
           "consecuencia": ["peligro"], "probabilidad": ["pasando"], "esfuerzo": ["algunos"]}, []),
    "C": ({"activos": ["terceros", "comunicaciones"], "adversarios": ["estado", "autoridad"],
           "consecuencia": ["peligro"], "probabilidad": ["indicios"], "esfuerzo": ["todo"],
           "contexto": ["sensible", "viaje"]}, ["signal", "icloud"]),
    "D": ({"activos": ["reputacion", "ubicacion"], "adversarios": ["acosador"], "consecuencia": ["dano"],
           "probabilidad": ["pasando"], "esfuerzo": ["algunos"], "contexto": ["publico"]}, ["instagram"]),
    "E": ({}, []),
}


def main() -> int:
    cuestionario = cargar("cuestionario.json")
    medidas = cargar("medidas.json")["medidas"]
    por_id = {m["id"]: m for m in medidas}
    fallos: list[str] = []

    def exige(condicion: bool, mensaje: str) -> None:
        print(f"{'ok   ' if condicion else 'FALLO'}  {mensaje}")
        if not condicion:
            fallos.append(mensaje)

    def tramo(t: dict, identificador: str):
        return next((nombre for nombre, ids in t.items() if identificador in ids), None)

    perfiles = {nombre: perfil(cuestionario, elegidas, usa) for nombre, (elegidas, usa) in PERFILES.items()}
    planes = {nombre: plan(medidas, p) for nombre, p in perfiles.items()}

    a, ta = perfiles["A"], planes["A"]
    exige((a["riesgo"], a["tolerancia"], a["costeMax"]) == (2, 1, 1), "A: riesgo 2, tolerancia 1, costeMax 1")
    exige(tramo(ta, "iphone.codigo") == "empieza" and tramo(ta, "cuentas.2fa-correo") == "empieza",
          "A: iphone.codigo y cuentas.2fa-correo en «Empieza por aquí»")
    exige(tramo(ta, "iphone.aislamiento") is None, "A: iphone.aislamiento no aparece")
    exige(all(por_id[i]["coste"] == 1 for nombre, ids in ta.items() if nombre != "masAdelante" for i in ids),
          "A: ninguna medida de coste 2 o 3 fuera de «Más adelante»")

    b, tb = perfiles["B"], planes["B"]
    exige(b["riesgo"] == 4 and b["sigilo"], "B: riesgo 4 y sigilo")
    exige(tramo(tb, "iphone.revisar-compartido") == "empieza", "B: iphone.revisar-compartido en «Empieza por aquí»")
    exige(tramo(tb, "iphone.cortar-compartido") == "conCuidado" and tramo(tb, "cuentas.contrasenas-cambiar") == "conCuidado",
          "B: iphone.cortar-compartido y cuentas.contrasenas-cambiar en «Con cuidado»")
    exige(not any(por_id[i]["visible"] for i in tb["empieza"] + tb["despues"]),
          "B: ninguna medida visible en «Empieza por aquí» ni en «Después»")

    c, tc = perfiles["C"], planes["C"]
    exige((c["riesgo"], c["tolerancia"]) == (4, 3), "C: riesgo 4, tolerancia 3")
    for identificador in ("iphone.aislamiento", "cuentas.llaves-fisicas", "com.signal-bloqueo"):
        exige(tramo(tc, identificador) in ("empieza", "despues", "conCuidado"), f"C: {identificador} en el plan y no en «Más adelante»")
    exige(tramo(tc, "com.whatsapp-copia") is None, "C: com.whatsapp-copia no aparece")

    d, td = perfiles["D"], planes["D"]
    exige(d["riesgo"] == 4, "D: riesgo 4")
    exige("redes.bloqueo-documentar" in td["empieza"][:3], "D: redes.bloqueo-documentar entre las 3 primeras")
    exige(tramo(td, "huella.buscarte") is not None, "D: huella.buscarte en el plan")

    e, te = perfiles["E"], planes["E"]
    exige((e["riesgo"], e["tolerancia"]) == (2, 2), "E: riesgo 2, tolerancia 2")
    exige(len(te["empieza"]) == 5, "E: cinco medidas en «Empieza por aquí»")

    azar = random.Random(7)
    estable = True
    for nombre, p in perfiles.items():
        barajadas = medidas[:]
        azar.shuffle(barajadas)
        estable = estable and plan(barajadas, p) == planes[nombre]
    exige(estable, "El plan no cambia al barajar medidas.json")

    # Cada medida debe poder salir en algún plan: con el riesgo y las señales adecuadas, su condición se cumple.
    todas_las_senales = {s for m in medidas for s in m["pesos"]} | {"sigilo", "pais:es", "pais:gb", "acceso:ahora"}
    for m in medidas:
        con_todo = {"riesgo": 4, "tolerancia": 3, "senales": todas_las_senales | {f"usa:{u['id']}" for u in cuestionario["usa"]}}
        sin_nada = {"riesgo": 4, "tolerancia": 3, "senales": set()}
        if not (cumple(m["cuando"], con_todo) or cumple(m["cuando"], sin_nada)):
            exige(False, f"{m['id']}: su condición no se cumple con ningún perfil probado")

    for nombre in "ABCDE":
        print(f"       {nombre}: riesgo {perfiles[nombre]['riesgo']}, empieza por {', '.join(planes[nombre]['empieza'])}")
    print("Perfiles de 6.5: " + ("todo bien." if not fallos else f"{len(fallos)} fallo(s)."))
    return 1 if fallos else 0


if __name__ == "__main__":
    sys.exit(main())
