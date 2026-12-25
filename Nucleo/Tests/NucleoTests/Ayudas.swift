import Foundation
@testable import Nucleo

/// Instante fijo para las pruebas: el motor nunca lee el reloj.
let instante = Date(timeIntervalSince1970: 1_800_000_000)
let unDia: TimeInterval = 86_400
let ios26 = VersionIOS(mayor: 26)

func texto(_ cadena: String) -> Texto {
    Texto(es: cadena, en: cadena)
}

/// Medida mínima para probar el motor sin depender del contenido real.
func medida(
    _ id: String,
    coste: Int = 1,
    impacto: Int = 2,
    minutos: Int = 10,
    nivelMin: Int = 1,
    iosMin: String? = nil,
    cuando: Condicion = .siempre,
    pesos: [String: Int] = [:],
    visible: Bool = false,
    auto: Autocomprobacion? = nil,
    revisar: Int? = nil
) -> Medida {
    Medida(
        id: id,
        area: .iphone,
        titulo: texto(id),
        porque: texto("porque"),
        pasos: [texto("uno"), texto("dos")],
        comprobacion: texto("comprobacion"),
        costeTexto: texto("coste"),
        coste: coste,
        impacto: impacto,
        minutos: minutos,
        nivelMin: nivelMin,
        iosMin: iosMin,
        cuando: cuando,
        pesos: pesos,
        visible: visible,
        autocomprobacion: auto,
        revisarCadaDias: revisar,
        fuentes: ["apple"]
    )
}

func perfil(
    riesgo: Int = 2,
    tolerancia: Int = 2,
    costeMax: Int = 2,
    sigilo: Bool = false,
    senales: Set<String> = []
) -> Perfil {
    Perfil(riesgo: riesgo, tolerancia: tolerancia, costeMax: costeMax, sigilo: sigilo, senales: senales, causas: [])
}

func respuestas(_ elegidas: [String: [String]], usa: [String] = []) -> Respuestas {
    Respuestas(completas: true, fecha: instante, elegidas: elegidas, usa: usa)
}

/// Los perfiles de prueba de la sección 6.5 del plan.
enum PerfilDePrueba {
    static let a = respuestas([
        "activos": ["cuentas"], "adversarios": ["oportunista"], "consecuencia": ["perdida"],
        "probabilidad": ["prevenir"], "esfuerzo": ["minimo"]
    ])
    static let b = respuestas([
        "activos": ["ubicacion", "comunicaciones"], "adversarios": ["conocido"], "acceso": ["ahora"],
        "consecuencia": ["peligro"], "probabilidad": ["pasando"], "esfuerzo": ["algunos"]
    ])
    static let c = respuestas([
        "activos": ["terceros", "comunicaciones"], "adversarios": ["estado", "autoridad"],
        "consecuencia": ["peligro"], "probabilidad": ["indicios"], "esfuerzo": ["todo"],
        "contexto": ["sensible", "viaje"]
    ], usa: ["signal", "icloud"])
    static let d = respuestas([
        "activos": ["reputacion", "ubicacion"], "adversarios": ["acosador"], "consecuencia": ["dano"],
        "probabilidad": ["pasando"], "esfuerzo": ["algunos"], "contexto": ["publico"]
    ], usa: ["instagram"])
}

func decodificar<T: Decodable>(_ tipo: T.Type, _ json: String) throws -> T {
    try JSONDecoder().decode(tipo, from: Data(json.utf8))
}
