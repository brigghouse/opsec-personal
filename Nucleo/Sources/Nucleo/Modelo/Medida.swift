import Foundation

/// Áreas del catálogo de medidas.
public enum Area: String, Codable, Sendable, Equatable, CaseIterable {
    case iphone
    case cuentas
    case comunicaciones
    case redes
    case viajes
    case huella
}

/// Lo único que la app puede comprobar por sí misma con `LocalAuthentication`.
public enum Autocomprobacion: String, Codable, Sendable, Equatable, Hashable, CaseIterable {
    case codigo
    case biometria
}

/// Una medida del catálogo (sección 6.2 del plan). El progreso se guarda por `id`.
public struct Medida: Codable, Sendable, Equatable, Identifiable {
    public let id: String
    public let area: Area
    public let titulo: Texto
    public let porque: Texto
    public let pasos: [Texto]
    public let comprobacion: Texto
    public let costeTexto: Texto
    public let aviso: Texto?
    /// 1 apenas se nota, 2 cambia un hábito, 3 molesta de verdad.
    public let coste: Int
    /// Cuánto riesgo reduce, de 1 a 3.
    public let impacto: Int
    public let minutos: Int
    /// Por debajo de este nivel de riesgo (1 a 4) no se propone.
    public let nivelMin: Int
    /// Versión mínima de iOS como cadena («17.3»), o `nil` si vale para todas.
    public let iosMin: String?
    public let cuando: Condicion
    /// Señales que suben la prioridad y generan el «por qué a ti».
    public let pesos: [String: Int]
    /// `true` si otra persona puede notar el cambio.
    public let visible: Bool
    public let autocomprobacion: Autocomprobacion?
    public let revisarCadaDias: Int?
    public let pasosVerificados: Bool
    public let fuentes: [String]

    public init(
        id: String,
        area: Area,
        titulo: Texto,
        porque: Texto,
        pasos: [Texto],
        comprobacion: Texto,
        costeTexto: Texto,
        aviso: Texto? = nil,
        coste: Int,
        impacto: Int,
        minutos: Int,
        nivelMin: Int,
        iosMin: String? = nil,
        cuando: Condicion = .siempre,
        pesos: [String: Int] = [:],
        visible: Bool = false,
        autocomprobacion: Autocomprobacion? = nil,
        revisarCadaDias: Int? = nil,
        pasosVerificados: Bool = false,
        fuentes: [String]
    ) {
        self.id = id
        self.area = area
        self.titulo = titulo
        self.porque = porque
        self.pasos = pasos
        self.comprobacion = comprobacion
        self.costeTexto = costeTexto
        self.aviso = aviso
        self.coste = coste
        self.impacto = impacto
        self.minutos = minutos
        self.nivelMin = nivelMin
        self.iosMin = iosMin
        self.cuando = cuando
        self.pesos = pesos
        self.visible = visible
        self.autocomprobacion = autocomprobacion
        self.revisarCadaDias = revisarCadaDias
        self.pasosVerificados = pasosVerificados
        self.fuentes = fuentes
    }

    /// `iosMin` ya interpretada, o `nil` si la medida no exige versión.
    public var versionMinima: VersionIOS? {
        iosMin.flatMap { VersionIOS($0) }
    }
}

/// Contenido de `medidas.json`.
public struct FicheroMedidas: Codable, Sendable, Equatable {
    /// Versión de iOS para la que se redactaron los pasos.
    public let versionIOSPasos: String
    public let medidas: [Medida]

    public init(versionIOSPasos: String, medidas: [Medida]) {
        self.versionIOSPasos = versionIOSPasos
        self.medidas = medidas
    }
}
