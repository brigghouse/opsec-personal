# Parapeto

App de iPhone de seguridad personal: un cuestionario de modelo de amenaza de siete preguntas
produce un perfil, y un motor de reglas lo convierte en un plan priorizado de medidas concretas
y comprobables, con modos de situación por fases y recursos de ayuda oficiales.

Gratis, sin cuentas, sin analítica y sin conexión a internet. Español e inglés.

> **Estado: esqueleto.** La app arranca y muestra su título. El paquete `Nucleo` ya tiene el
> modelo de datos, la carga del contenido y el motor de reglas con sus pruebas; el contenido es
> de ejemplo (10 medidas de 65, 1 modo de 5) y todavía no hay pantallas.

## Qué no hace

- No lee ni cambia ajustes del sistema, no detecta programas espía y no «analiza» el teléfono.
- No promete seguridad absoluta ni sustituye a profesionales o a los servicios de emergencia.
- No tiene red: los enlaces se abren en tu navegador, siempre después de que pulses.

## Estructura

| Ruta | Qué es |
|---|---|
| `project.yml` | Proyecto de XcodeGen. El `.xcodeproj` se genera y no se guarda en git |
| `Parapeto/` | App SwiftUI (iOS 17, solo iPhone, vertical). `Recursos/` lleva los textos de la interfaz (`Localizable.xcstrings`, `InfoPlist.xcstrings`), los recursos gráficos y `PrivacyInfo.xcprivacy` |
| `Nucleo/` | Paquete Swift local, solo Foundation: modelo (`Modelo/`), carga y validación del contenido (`Contenido/`), motor de reglas (`Motor/`) y el contenido en JSON es/en (`Recursos/`), con sus pruebas |
| `ParapetoTests/` | Pruebas unitarias de la app |
| `ParapetoUITests/` | Pruebas de interfaz |
| `herramientas/validar_contenido.py` | Validador del contenido (Python 3, sin dependencias) y sus pruebas en `herramientas/pruebas/` |
| `Diseno/` | Material del diseño |
| `.github/workflows/ci.yml` | Valida el contenido, compila para el simulador y pasa las pruebas en `macos-26` |
| `.github/workflows/iphone-lab.yml` | Abre la app en un iPhone simulado para verla desde el navegador |

Identificador de la app: `com.brighouse.parapeto`.

## Contenido

Todo el texto que ve el usuario sobre medidas, modos y ayuda está en cinco JSON dentro de
`Nucleo/Sources/Nucleo/Recursos/` (`cuestionario`, `medidas`, `modos`, `fuentes`, `recursos`).
Cada texto lleva español e inglés. Antes de subir un cambio:

```sh
python3 herramientas/validar_contenido.py            # reglas sobre lo que haya
python3 herramientas/validar_contenido.py --completo # además, el catálogo entero del plan
python3 herramientas/pruebas/probar_validador.py     # pruebas del propio validador
```

Los textos son propios. Las guías de terceros solo se citan y se enlazan; Parapeto no está
afiliada ni avalada por esas organizaciones.

## Compilar

Hace falta un Mac con Xcode 26 y [XcodeGen](https://github.com/yonaskolb/XcodeGen).

```sh
swift test --package-path Nucleo
xcodegen generate
xcodebuild test -project Parapeto.xcodeproj -scheme Parapeto \
  -destination 'platform=iOS Simulator,name=iPhone 13'
```

Sin Mac: cada push a `main` lanza el flujo `ci` en GitHub Actions.

## Licencia

Código bajo licencia MIT (ver `LICENSE`). El contenido de los JSON, CC BY 4.0, salvo que se
indique otra cosa.
