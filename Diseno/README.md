# Diseno/ · Parapeto

Material del Diseñador. La especificación completa está en `equipos/opsec/DISENO.md`
(fuera del repo); aquí va lo que el código necesita copiar.

| Ruta | Qué es |
|---|---|
| `Icono/parapeto-icono.svg` | Icono de la app, vectorial |
| `Icono/parapeto-icono-1024.png` | Icono 1024 × 1024, RGB, sin canal alfa |
| `Icono/generar_icono.py` | Genera los dos anteriores (`rsvg-convert` y Pillow) |
| `Tokens/tokens.json` | Colores en claro y oscuro, y los pares de contraste que deben cumplirse |
| `Tokens/generar_tokens.py` | Genera `Colores.xcassets` y `contraste.md`; falla si un par no cumple |
| `Tokens/Colores.xcassets/` | 18 colorsets listos para copiar al catálogo de recursos |
| `Tokens/contraste.md` | Contrastes medidos (WCAG 2.x) |
| `Tokens/Tema.swift` | Colores, espaciado, forma, letra y movimiento; la forma `Piedra` |
| `Tokens/Piezas.swift` | `Hilada`, `PilaCoste`, `NivelMuro`, `Abrigo`, `PuntoLumbre` |

Los dos ficheros Swift se escribieron en Linux y no se han compilado.

Licencia: dibujos y fichas de color propios, CC0. No hay fuentes ni recursos de terceros:
la app usa la letra del sistema y los símbolos SF solo dentro de la interfaz.
