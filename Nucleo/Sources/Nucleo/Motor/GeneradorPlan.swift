import Foundation

/// Por qué una medida está en «Más adelante».
public enum Exclusion: Sendable, Equatable {
    /// Necesita una versión de iOS mayor que la del sistema.
    case requiereIOS(String)
    /// Su coste supera el esfuerzo que la persona eligió.
    case coste
    /// La persona la pospuso hasta esa fecha.
    case pospuesta(Date)
}

/// Tramos del plan, en el orden en que se muestran.
public enum Tramo: String, Sendable, Equatable, CaseIterable {
    case empieza
    case despues
    case conCuidado
    case masAdelante
    case tocaRevisar
    case hechas
    case descartadas
}

/// Una medida colocada en el plan.
public struct MedidaPlan: Sendable, Equatable, Identifiable {
    public let medida: Medida
    public let puntos: Int
    /// Señales del perfil que justifican la medida, de mayor a menor peso, hasta tres.
    /// `Motivos.frases` las convierte en frases.
    public let motivos: [String]
    public let exclusion: Exclusion?
    /// La autocomprobación de la medida dio positivo en este iPhone. No la marca como hecha.
    public let detectada: Bool

    public var id: String { medida.id }

    public init(medida: Medida, puntos: Int, motivos: [String], exclusion: Exclusion?, detectada: Bool) {
        self.medida = medida
        self.puntos = puntos
        self.motivos = motivos
        self.exclusion = exclusion
        self.detectada = detectada
    }
}

/// Plan priorizado (sección 6.4 del plan). Derivado, nunca se guarda.
public struct Plan: Sendable, Equatable {
    public let empieza: [MedidaPlan]
    public let despues: [MedidaPlan]
    public let conCuidado: [MedidaPlan]
    public let masAdelante: [MedidaPlan]
    public let tocaRevisar: [MedidaPlan]
    public let hechas: [MedidaPlan]
    public let descartadas: [MedidaPlan]
    /// Hechas ÷ total que cuenta, de 0 a 1.
    public let progreso: Double
    /// Numerador y denominador del progreso («7 de 31»).
    public let hechasCuenta: Int
    public let totalCuenta: Int

    public init(
        empieza: [MedidaPlan] = [],
        despues: [MedidaPlan] = [],
        conCuidado: [MedidaPlan] = [],
        masAdelante: [MedidaPlan] = [],
        tocaRevisar: [MedidaPlan] = [],
        hechas: [MedidaPlan] = [],
        descartadas: [MedidaPlan] = []
    ) {
        self.empieza = empieza
        self.despues = despues
        self.conCuidado = conCuidado
        self.masAdelante = masAdelante
        self.tocaRevisar = tocaRevisar
        self.hechas = hechas
        self.descartadas = descartadas

        let todas = empieza.count + despues.count + conCuidado.count + masAdelante.count
            + tocaRevisar.count + hechas.count + descartadas.count
        let requierenIOS = masAdelante.filter { elemento in
            if case .some(.requiereIOS) = elemento.exclusion { return true }
            return false
        }.count
        // Lo de «Con cuidado» no se propone en pantalla: tampoco cuenta como pendiente.
        let total = todas - descartadas.count - requierenIOS - conCuidado.count
        self.hechasCuenta = hechas.count
        self.totalCuenta = total
        self.progreso = total > 0 ? Double(hechas.count) / Double(total) : 0
    }

    public func medidas(en tramo: Tramo) -> [MedidaPlan] {
        switch tramo {
        case .empieza: return empieza
        case .despues: return despues
        case .conCuidado: return conCuidado
        case .masAdelante: return masAdelante
        case .tocaRevisar: return tocaRevisar
        case .hechas: return hechas
        case .descartadas: return descartadas
        }
    }

    /// Hechas y total de un área, con las mismas reglas que el progreso del plan.
    public func cuenta(en area: Area) -> (hechas: Int, total: Int) {
        func de(_ lista: [MedidaPlan]) -> [MedidaPlan] { lista.filter { $0.medida.area == area } }
        let parcial = Plan(
            empieza: de(empieza), despues: de(despues), conCuidado: de(conCuidado), masAdelante: de(masAdelante),
            tocaRevisar: de(tocaRevisar), hechas: de(hechas), descartadas: de(descartadas)
        )
        return (parcial.hechasCuenta, parcial.totalCuenta)
    }

    /// Todas las medidas del plan, tramo a tramo.
    public var todas: [MedidaPlan] {
        Tramo.allCases.flatMap { medidas(en: $0) }
    }

    /// Tramo en el que cayó una medida, o `nil` si no es aplicable a este perfil.
    public func tramo(de idMedida: String) -> Tramo? {
        Tramo.allCases.first { tramo in
            medidas(en: tramo).contains { $0.id == idMedida }
        }
    }
}

/// Motor determinista: mismas entradas, mismo plan, sea cual sea el orden del catálogo.
public enum GeneradorPlan {
    /// Cuántas medidas entran en «Empieza por aquí» y cuánto pueden tardar como mucho.
    public static let maximoEmpieza = 5
    public static let minutosEmpieza = 15

    /// Puntos de prioridad de una medida para un perfil.
    public static func puntos(_ medida: Medida, perfil: Perfil) -> Int {
        let suma = medida.pesos.reduce(0) { parcial, par in
            perfil.senales.contains(par.key) ? parcial + par.value : parcial
        }
        let porTolerancia: Int
        switch perfil.tolerancia {
        case 1: porTolerancia = 12
        case 2: porTolerancia = 6
        default: porTolerancia = 2
        }
        return 30 * medida.impacto
            + min(45, suma)
            + (medida.minutos <= 5 ? 10 : 0)
            + (medida.nivelMin == 1 ? 5 : 0)
            - medida.coste * porTolerancia
    }

    /// Señales del perfil presentes en los pesos de la medida: por peso descendente
    /// (empate: orden alfabético), hasta tres.
    public static func motivos(_ medida: Medida, perfil: Perfil) -> [String] {
        medida.pesos
            .filter { perfil.senales.contains($0.key) }
            .sorted { a, b in
                a.value != b.value ? a.value > b.value : a.key < b.key
            }
            .prefix(3)
            .map { $0.key }
    }

    /// Medidas que existen para este perfil: su `cuando` se cumple y el riesgo llega a `nivelMin`.
    public static func aplicables(_ medidas: [Medida], perfil: Perfil) -> [Medida] {
        medidas.filter { perfil.riesgo >= $0.nivelMin && Evaluador.cumple($0.cuando, perfil: perfil) }
    }

    public static func generar(
        perfil: Perfil,
        medidas: [Medida],
        estado: [String: EstadoMedida],
        ahora: Date,
        versionIOS: VersionIOS,
        detectadas: Set<Autocomprobacion> = []
    ) -> Plan {
        let ordenadas = aplicables(medidas, perfil: perfil)
            .map { medida in
                (medida: medida, puntos: puntos(medida, perfil: perfil))
            }
            .sorted { a, b in
                if a.puntos != b.puntos { return a.puntos > b.puntos }
                if a.medida.minutos != b.medida.minutos { return a.medida.minutos < b.medida.minutos }
                return a.medida.id < b.medida.id
            }

        var empieza: [MedidaPlan] = []
        var despues: [MedidaPlan] = []
        var conCuidado: [MedidaPlan] = []
        var masAdelante: [MedidaPlan] = []
        var tocaRevisar: [MedidaPlan] = []
        var hechas: [MedidaPlan] = []
        var descartadas: [MedidaPlan] = []

        for (medida, puntos) in ordenadas {
            let situacion = estado[medida.id]
            let detectada = medida.autocomprobacion.map { detectadas.contains($0) } ?? false

            func elemento(_ exclusion: Exclusion? = nil) -> MedidaPlan {
                MedidaPlan(
                    medida: medida,
                    puntos: puntos,
                    motivos: motivos(medida, perfil: perfil),
                    exclusion: exclusion,
                    detectada: detectada
                )
            }

            // 1. Descartadas.
            if situacion?.situacion == .noAplica {
                descartadas.append(elemento())
                continue
            }
            // 2 y 3. Toca revisar y Hechas.
            if let situacion, situacion.situacion == .hecha {
                if let dias = medida.revisarCadaDias,
                   ahora >= situacion.fechaCambio.addingTimeInterval(TimeInterval(dias) * 86_400) {
                    tocaRevisar.append(elemento())
                } else {
                    hechas.append(elemento())
                }
                continue
            }
            // 4. Con cuidado. Antes que «Más adelante»: lo que se nota no puede asomar por otra lista.
            if perfil.sigilo && medida.visible {
                conCuidado.append(elemento())
                continue
            }
            // 5. Más adelante.
            if let minima = medida.versionMinima, minima > versionIOS {
                masAdelante.append(elemento(.requiereIOS(medida.iosMin ?? minima.description)))
                continue
            }
            if medida.coste > perfil.costeMax {
                masAdelante.append(elemento(.coste))
                continue
            }
            if let situacion, situacion.situacion == .pospuesta,
               let hasta = situacion.posponerHasta, hasta > ahora {
                masAdelante.append(elemento(.pospuesta(hasta)))
                continue
            }
            // 6 y 7. Empieza por aquí y Después.
            if empieza.count < maximoEmpieza && medida.minutos <= minutosEmpieza {
                empieza.append(elemento())
            } else {
                despues.append(elemento())
            }
        }

        return Plan(
            empieza: empieza,
            despues: despues,
            conCuidado: conCuidado,
            masAdelante: masAdelante,
            tocaRevisar: tocaRevisar,
            hechas: hechas,
            descartadas: descartadas
        )
    }

    /// Variante con el catálogo y el estado completos.
    public static func generar(
        perfil: Perfil,
        catalogo: Catalogo,
        estado: Estado,
        ahora: Date,
        versionIOS: VersionIOS,
        detectadas: Set<Autocomprobacion> = []
    ) -> Plan {
        generar(
            perfil: perfil,
            medidas: catalogo.medidas,
            estado: estado.medidas,
            ahora: ahora,
            versionIOS: versionIOS,
            detectadas: detectadas
        )
    }
}
