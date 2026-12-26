import Foundation

/// Causas que explican el nivel de riesgo, en el orden en que se muestran.
public enum CausaRiesgo: String, Codable, Sendable, Equatable, CaseIterable {
    /// Alguien cercano puede acceder al teléfono o a las cuentas.
    case sigilo
    /// La capacidad del adversario marca el nivel.
    case capacidad
    /// Lo peor que podría pasar marca el nivel.
    case consecuencia
    /// Ya ha pasado o está pasando, y eso sube un nivel.
    case probabilidad
}

/// Perfil derivado de las respuestas (sección 5.1 del plan). Nunca se guarda.
public struct Perfil: Sendable, Equatable {
    /// 1 «Básico», 2 «Reforzado», 3 «Alto», 4 «Crítico».
    public let riesgo: Int
    /// Esfuerzo que la persona acepta, de 1 a 3.
    public let tolerancia: Int
    /// Coste máximo de una medida para proponerla ahora.
    public let costeMax: Int
    /// Alguien del entorno puede acceder ahora (o no se sabe) al teléfono o a las contraseñas.
    public let sigilo: Bool
    public let senales: Set<String>
    public let causas: [CausaRiesgo]

    public init(riesgo: Int, tolerancia: Int, costeMax: Int, sigilo: Bool, senales: Set<String>, causas: [CausaRiesgo]) {
        self.riesgo = riesgo
        self.tolerancia = tolerancia
        self.costeMax = costeMax
        self.sigilo = sigilo
        self.senales = senales
        self.causas = causas
    }

    /// Función pura: mismas respuestas, mismo perfil. Con `respuestas == nil` (o preguntas
    /// saltadas) valen las opciones `porDefecto` de cada pregunta.
    public static func calcular(respuestas: Respuestas?, pais: Pais, cuestionario: Cuestionario) -> Perfil {
        let elegidas = respuestas?.elegidas ?? [:]
        var senales: Set<String> = [pais.senal]

        // Opciones válidas de una pregunta: las elegidas que existen o, si no hay, las de por defecto.
        func opciones(_ idPregunta: String) -> [Opcion] {
            guard let pregunta = cuestionario.pregunta(idPregunta) else { return [] }
            var validas = (elegidas[idPregunta] ?? []).compactMap { pregunta.opcion($0) }
            if validas.isEmpty {
                validas = pregunta.porDefecto.compactMap { pregunta.opcion($0) }
            }
            // Una opción excluyente («No lo sé») no convive con otras. La interfaz lo impide;
            // si aun así llegan mezcladas, mandan las concretas (no se rebaja el riesgo).
            if validas.count > 1, validas.contains(where: { !$0.excluyente }) {
                validas.removeAll { $0.excluyente }
            }
            if pregunta.tipo == .unica, let primera = validas.first {
                validas = [primera]
            }
            return validas
        }

        func valor(_ idPregunta: String, porDefecto: Int) -> Int {
            opciones(idPregunta).first?.valor ?? porDefecto
        }

        func anadirSenales(_ lista: [Opcion]) {
            for opcion in lista {
                if let senal = opcion.senal { senales.insert(senal) }
            }
        }

        // P1 y P7: solo señales.
        anadirSenales(opciones(Cuestionario.Id.activos))
        anadirSenales(opciones(Cuestionario.Id.contexto))

        // P2: señales y capacidad.
        let adversarios = opciones(Cuestionario.Id.adversarios)
        anadirSenales(adversarios)
        let capacidad = min(4, max(1, adversarios.compactMap(\.valor).max() ?? 1))

        // P3: solo cuenta si la pregunta se hizo (su condición `soloSi` se cumple).
        if let acceso = cuestionario.pregunta(Cuestionario.Id.acceso) {
            let seHace = acceso.soloSi.map { senales.contains($0) } ?? true
            let respondida = (elegidas[Cuestionario.Id.acceso] ?? []).contains { acceso.opcion($0) != nil }
            let lista: [Opcion]
            if seHace, !respondida, let nose = acceso.opcion("nose") {
                // Saltarla no es decir que no: se trata como «No lo sé», que es lo prudente.
                lista = [nose]
            } else if seHace {
                lista = opciones(Cuestionario.Id.acceso)
            } else {
                lista = acceso.porDefecto.compactMap { acceso.opcion($0) }
            }
            anadirSenales(lista)
        }

        // «Qué uso».
        let usa = Set(respuestas?.usa ?? [])
        anadirSenales(cuestionario.usa.filter { usa.contains($0.id) })

        let consecuencia = min(4, max(1, valor(Cuestionario.Id.consecuencia, porDefecto: 2)))
        let probabilidad = min(3, max(1, valor(Cuestionario.Id.probabilidad, porDefecto: 1)))
        let esfuerzo = min(3, max(1, valor(Cuestionario.Id.esfuerzo, porDefecto: 2)))

        let base = max(capacidad, consecuencia)
        var riesgo = min(4, base + (probabilidad == 3 ? 1 : 0))

        let sigilo = senales.contains("adversario:conocido")
            && (senales.contains("acceso:ahora") || senales.contains("acceso:nose"))
        if sigilo {
            riesgo = max(riesgo, 3)
            senales.insert(Cuestionario.senalSigilo)
        }

        var tolerancia = esfuerzo
        if riesgo == 4 {
            tolerancia = max(esfuerzo, 2)
        }

        let costeMax: Int
        switch tolerancia {
        case 1: costeMax = riesgo >= 3 ? 2 : 1
        case 2: costeMax = riesgo == 4 ? 3 : 2
        default: costeMax = 3
        }

        var causas: [CausaRiesgo] = []
        if sigilo { causas.append(.sigilo) }
        if capacidad == base, capacidad > 1 { causas.append(.capacidad) }
        if consecuencia == base, consecuencia > 1 { causas.append(.consecuencia) }
        if probabilidad == 3, base < 4 { causas.append(.probabilidad) }

        return Perfil(
            riesgo: riesgo,
            tolerancia: tolerancia,
            costeMax: costeMax,
            sigilo: sigilo,
            senales: senales,
            causas: causas
        )
    }
}

public extension Respuestas {
    /// Regla de selección de la interfaz, aquí para poder probarla: en una pregunta única la
    /// opción sustituye a la anterior; en una múltiple se marca o desmarca, una opción
    /// excluyente desmarca las demás (y cualquier otra desmarca la excluyente) y no se pasa
    /// del máximo. Devuelve `false` si no cambió nada (máximo alcanzado u opción inexistente).
    @discardableResult
    mutating func alternar(_ idOpcion: String, en pregunta: Pregunta) -> Bool {
        guard let opcion = pregunta.opcion(idOpcion) else { return false }
        var actuales = elegidas[pregunta.id] ?? []
        switch pregunta.tipo {
        case .unica:
            guard actuales != [idOpcion] else { return false }
            actuales = [idOpcion]
        case .multiple:
            if let indice = actuales.firstIndex(of: idOpcion) {
                actuales.remove(at: indice)
            } else if opcion.excluyente {
                actuales = [idOpcion]
            } else {
                let excluyentes = Set(pregunta.opciones.filter(\.excluyente).map(\.id))
                actuales.removeAll { excluyentes.contains($0) }
                if let maximo = pregunta.maximo, actuales.count >= maximo { return false }
                actuales.append(idOpcion)
            }
        }
        elegidas[pregunta.id] = actuales
        return true
    }
}
