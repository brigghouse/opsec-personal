#!/usr/bin/env python3
"""Valida el contenido de Parapeto (los cinco JSON de Nucleo/Sources/Nucleo/Recursos).

Uso:
    python3 herramientas/validar_contenido.py [--dir CARPETA] [--completo]

Sin dependencias. Sale con código 0 si todo es válido y con 1 si hay algún problema.
`--completo` exige además el catálogo entero del plan: mínimos de medidas por área, los
tres modos con tres fases y todos los recursos de ayuda. Sin esa opción se validan las
mismas reglas sobre lo que haya (sirve mientras el contenido se va escribiendo).

Las reglas salen de PLAN.md, secciones 4 (fuentes y palabras prohibidas), 5 (cuestionario),
6 (medidas y condiciones), 7 (mínimos por área), 8 (modos) y 9 (recursos de ayuda).
"""

from __future__ import annotations

import argparse
import json
import re
import sys
from pathlib import Path
from urllib.parse import urlparse

RAIZ = Path(__file__).resolve().parent.parent
CARPETA = RAIZ / "Nucleo" / "Sources" / "Nucleo" / "Recursos"
FICHEROS = ["cuestionario.json", "medidas.json", "modos.json", "fuentes.json", "recursos.json"]

# --- Reglas fijas del plan -------------------------------------------------------------

PREGUNTAS = ["activos", "adversarios", "acceso", "consecuencia", "probabilidad", "esfuerzo", "contexto"]
# Preguntas cuyas opciones llevan valor numérico, y su rango.
VALORES = {"adversarios": (1, 4), "consecuencia": (1, 4), "probabilidad": (1, 3), "esfuerzo": (1, 3)}
# Preguntas cuyas opciones llevan señal, y su prefijo.
PREFIJOS = {"activos": "activo", "adversarios": "adversario", "acceso": "acceso", "contexto": "contexto"}
SENALES_MOTOR = {"sigilo", "pais:es", "pais:gb", "pais:otro"}
CAUSAS = {"capacidad", "consecuencia", "probabilidad", "sigilo"}

AREAS = {"iphone": "iphone", "cuentas": "cuentas", "com": "comunicaciones", "redes": "redes",
         "viajes": "viajes", "huella": "huella"}
MINIMOS = {"iphone": 16, "cuentas": 13, "comunicaciones": 10, "redes": 9, "viajes": 8, "huella": 9}
CLAVES_MEDIDA = {"id", "area", "titulo", "porque", "pasos", "comprobacion", "costeTexto", "aviso",
                 "coste", "impacto", "minutos", "nivelMin", "iosMin", "cuando", "pesos", "visible",
                 "autocomprobacion", "revisarCadaDias", "pasosVerificados", "fuentes"}
LARGOS = {"titulo": 60, "porque": 320, "paso": 200, "comprobacion": 160, "costeTexto": 160,
          "aviso": 240, "detalle": 320, "para": 140}

# «Ruptura» y «doxxing» vuelven cuando los lea un servicio especializado (retirados el 29-12-2026).
MODOS = ["frontera", "manifestacion", "viaje-trabajo"]
RECURSOS = ["es.112", "es.016", "es.017", "es.091", "es.062", "es.aepd", "gb.999", "gb.dahelpline",
            "gb.techsafety", "gb.mensadvice", "gb.stalking", "gb.rph", "gb.101", "int.accessnow",
            "int.stopncii"]

# Sección 4: solo se enlazan estas direcciones. Cualquier otra la añade Legal tras abrirla.
URL_FUENTES = {
    "https://ssd.eff.org/",
    "https://securityplanner.consumerreports.org/",
    "https://www.accessnow.org/help/",
    "https://guides.accessnow.org",
    "https://freedom.press/digisec/",
    "https://freedom.press/digisec/blog/journalists-digital-security-checklist/",
    "https://support.apple.com/guide/personal-safety/",
    "https://www.incibe.es/linea-de-ayuda-en-ciberseguridad",
    "https://www.ncsc.gov.uk/",
    "https://refugetechsafety.org/",
    "https://www.aepd.es/canalprioritario",
    # Añadidas el 25-12-2026 tras abrirlas (ver equipos/opsec/VERIFICACION.md).
    "https://www.aepd.es/areas-de-actuacion/publicidad-no-deseada",
    "https://www.gov.uk/electoral-register/opt-out-of-the-open-register",
    "https://cpj.org/",
    "https://securitylab.amnesty.org/digital-resources/",
}
# Sección 9: dominios de las webs de los recursos de ayuda.
DOMINIOS_RECURSOS = {
    "violenciagenero.igualdad.gob.es", "www.incibe.es", "www.policia.es", "www.guardiacivil.es",
    "www.aepd.es", "www.nationaldahelpline.org.uk", "refugetechsafety.org", "mensadviceline.org.uk",
    "www.suzylamplugh.org", "revengepornhelpline.org.uk", "www.police.uk", "www.gov.uk",
    "www.accessnow.org", "stopncii.org",
}

# Sección 4: promesas que la app no puede hacer. Se buscan sin distinguir mayúsculas.
PROHIBIDAS = [
    (r"an[oó]nim", "anónimo"), (r"anonimato", "anonimato"), (r"anonym", "anonymous/anonymity"),
    (r"100\s*%", "100 %"), (r"garantiz", "garantiza"), (r"guarantee", "guarantee"),
    (r"imposible de rastrear", "imposible de rastrear"), (r"untraceable", "untraceable"),
    (r"indetectable", "indetectable"), (r"undetectable", "undetectable"), (r"infalible", "infalible"),
    (r"a prueba de", "a prueba de"), (r"\bhack", "hackear/hack"),
]
MARCADO = [(r"<[a-zA-Z/][^>]*>", "HTML"), (r"\*\*", "Markdown"), (r"`", "Markdown"), (r"\]\(", "Markdown")]

RE_ID_MEDIDA = re.compile(r"^([a-z]+)\.[a-z0-9]+(-[a-z0-9]+)*$")
RE_ID_SIMPLE = re.compile(r"^[a-z0-9]+(-[a-z0-9]+)*$")
RE_VERSION = re.compile(r"^\d+(\.\d+){0,2}$")
RE_FECHA = re.compile(r"^\d{4}-\d{2}-\d{2}$")
RE_CORREO = re.compile(r"^[^@\s]+@[^@\s]+\.[a-z]+$")


def es_entero(valor) -> bool:
    return isinstance(valor, int) and not isinstance(valor, bool)


class Validador:
    def __init__(self, carpeta: Path, completo: bool = False):
        self.carpeta = Path(carpeta)
        self.completo = completo
        self.problemas: list[str] = []
        self.senales: set[str] = set()
        self.con_motivo: set[str] = set()
        self.fuentes: set[str] = set()
        self.medidas: set[str] = set()
        self.por_area: dict[str, int] = {}

    # --- utilidades ---

    def error(self, lugar: str, mensaje: str) -> None:
        self.problemas.append(f"{lugar}: {mensaje}")

    def leer(self, nombre: str):
        ruta = self.carpeta / nombre
        if not ruta.is_file():
            self.error(nombre, "no existe el fichero")
            return None
        crudo = ruta.read_bytes()
        if b"\r" in crudo:
            self.error(nombre, "tiene finales de línea CR; deben ser LF")
        try:
            return json.loads(crudo.decode("utf-8"), object_pairs_hook=self._sin_claves_repetidas(nombre))
        except (UnicodeDecodeError, json.JSONDecodeError) as fallo:
            self.error(nombre, f"no es JSON UTF-8 válido ({fallo})")
            return None

    def _sin_claves_repetidas(self, nombre: str):
        def construir(pares):
            objeto = {}
            for clave, valor in pares:
                if clave in objeto:
                    self.error(nombre, f"clave repetida «{clave}» en un objeto")
                objeto[clave] = valor
            return objeto
        return construir

    def texto(self, valor, lugar: str, maximo: int | None = None, opcional: bool = False) -> bool:
        """Un Texto es {"es": "...", "en": "..."}, ambos no vacíos, sin marcado ni promesas."""
        if valor is None:
            if not opcional:
                self.error(lugar, "falta el texto")
            return opcional
        if not isinstance(valor, dict):
            self.error(lugar, "un texto es un objeto con «es» y «en»")
            return False
        bien = True
        for sobra in sorted(set(valor) - {"es", "en"}):
            self.error(lugar, f"clave desconocida «{sobra}» en un texto")
            bien = False
        for idioma in ("es", "en"):
            cadena = valor.get(idioma)
            if not isinstance(cadena, str) or not cadena.strip():
                self.error(lugar, f"texto sin «{idioma}»")
                bien = False
                continue
            if cadena != cadena.strip() or "\n" in cadena:
                self.error(lugar, f"«{idioma}» tiene espacios sobrantes o saltos de línea")
                bien = False
            if maximo is not None and len(cadena) > maximo:
                self.error(lugar, f"«{idioma}» mide {len(cadena)} caracteres; el máximo es {maximo}")
                bien = False
            for patron, nombre in PROHIBIDAS:
                if re.search(patron, cadena, re.IGNORECASE):
                    self.error(lugar, f"palabra prohibida «{nombre}» en «{idioma}»")
                    bien = False
            for patron, nombre in MARCADO:
                if re.search(patron, cadena):
                    self.error(lugar, f"«{idioma}» lleva {nombre}; el contenido es texto plano")
                    bien = False
        return bien

    def unicos(self, ids, lugar: str) -> None:
        vistos = set()
        for identificador in ids:
            if identificador in vistos:
                self.error(lugar, f"id repetido «{identificador}»")
            vistos.add(identificador)

    def claves(self, objeto: dict, obligatorias: set, opcionales: set, lugar: str) -> bool:
        bien = True
        for falta in sorted(obligatorias - set(objeto)):
            self.error(lugar, f"falta la clave «{falta}»")
            bien = False
        for sobra in sorted(set(objeto) - obligatorias - opcionales):
            self.error(lugar, f"clave desconocida «{sobra}»")
            bien = False
        return bien

    # --- cuestionario.json ---

    def opcion(self, opcion, lugar: str, prefijo: str | None, rango: tuple | None) -> None:
        if not isinstance(opcion, dict):
            self.error(lugar, "una opción es un objeto")
            return
        self.claves(opcion, {"id", "texto"}, {"senal", "valor", "excluyente", "motivo"}, lugar)
        identificador = opcion.get("id")
        if not isinstance(identificador, str) or not RE_ID_SIMPLE.match(identificador):
            self.error(lugar, f"id de opción no válido «{identificador}»")
            return
        lugar = f"{lugar} «{identificador}»"
        self.texto(opcion.get("texto"), f"{lugar}, texto")
        self.texto(opcion.get("motivo"), f"{lugar}, motivo", opcional=True)
        if not isinstance(opcion.get("excluyente", False), bool):
            self.error(lugar, "«excluyente» es true o false")
        senal = opcion.get("senal")
        if prefijo is None:
            if senal is not None:
                self.error(lugar, "esta pregunta no genera señales")
        else:
            if senal != f"{prefijo}:{identificador}":
                self.error(lugar, f"la señal debe ser «{prefijo}:{identificador}»")
            elif senal in self.senales:
                self.error(lugar, f"señal repetida «{senal}»")
            else:
                self.senales.add(senal)
                if opcion.get("motivo") is not None:
                    self.con_motivo.add(senal)
        valor = opcion.get("valor")
        if rango is None:
            if valor is not None:
                self.error(lugar, "esta pregunta no lleva valor")
        elif not es_entero(valor) or not rango[0] <= valor <= rango[1]:
            self.error(lugar, f"«valor» debe ser un entero de {rango[0]} a {rango[1]}")

    def cuestionario(self, dato) -> None:
        nombre = "cuestionario.json"
        if not isinstance(dato, dict):
            self.error(nombre, "la raíz es un objeto")
            return
        self.claves(dato, {"preguntas", "usa", "niveles", "causas", "motivosExtra", "motivoBasico"}, set(), nombre)
        preguntas = dato.get("preguntas") if isinstance(dato.get("preguntas"), list) else []
        ids = [p.get("id") for p in preguntas if isinstance(p, dict)]
        if ids != PREGUNTAS:
            self.error(nombre, f"las preguntas deben ser, en este orden: {', '.join(PREGUNTAS)}")
        pendientes_solo_si = []
        for pregunta in preguntas:
            if not isinstance(pregunta, dict):
                self.error(nombre, "una pregunta es un objeto")
                continue
            pid = pregunta.get("id")
            lugar = f"{nombre}, pregunta «{pid}»"
            self.claves(pregunta, {"id", "titulo", "tipo", "minimo", "opciones"}, {"maximo", "soloSi", "porDefecto"}, lugar)
            self.texto(pregunta.get("titulo"), f"{lugar}, titulo")
            if pregunta.get("tipo") not in ("unica", "multiple"):
                self.error(lugar, "«tipo» es «unica» o «multiple»")
            opciones = pregunta.get("opciones") if isinstance(pregunta.get("opciones"), list) else []
            if len(opciones) < 2:
                self.error(lugar, "necesita al menos dos opciones")
            minimo = pregunta.get("minimo")
            if not es_entero(minimo) or not 0 <= minimo <= len(opciones):
                self.error(lugar, "«minimo» debe ser un entero entre 0 y el número de opciones")
            maximo = pregunta.get("maximo")
            if maximo is not None and (not es_entero(maximo) or not es_entero(minimo) or maximo < max(1, minimo)):
                self.error(lugar, "«maximo» debe ser un entero mayor o igual que «minimo»")
            if pregunta.get("tipo") == "unica" and (minimo != 1 or maximo is not None):
                self.error(lugar, "una pregunta única tiene minimo 1 y no lleva maximo")
            self.unicos([o.get("id") for o in opciones if isinstance(o, dict)], lugar)
            for opcion in opciones:
                self.opcion(opcion, f"{lugar}, opción", PREFIJOS.get(pid), VALORES.get(pid))
            ids_opciones = {o.get("id") for o in opciones if isinstance(o, dict)}
            por_defecto = pregunta.get("porDefecto", [])
            if not isinstance(por_defecto, list):
                self.error(lugar, "«porDefecto» es una lista")
                por_defecto = []
            for identificador in por_defecto:
                if identificador not in ids_opciones:
                    self.error(lugar, f"porDefecto «{identificador}» no es una opción")
            if pregunta.get("tipo") == "unica" and len(por_defecto) != 1:
                self.error(lugar, "una pregunta única necesita exactamente una opción por defecto")
            if pregunta.get("soloSi") is not None:
                pendientes_solo_si.append((lugar, pregunta.get("soloSi")))

        usa = dato.get("usa") if isinstance(dato.get("usa"), list) else []
        self.unicos([o.get("id") for o in usa if isinstance(o, dict)], f"{nombre}, usa")
        for opcion in usa:
            self.opcion(opcion, f"{nombre}, usa", "usa", None)

        niveles = dato.get("niveles") if isinstance(dato.get("niveles"), list) else []
        if [n.get("nivel") for n in niveles if isinstance(n, dict)] != [1, 2, 3, 4]:
            self.error(nombre, "«niveles» lleva los niveles 1, 2, 3 y 4, en orden")
        for nivel in niveles:
            if isinstance(nivel, dict):
                self.texto(nivel.get("nombre"), f"{nombre}, nivel {nivel.get('nivel')}")

        causas = dato.get("causas") if isinstance(dato.get("causas"), dict) else {}
        if set(causas) != CAUSAS:
            self.error(nombre, f"«causas» lleva exactamente: {', '.join(sorted(CAUSAS))}")
        for causa, frase in causas.items():
            self.texto(frase, f"{nombre}, causa «{causa}»")

        extra = dato.get("motivosExtra") if isinstance(dato.get("motivosExtra"), dict) else {}
        if set(extra) != SENALES_MOTOR:
            self.error(nombre, f"«motivosExtra» lleva exactamente: {', '.join(sorted(SENALES_MOTOR))}")
        for senal, frase in extra.items():
            if self.texto(frase, f"{nombre}, motivosExtra «{senal}»"):
                self.con_motivo.add(senal)
        self.texto(dato.get("motivoBasico"), f"{nombre}, motivoBasico")

        self.senales |= SENALES_MOTOR
        for lugar, senal in pendientes_solo_si:
            if senal not in self.senales:
                self.error(lugar, f"soloSi: señal inexistente «{senal}»")

    # --- fuentes.json ---

    def fichero_fuentes(self, dato) -> None:
        nombre = "fuentes.json"
        if not isinstance(dato, list) or not dato:
            self.error(nombre, "la raíz es una lista no vacía")
            return
        self.unicos([f.get("id") for f in dato if isinstance(f, dict)], nombre)
        for fuente in dato:
            if not isinstance(fuente, dict):
                self.error(nombre, "una fuente es un objeto")
                continue
            fid = fuente.get("id")
            lugar = f"{nombre}, «{fid}»"
            self.claves(fuente, {"id", "organizacion", "titulo", "url", "licencia", "consultada"}, set(), lugar)
            if not isinstance(fid, str) or not RE_ID_SIMPLE.match(fid):
                self.error(lugar, "id no válido")
                continue
            self.fuentes.add(fid)
            for campo in ("organizacion", "licencia"):
                if not isinstance(fuente.get(campo), str) or not fuente.get(campo).strip():
                    self.error(lugar, f"«{campo}» no puede estar vacío")
            self.texto(fuente.get("titulo"), f"{lugar}, titulo")
            if fuente.get("url") not in URL_FUENTES:
                self.error(lugar, f"dirección fuera de la lista blanca: {fuente.get('url')}")
            if not isinstance(fuente.get("consultada"), str) or not RE_FECHA.match(fuente.get("consultada")):
                self.error(lugar, "«consultada» es una fecha AAAA-MM-DD")

    # --- medidas.json ---

    def condicion(self, condicion, lugar: str, nivel: int = 0) -> None:
        if not isinstance(condicion, dict) or len(condicion) != 1:
            self.error(lugar, "una condición es un objeto con exactamente una clave")
            return
        if nivel > 6:
            self.error(lugar, "condición demasiado anidada")
            return
        (clave, valor), = condicion.items()
        if clave == "siempre":
            if valor is not True:
                self.error(lugar, "«siempre» solo admite true")
        elif clave == "tiene":
            if not isinstance(valor, str) or valor not in self.senales:
                self.error(lugar, f"señal inexistente «{valor}» en una condición")
        elif clave == "riesgoMin":
            if not es_entero(valor) or not 1 <= valor <= 4:
                self.error(lugar, "«riesgoMin» va de 1 a 4")
        elif clave == "toleranciaMin":
            if not es_entero(valor) or not 1 <= valor <= 3:
                self.error(lugar, "«toleranciaMin» va de 1 a 3")
        elif clave in ("todos", "alguno"):
            if not isinstance(valor, list) or not valor:
                self.error(lugar, f"«{clave}» necesita una lista no vacía")
            else:
                for hija in valor:
                    self.condicion(hija, lugar, nivel + 1)
        elif clave == "no":
            self.condicion(valor, lugar, nivel + 1)
        else:
            self.error(lugar, f"condición desconocida «{clave}»")

    def lista_fuentes(self, valor, lugar: str) -> None:
        if not isinstance(valor, list) or not valor:
            self.error(lugar, "necesita al menos una fuente")
            return
        self.unicos(valor, f"{lugar}, fuentes")
        for fuente in valor:
            if fuente not in self.fuentes:
                self.error(lugar, f"fuente inexistente «{fuente}»")

    def fichero_medidas(self, dato) -> None:
        nombre = "medidas.json"
        if not isinstance(dato, dict):
            self.error(nombre, "la raíz es un objeto")
            return
        self.claves(dato, {"versionIOSPasos", "medidas"}, set(), nombre)
        version = dato.get("versionIOSPasos")
        if not isinstance(version, str) or not RE_VERSION.match(version):
            self.error(nombre, "«versionIOSPasos» es una versión como «26.0»")
        medidas = dato.get("medidas") if isinstance(dato.get("medidas"), list) else []
        if not medidas:
            self.error(nombre, "no hay medidas")
        self.unicos([m.get("id") for m in medidas if isinstance(m, dict)], nombre)
        for medida in medidas:
            if not isinstance(medida, dict):
                self.error(nombre, "una medida es un objeto")
                continue
            mid = medida.get("id")
            lugar = f"{nombre}, «{mid}»"
            self.claves(medida, CLAVES_MEDIDA, set(), lugar)
            encaja = RE_ID_MEDIDA.match(mid) if isinstance(mid, str) else None
            if not encaja or encaja.group(1) not in AREAS:
                self.error(lugar, "el id es «area.nombre» en minúsculas y con guiones")
                continue
            self.medidas.add(mid)
            area = medida.get("area")
            if area != AREAS[encaja.group(1)]:
                self.error(lugar, f"el área debe ser «{AREAS[encaja.group(1)]}» por el prefijo del id")
            else:
                self.por_area[area] = self.por_area.get(area, 0) + 1
            self.texto(medida.get("titulo"), f"{lugar}, titulo", LARGOS["titulo"])
            self.texto(medida.get("porque"), f"{lugar}, porque", LARGOS["porque"])
            self.texto(medida.get("comprobacion"), f"{lugar}, comprobacion", LARGOS["comprobacion"])
            self.texto(medida.get("costeTexto"), f"{lugar}, costeTexto", LARGOS["costeTexto"])
            self.texto(medida.get("aviso"), f"{lugar}, aviso", LARGOS["aviso"], opcional=True)
            pasos = medida.get("pasos")
            if not isinstance(pasos, list) or not 2 <= len(pasos) <= 7:
                self.error(lugar, "lleva de 2 a 7 pasos")
            else:
                for numero, paso in enumerate(pasos, 1):
                    self.texto(paso, f"{lugar}, paso {numero}", LARGOS["paso"])
            for campo, minimo, maximo in (("coste", 1, 3), ("impacto", 1, 3), ("nivelMin", 1, 4)):
                if not es_entero(medida.get(campo)) or not minimo <= medida.get(campo) <= maximo:
                    self.error(lugar, f"«{campo}» es un entero de {minimo} a {maximo}")
            if not es_entero(medida.get("minutos")) or medida.get("minutos") < 1:
                self.error(lugar, "«minutos» es un entero mayor o igual que 1")
            ios = medida.get("iosMin")
            if ios is not None and (not isinstance(ios, str) or not RE_VERSION.match(ios)):
                self.error(lugar, "«iosMin» es una versión como «17.3» o null")
            if "cuando" in medida:
                self.condicion(medida.get("cuando"), f"{lugar}, cuando")
            pesos = medida.get("pesos")
            if not isinstance(pesos, dict):
                self.error(lugar, "«pesos» es un objeto señal → entero")
            else:
                for senal, peso in pesos.items():
                    if senal not in self.senales:
                        self.error(lugar, f"señal inexistente «{senal}» en pesos")
                    elif senal not in self.con_motivo:
                        self.error(lugar, f"la señal «{senal}» no tiene motivo en cuestionario.json")
                    if not es_entero(peso) or not 5 <= peso <= 25:
                        self.error(lugar, f"el peso de «{senal}» es un entero de 5 a 25")
            for campo in ("visible", "pasosVerificados"):
                if not isinstance(medida.get(campo), bool):
                    self.error(lugar, f"«{campo}» es true o false")
            if medida.get("autocomprobacion") not in (None, "codigo", "biometria"):
                self.error(lugar, "«autocomprobacion» es «codigo», «biometria» o null")
            revisar = medida.get("revisarCadaDias")
            if revisar is not None and (not es_entero(revisar) or revisar < 1):
                self.error(lugar, "«revisarCadaDias» es un entero mayor o igual que 1, o null")
            self.lista_fuentes(medida.get("fuentes"), lugar)
        if self.completo:
            for area, minimo in MINIMOS.items():
                if self.por_area.get(area, 0) < minimo:
                    self.error(nombre, f"el área «{area}» tiene {self.por_area.get(area, 0)} medidas; el mínimo es {minimo}")

    # --- modos.json ---

    def fichero_modos(self, dato) -> None:
        nombre = "modos.json"
        if not isinstance(dato, list):
            self.error(nombre, "la raíz es una lista")
            return
        self.unicos([m.get("id") for m in dato if isinstance(m, dict)], nombre)
        propios = []
        for modo in dato:
            if not isinstance(modo, dict):
                self.error(nombre, "un modo es un objeto")
                continue
            mid = modo.get("id")
            lugar = f"{nombre}, «{mid}»"
            self.claves(modo, {"id", "titulo", "resumen", "aviso", "fases"}, set(), lugar)
            if mid not in MODOS:
                self.error(lugar, f"modo desconocido; los del plan son: {', '.join(MODOS)}")
            self.texto(modo.get("titulo"), f"{lugar}, titulo")
            self.texto(modo.get("resumen"), f"{lugar}, resumen")
            self.texto(modo.get("aviso"), f"{lugar}, aviso")
            fases = modo.get("fases") if isinstance(modo.get("fases"), list) else []
            if not fases:
                self.error(lugar, "no tiene fases")
            if self.completo and len(fases) != 3:
                self.error(lugar, "cada modo tiene tres fases")
            self.unicos([f.get("id") for f in fases if isinstance(f, dict)], lugar)
            for fase in fases:
                if not isinstance(fase, dict):
                    self.error(lugar, "una fase es un objeto")
                    continue
                donde = f"{lugar}, fase «{fase.get('id')}»"
                self.claves(fase, {"id", "titulo", "elementos"}, set(), donde)
                if not isinstance(fase.get("id"), str) or not RE_ID_SIMPLE.match(fase.get("id")):
                    self.error(donde, "id de fase no válido")
                self.texto(fase.get("titulo"), f"{donde}, titulo")
                elementos = fase.get("elementos") if isinstance(fase.get("elementos"), list) else []
                if not elementos:
                    self.error(donde, "la fase está vacía")
                for elemento in elementos:
                    if not isinstance(elemento, dict) or len(elemento) != 1 or not set(elemento) <= {"medida", "propio"}:
                        self.error(donde, "un elemento es {\"medida\": id} o {\"propio\": {...}}")
                        continue
                    if "medida" in elemento:
                        if elemento["medida"] not in self.medidas:
                            self.error(donde, f"medida inexistente «{elemento['medida']}»")
                        continue
                    propio = elemento["propio"]
                    if not isinstance(propio, dict):
                        self.error(donde, "«propio» es un objeto")
                        continue
                    pid = propio.get("id")
                    sitio = f"{donde}, propio «{pid}»"
                    self.claves(propio, {"id", "titulo", "detalle", "fuentes"}, set(), sitio)
                    if not isinstance(pid, str) or not isinstance(mid, str) or not pid.startswith(mid + ".") \
                            or not RE_ID_SIMPLE.match(pid[len(mid) + 1:]):
                        self.error(sitio, f"el id de un propio es «{mid}.nombre»")
                    propios.append(pid)
                    self.texto(propio.get("titulo"), f"{sitio}, titulo", LARGOS["titulo"])
                    self.texto(propio.get("detalle"), f"{sitio}, detalle", LARGOS["detalle"])
                    self.lista_fuentes(propio.get("fuentes"), sitio)
        self.unicos(propios, f"{nombre}, propios")
        if self.completo:
            presentes = {m.get("id") for m in dato if isinstance(m, dict)}
            for modo in MODOS:
                if modo not in presentes:
                    self.error(nombre, f"falta el modo «{modo}»")

    # --- recursos.json ---

    def fichero_recursos(self, dato) -> None:
        nombre = "recursos.json"
        if not isinstance(dato, list) or not dato:
            self.error(nombre, "la raíz es una lista no vacía")
            return
        self.unicos([r.get("id") for r in dato if isinstance(r, dict)], nombre)
        claves = {"id", "pais", "nombre", "para", "telefono", "web", "correo", "horario", "nota",
                  "verificado", "emergencia", "orden"}
        for recurso in dato:
            if not isinstance(recurso, dict):
                self.error(nombre, "un recurso es un objeto")
                continue
            rid = recurso.get("id")
            lugar = f"{nombre}, «{rid}»"
            self.claves(recurso, claves, set(), lugar)
            pais = recurso.get("pais")
            if pais not in ("es", "gb", "int"):
                self.error(lugar, "«pais» es «es», «gb» o «int»")
            if not isinstance(rid, str) or not re.match(r"^(es|gb|int)\.[a-z0-9]+$", rid) or rid.split(".")[0] != pais:
                self.error(lugar, "el id es «pais.nombre» y coincide con «pais»")
            self.texto(recurso.get("nombre"), f"{lugar}, nombre")
            self.texto(recurso.get("para"), f"{lugar}, para", LARGOS["para"])
            self.texto(recurso.get("horario"), f"{lugar}, horario", opcional=True)
            self.texto(recurso.get("nota"), f"{lugar}, nota", opcional=True)
            telefono = recurso.get("telefono")
            if telefono is not None and (not isinstance(telefono, str) or not re.match(r"^\d{3,15}$", telefono)):
                self.error(lugar, "«telefono» lleva solo dígitos, o null")
            web = recurso.get("web")
            if web is not None:
                partes = urlparse(web) if isinstance(web, str) else None
                if partes is None or partes.scheme != "https" or partes.query or partes.fragment:
                    self.error(lugar, "«web» es una dirección https sin parámetros, o null")
                elif partes.netloc not in DOMINIOS_RECURSOS:
                    self.error(lugar, f"dominio fuera de la lista blanca: {partes.netloc}")
            if telefono is None and web is None:
                self.error(lugar, "necesita teléfono o web")
            correo = recurso.get("correo")
            if correo is not None and (not isinstance(correo, str) or not RE_CORREO.match(correo)):
                self.error(lugar, "«correo» es una dirección de correo, o null")
            verificado = recurso.get("verificado")
            if verificado is not None and (not isinstance(verificado, str) or not RE_FECHA.match(verificado)):
                self.error(lugar, "«verificado» es una fecha AAAA-MM-DD, o null")
            if not isinstance(recurso.get("emergencia"), bool):
                self.error(lugar, "«emergencia» es true o false")
            elif recurso.get("emergencia") and telefono is None:
                self.error(lugar, "un recurso de emergencia necesita teléfono")
            if not es_entero(recurso.get("orden")):
                self.error(lugar, "«orden» es un entero")
        if self.completo:
            presentes = {r.get("id") for r in dato if isinstance(r, dict)}
            for recurso in RECURSOS:
                if recurso not in presentes:
                    self.error(nombre, f"falta el recurso «{recurso}»")

    # --- todo ---

    def validar(self) -> list[str]:
        datos = {nombre: self.leer(nombre) for nombre in FICHEROS}
        # El orden importa: las señales y las fuentes se necesitan para validar lo demás.
        pasos = [("cuestionario.json", self.cuestionario), ("fuentes.json", self.fichero_fuentes),
                 ("medidas.json", self.fichero_medidas), ("modos.json", self.fichero_modos),
                 ("recursos.json", self.fichero_recursos)]
        for nombre, paso in pasos:
            if datos[nombre] is not None:
                paso(datos[nombre])
        return self.problemas


def main(argumentos=None) -> int:
    analizador = argparse.ArgumentParser(description="Valida el contenido de Parapeto.")
    analizador.add_argument("--dir", default=str(CARPETA), help="carpeta con los cinco JSON")
    analizador.add_argument("--completo", action="store_true",
                            help="exige el catálogo entero del plan (mínimos por área, tres modos, recursos)")
    opciones = analizador.parse_args(argumentos)

    validador = Validador(Path(opciones.dir), completo=opciones.completo)
    problemas = validador.validar()
    for problema in problemas:
        print(f"ERROR  {problema}")
    resumen = ", ".join(f"{area} {validador.por_area.get(area, 0)}/{minimo}" for area, minimo in MINIMOS.items())
    print(f"Medidas por área (hay/mínimo del plan): {resumen}")
    if problemas:
        print(f"Contenido NO válido: {len(problemas)} problema(s).")
        return 1
    print("Contenido válido" + (" (catálogo completo)." if opciones.completo else " (sin exigir el catálogo completo)."))
    return 0


if __name__ == "__main__":
    sys.exit(main())
