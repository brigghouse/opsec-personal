import Foundation

/// País elegido en Ajustes. Solo ordena la Ayuda y activa medidas propias de un país.
public enum Pais: String, Codable, Sendable, Equatable, CaseIterable {
    case es
    case gb
    case otro

    public var senal: String { "pais:\(rawValue)" }

    /// Valor inicial a partir del código de región (`Locale.current.region?.identifier`).
    public static func desde(region: String?) -> Pais {
        switch region?.uppercased() {
        case "ES": return .es
        case "GB": return .gb
        default: return .otro
        }
    }
}

/// Respuestas del cuestionario: solo identificadores de opciones y una fecha.
public struct Respuestas: Codable, Sendable, Equatable {
    public var completas: Bool
    public var fecha: Date
    /// id de pregunta → ids de opción (`"activos": ["ubicacion"]`).
    public var elegidas: [String: [String]]
    /// ids de las opciones de «Qué uso».
    public var usa: [String]

    public init(completas: Bool = false, fecha: Date, elegidas: [String: [String]] = [:], usa: [String] = []) {
        self.completas = completas
        self.fecha = fecha
        self.elegidas = elegidas
        self.usa = usa
    }
}

public enum Situacion: String, Codable, Sendable, Equatable {
    case pendiente
    case hecha
    case noAplica
    case pospuesta
}

public struct EstadoMedida: Codable, Sendable, Equatable {
    public var situacion: Situacion
    public var fechaCambio: Date
    /// Solo con `.pospuesta`: ahora + 7 o 30 días.
    public var posponerHasta: Date?

    public init(situacion: Situacion, fechaCambio: Date, posponerHasta: Date? = nil) {
        self.situacion = situacion
        self.fechaCambio = fechaCambio
        self.posponerHasta = posponerHasta
    }
}

public struct ModoActivo: Codable, Sendable, Equatable {
    public var modo: String
    public var activadoEl: Date
    public var fechaEvento: Date?
    public var cerradoEl: Date?

    public init(modo: String, activadoEl: Date, fechaEvento: Date? = nil, cerradoEl: Date? = nil) {
        self.modo = modo
        self.activadoEl = activadoEl
        self.fechaEvento = fechaEvento
        self.cerradoEl = cerradoEl
    }
}

public struct Ajustes: Codable, Sendable, Equatable {
    public var bloqueo: Bool
    /// 0 (apagado), 30, 90 o 180.
    public var recordatorioDias: Int
    public var pais: Pais
    public var bienvenidaVista: Bool
    public var avisoRupturaVisto: Bool

    public init(
        bloqueo: Bool = false,
        recordatorioDias: Int = 0,
        pais: Pais = .otro,
        bienvenidaVista: Bool = false,
        avisoRupturaVisto: Bool = false
    ) {
        self.bloqueo = bloqueo
        self.recordatorioDias = recordatorioDias
        self.pais = pais
        self.bienvenidaVista = bienvenidaVista
        self.avisoRupturaVisto = avisoRupturaVisto
    }
}

/// Raíz de `estado.json`. Lo único que se guarda del usuario son identificadores y fechas.
public struct Estado: Codable, Sendable, Equatable {
    public static let esquemaActual = 1

    public var esquema: Int
    /// `nil` hasta empezar el cuestionario.
    public var respuestas: Respuestas?
    /// Por `id` de medida. Los de medidas que ya no existen se conservan y se ignoran.
    public var medidas: [String: EstadoMedida]
    /// ids de elementos propios de modos marcados.
    public var propios: Set<String>
    public var modos: [ModoActivo]
    public var ajustes: Ajustes

    public init(
        esquema: Int = Estado.esquemaActual,
        respuestas: Respuestas? = nil,
        medidas: [String: EstadoMedida] = [:],
        propios: Set<String> = [],
        modos: [ModoActivo] = [],
        ajustes: Ajustes = Ajustes()
    ) {
        self.esquema = esquema
        self.respuestas = respuestas
        self.medidas = medidas
        self.propios = propios
        self.modos = modos
        self.ajustes = ajustes
    }

    /// Estado de una instalación nueva.
    public static func inicial(pais: Pais = .otro) -> Estado {
        Estado(ajustes: Ajustes(pais: pais))
    }
}
