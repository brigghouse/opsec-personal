import Foundation

/// Una guía o institución citada bajo «Para saber más» (`fuentes.json`).
public struct Fuente: Codable, Sendable, Equatable, Identifiable {
    public let id: String
    public let organizacion: String
    public let titulo: Texto
    /// Dirección https que se abre en el navegador, siempre tras pulsar y confirmar.
    public let url: String
    /// Licencia tal como se conoce; «Sin confirmar» mientras Legal no la lea.
    public let licencia: String
    /// Fecha de consulta (AAAA-MM-DD).
    public let consultada: String

    public init(id: String, organizacion: String, titulo: Texto, url: String, licencia: String, consultada: String) {
        self.id = id
        self.organizacion = organizacion
        self.titulo = titulo
        self.url = url
        self.licencia = licencia
        self.consultada = consultada
    }
}

/// Ámbito de un recurso de ayuda.
public enum AmbitoRecurso: String, Codable, Sendable, Equatable, CaseIterable {
    case es
    case gb
    case int
}

/// Un recurso de la pantalla «Ayuda» (`recursos.json`, sección 9 del plan).
public struct Recurso: Codable, Sendable, Equatable, Identifiable {
    public let id: String
    public let pais: AmbitoRecurso
    public let nombre: Texto
    public let para: Texto
    /// Solo dígitos, o `nil`.
    public let telefono: String?
    public let web: String?
    public let correo: String?
    public let horario: Texto?
    public let nota: Texto?
    /// Fecha (AAAA-MM-DD) en que alguien contrastó el recurso con su página oficial, o `nil`.
    public let verificado: String?
    /// `true` para los números de emergencias: van arriba siempre.
    public let emergencia: Bool
    public let orden: Int

    public init(
        id: String,
        pais: AmbitoRecurso,
        nombre: Texto,
        para: Texto,
        telefono: String? = nil,
        web: String? = nil,
        correo: String? = nil,
        horario: Texto? = nil,
        nota: Texto? = nil,
        verificado: String? = nil,
        emergencia: Bool = false,
        orden: Int
    ) {
        self.id = id
        self.pais = pais
        self.nombre = nombre
        self.para = para
        self.telefono = telefono
        self.web = web
        self.correo = correo
        self.horario = horario
        self.nota = nota
        self.verificado = verificado
        self.emergencia = emergencia
        self.orden = orden
    }

    /// Regla de la sección 9: sin fecha de verificación se muestra la web y no el teléfono
    /// ni el horario. Las emergencias (112, 999) se muestran siempre.
    public var telefonoVisible: String? {
        (verificado != nil || emergencia) ? telefono : nil
    }

    public var horarioVisible: Texto? {
        verificado != nil ? horario : nil
    }
}

/// Elemento propio de un modo: no está en el catálogo de medidas.
public struct ElementoPropio: Codable, Sendable, Equatable, Identifiable {
    public let id: String
    public let titulo: Texto
    public let detalle: Texto
    public let fuentes: [String]

    public init(id: String, titulo: Texto, detalle: Texto, fuentes: [String]) {
        self.id = id
        self.titulo = titulo
        self.detalle = detalle
        self.fuentes = fuentes
    }
}

/// Elemento de una fase: referencia a una medida del catálogo (comparte estado con el plan)
/// o elemento propio del modo. En JSON, un objeto con exactamente una clave.
public enum ElementoModo: Codable, Sendable, Equatable {
    case medida(String)
    case propio(ElementoPropio)

    private enum Claves: String, CodingKey {
        case medida
        case propio
    }

    public init(from decoder: Decoder) throws {
        let caja = try decoder.container(keyedBy: Claves.self)
        let hayMedida = caja.contains(.medida)
        let hayPropio = caja.contains(.propio)
        guard hayMedida != hayPropio else {
            throw DecodingError.dataCorrupted(DecodingError.Context(
                codingPath: decoder.codingPath,
                debugDescription: "Un elemento de modo es «medida» o «propio», uno solo"
            ))
        }
        if hayMedida {
            self = .medida(try caja.decode(String.self, forKey: .medida))
        } else {
            self = .propio(try caja.decode(ElementoPropio.self, forKey: .propio))
        }
    }

    public func encode(to encoder: Encoder) throws {
        var caja = encoder.container(keyedBy: Claves.self)
        switch self {
        case .medida(let id):
            try caja.encode(id, forKey: .medida)
        case .propio(let propio):
            try caja.encode(propio, forKey: .propio)
        }
    }
}

public struct FaseModo: Codable, Sendable, Equatable, Identifiable {
    public let id: String
    public let titulo: Texto
    public let elementos: [ElementoModo]

    public init(id: String, titulo: Texto, elementos: [ElementoModo]) {
        self.id = id
        self.titulo = titulo
        self.elementos = elementos
    }
}

/// Un modo de situación (`modos.json`, sección 8 del plan).
public struct Modo: Codable, Sendable, Equatable, Identifiable {
    public let id: String
    public let titulo: Texto
    public let resumen: Texto
    public let aviso: Texto
    public let fases: [FaseModo]

    public init(id: String, titulo: Texto, resumen: Texto, aviso: Texto, fases: [FaseModo]) {
        self.id = id
        self.titulo = titulo
        self.resumen = resumen
        self.aviso = aviso
        self.fases = fases
    }
}
