import Foundation

/// Tipo de selección de una pregunta.
public enum TipoPregunta: String, Codable, Sendable, Equatable {
    case unica
    case multiple
}

/// Una opción de una pregunta del cuestionario o de la pantalla «Qué uso».
public struct Opcion: Codable, Sendable, Equatable, Identifiable {
    public let id: String
    public let texto: Texto
    /// Señal que aporta al perfil (`activo:ubicacion`), si aporta alguna.
    public let senal: String?
    /// Valor numérico: capacidad del adversario en P2; el valor de la respuesta en P4, P5 y P6.
    public let valor: Int?
    /// `true` si elegirla desmarca las demás (el «No lo sé» de P2).
    public let excluyente: Bool
    /// Frase del «por qué a ti» cuando la señal coincide con un peso de la medida.
    public let motivo: Texto?

    public init(
        id: String,
        texto: Texto,
        senal: String? = nil,
        valor: Int? = nil,
        excluyente: Bool = false,
        motivo: Texto? = nil
    ) {
        self.id = id
        self.texto = texto
        self.senal = senal
        self.valor = valor
        self.excluyente = excluyente
        self.motivo = motivo
    }

    private enum Claves: String, CodingKey {
        case id, texto, senal, valor, excluyente, motivo
    }

    public init(from decoder: Decoder) throws {
        let caja = try decoder.container(keyedBy: Claves.self)
        self.id = try caja.decode(String.self, forKey: .id)
        self.texto = try caja.decode(Texto.self, forKey: .texto)
        self.senal = try caja.decodeIfPresent(String.self, forKey: .senal)
        self.valor = try caja.decodeIfPresent(Int.self, forKey: .valor)
        self.excluyente = try caja.decodeIfPresent(Bool.self, forKey: .excluyente) ?? false
        self.motivo = try caja.decodeIfPresent(Texto.self, forKey: .motivo)
    }
}

/// Una pregunta del cuestionario (sección 5 del plan).
public struct Pregunta: Codable, Sendable, Equatable, Identifiable {
    public let id: String
    public let titulo: Texto
    public let tipo: TipoPregunta
    /// Mínimo de opciones para poder pulsar «Siguiente».
    public let minimo: Int
    /// Máximo de opciones, o `nil` si no hay límite.
    public let maximo: Int?
    /// Señal que debe estar presente para que la pregunta se haga (P3 solo con `adversario:conocido`).
    public let soloSi: String?
    /// Opciones que valen si la pregunta se salta o no se hace.
    public let porDefecto: [String]
    public let opciones: [Opcion]

    public init(
        id: String,
        titulo: Texto,
        tipo: TipoPregunta,
        minimo: Int,
        maximo: Int? = nil,
        soloSi: String? = nil,
        porDefecto: [String] = [],
        opciones: [Opcion]
    ) {
        self.id = id
        self.titulo = titulo
        self.tipo = tipo
        self.minimo = minimo
        self.maximo = maximo
        self.soloSi = soloSi
        self.porDefecto = porDefecto
        self.opciones = opciones
    }

    private enum Claves: String, CodingKey {
        case id, titulo, tipo, minimo, maximo, soloSi, porDefecto, opciones
    }

    public init(from decoder: Decoder) throws {
        let caja = try decoder.container(keyedBy: Claves.self)
        self.id = try caja.decode(String.self, forKey: .id)
        self.titulo = try caja.decode(Texto.self, forKey: .titulo)
        self.tipo = try caja.decode(TipoPregunta.self, forKey: .tipo)
        self.minimo = try caja.decode(Int.self, forKey: .minimo)
        self.maximo = try caja.decodeIfPresent(Int.self, forKey: .maximo)
        self.soloSi = try caja.decodeIfPresent(String.self, forKey: .soloSi)
        self.porDefecto = try caja.decodeIfPresent([String].self, forKey: .porDefecto) ?? []
        self.opciones = try caja.decode([Opcion].self, forKey: .opciones)
    }

    public func opcion(_ id: String) -> Opcion? {
        opciones.first { $0.id == id }
    }
}

/// Nombre de un nivel de riesgo (1 «Básico» … 4 «Crítico»).
public struct NivelRiesgo: Codable, Sendable, Equatable {
    public let nivel: Int
    public let nombre: Texto

    public init(nivel: Int, nombre: Texto) {
        self.nivel = nivel
        self.nombre = nombre
    }
}

/// Frases con las que la pantalla de perfil explica el nivel, una por causa.
public struct FrasesCausa: Codable, Sendable, Equatable {
    public let capacidad: Texto
    public let consecuencia: Texto
    public let probabilidad: Texto
    public let sigilo: Texto

    public init(capacidad: Texto, consecuencia: Texto, probabilidad: Texto, sigilo: Texto) {
        self.capacidad = capacidad
        self.consecuencia = consecuencia
        self.probabilidad = probabilidad
        self.sigilo = sigilo
    }

    public func frase(_ causa: CausaRiesgo) -> Texto {
        switch causa {
        case .capacidad: return capacidad
        case .consecuencia: return consecuencia
        case .probabilidad: return probabilidad
        case .sigilo: return sigilo
        }
    }
}

/// Contenido de `cuestionario.json`.
public struct Cuestionario: Codable, Sendable, Equatable {
    /// Las preguntas en orden. Sus `id` son fijos: ver `Cuestionario.Id`.
    public let preguntas: [Pregunta]
    /// Opciones de la pantalla «Para afinar los pasos» (señales `usa:`).
    public let usa: [Opcion]
    public let niveles: [NivelRiesgo]
    public let causas: FrasesCausa
    /// Motivos de las señales que no salen de una opción: `sigilo`, `pais:es`, `pais:gb`, `pais:otro`.
    public let motivosExtra: [String: Texto]
    /// «Es básica para cualquier persona.»
    public let motivoBasico: Texto

    public init(
        preguntas: [Pregunta],
        usa: [Opcion],
        niveles: [NivelRiesgo],
        causas: FrasesCausa,
        motivosExtra: [String: Texto],
        motivoBasico: Texto
    ) {
        self.preguntas = preguntas
        self.usa = usa
        self.niveles = niveles
        self.causas = causas
        self.motivosExtra = motivosExtra
        self.motivoBasico = motivoBasico
    }

    /// Identificadores de pregunta que el motor conoce por su nombre.
    public enum Id {
        public static let activos = "activos"
        public static let adversarios = "adversarios"
        public static let acceso = "acceso"
        public static let consecuencia = "consecuencia"
        public static let probabilidad = "probabilidad"
        public static let esfuerzo = "esfuerzo"
        public static let contexto = "contexto"
    }

    /// Señales que el motor añade por su cuenta, sin opción en el cuestionario.
    public static let senalSigilo = "sigilo"
    public static let senalesDePais: Set<String> = Set(Pais.allCases.map(\.senal))

    public func pregunta(_ id: String) -> Pregunta? {
        preguntas.first { $0.id == id }
    }

    /// Todas las señales que un perfil puede llegar a tener.
    public var senalesConocidas: Set<String> {
        var senales = Cuestionario.senalesDePais
        senales.insert(Cuestionario.senalSigilo)
        for pregunta in preguntas {
            for opcion in pregunta.opciones {
                if let senal = opcion.senal { senales.insert(senal) }
            }
        }
        for opcion in usa {
            if let senal = opcion.senal { senales.insert(senal) }
        }
        return senales
    }

    /// Frase de «por qué a ti» de una señal, si la tiene.
    public func motivo(de senal: String) -> Texto? {
        if let extra = motivosExtra[senal] { return extra }
        for pregunta in preguntas {
            if let opcion = pregunta.opciones.first(where: { $0.senal == senal }) {
                return opcion.motivo
            }
        }
        return usa.first(where: { $0.senal == senal })?.motivo
    }

    public func nombre(delNivel nivel: Int) -> Texto? {
        niveles.first { $0.nivel == nivel }?.nombre
    }
}
