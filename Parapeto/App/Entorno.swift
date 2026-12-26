import Foundation
import Nucleo

/// Monta las dependencias de `Sesion` a partir de los argumentos de lanzamiento.
///
/// Argumentos para pruebas de interfaz (sección 12 del plan):
/// `-pruebas-memoria` (nada toca el disco ni sale de la app), `-pruebas-perfil A|B|C|D`
/// (precarga un perfil de la sección 6.5), `-pruebas-autenticador ok|falla|una-vez`,
/// `-pruebas-pais es|gb|otro`, `-pruebas-oscuro`,
/// `-pruebas-bloqueo` (arranca con el bloqueo activado) y `-pruebas-fecha <ISO 8601>`.
@MainActor
enum Entorno {
    static func valor(tras clave: String, en argumentos: [String]) -> String? {
        guard let indice = argumentos.firstIndex(of: clave), indice + 1 < argumentos.count else { return nil }
        return argumentos[indice + 1]
    }

    /// Respuestas de los perfiles de prueba de la sección 6.5 del plan.
    static func respuestasDePrueba(_ letra: String, fecha: Date) -> Respuestas? {
        let elegidas: [String: [String]]
        var usa: [String] = []
        switch letra.uppercased() {
        case "A":
            elegidas = [
                "activos": ["cuentas"], "adversarios": ["oportunista"], "consecuencia": ["perdida"],
                "probabilidad": ["prevenir"], "esfuerzo": ["minimo"], "contexto": []
            ]
        case "B":
            elegidas = [
                "activos": ["ubicacion", "comunicaciones"], "adversarios": ["conocido"], "acceso": ["ahora"],
                "consecuencia": ["peligro"], "probabilidad": ["pasando"], "esfuerzo": ["algunos"], "contexto": []
            ]
        case "C":
            elegidas = [
                "activos": ["terceros", "comunicaciones"], "adversarios": ["estado", "autoridad"],
                "consecuencia": ["peligro"], "probabilidad": ["indicios"], "esfuerzo": ["todo"],
                "contexto": ["sensible", "viaje"]
            ]
            usa = ["signal", "icloud"]
        case "D":
            elegidas = [
                "activos": ["reputacion", "ubicacion"], "adversarios": ["acosador"], "consecuencia": ["dano"],
                "probabilidad": ["pasando"], "esfuerzo": ["algunos"], "contexto": ["publico"]
            ]
            usa = ["instagram"]
        default:
            return nil
        }
        return Respuestas(completas: true, fecha: fecha, elegidas: elegidas, usa: usa)
    }

    static func versionDelSistema() -> VersionIOS {
        let version = ProcessInfo.processInfo.operatingSystemVersion
        return VersionIOS(mayor: version.majorVersion, menor: version.minorVersion, parche: version.patchVersion)
    }

    static func idiomaDeLaApp() -> Idioma {
        Idioma.preferido(Bundle.main.preferredLocalizations)
    }

    /// Los argumentos `-pruebas-…` solo valen en Debug: en la app publicada nadie debe poder
    /// arrancarla con un autenticador que siempre dice que sí.
    static var argumentosDePrueba: [String] {
        #if DEBUG
        return ProcessInfo.processInfo.arguments
        #else
        return []
        #endif
    }

    static func dependencias(argumentos: [String] = argumentosDePrueba) -> Dependencias {
        let memoria = argumentos.contains("-pruebas-memoria")

        var reloj: () -> Date = { Date() }
        if let cadena = valor(tras: "-pruebas-fecha", en: argumentos),
           let fija = ISO8601DateFormatter().date(from: cadena) {
            reloj = { fija }
        }

        let autenticador: any Autenticador
        #if DEBUG
        switch valor(tras: "-pruebas-autenticador", en: argumentos) {
        case "ok": autenticador = AutenticadorFalso(disponible: true, exito: true)
        case "una-vez": autenticador = AutenticadorFalso(disponible: true, exito: true, maximoExitos: 1)
        case "falla": autenticador = AutenticadorFalso(disponible: true, exito: false)
        default: autenticador = memoria ? AutenticadorFalso(disponible: false, exito: false) : AutenticadorLocal()
        }
        #else
        autenticador = AutenticadorLocal()
        #endif

        let almacen: any Almacen
        var carpetas: [URL] = []
        if memoria {
            var estado: Estado?
            if let letra = valor(tras: "-pruebas-perfil", en: argumentos),
               let respuestas = respuestasDePrueba(letra, fecha: reloj()) {
                var precargado = Estado.inicial(
                    pais: valor(tras: "-pruebas-pais", en: argumentos).flatMap(Pais.init(rawValue:)) ?? .es
                )
                precargado.respuestas = respuestas
                precargado.ajustes.bienvenidaVista = true
                precargado.ajustes.bloqueo = argumentos.contains("-pruebas-bloqueo")
                estado = precargado
            }
            almacen = AlmacenMemoria(estado: estado)
        } else {
            let directorio = (try? AlmacenFichero.directorioPorDefecto())
                ?? URL.applicationSupportDirectory.appendingPathComponent(AlmacenFichero.nombreDirectorio, isDirectory: true)
            almacen = AlmacenFichero(directorio: directorio)
            carpetas = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)
                + [FileManager.default.temporaryDirectory]
                + FileManager.default.urls(for: .libraryDirectory, in: .userDomainMask)
                    .map { $0.appendingPathComponent("Saved Application State", isDirectory: true) }
        }

        return Dependencias(
            almacen: almacen,
            autenticador: autenticador,
            programador: memoria ? ProgramadorFalso() : RecordatoriosLocales(),
            abridor: memoria ? AbridorFalso() : AbridorSistema(),
            reloj: reloj,
            carpetasVolatiles: carpetas,
            region: Locale.current.region?.identifier,
            idioma: idiomaDeLaApp(),
            versionIOS: versionDelSistema()
        )
    }
}
