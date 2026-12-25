import Foundation

/// Un elemento de una fase ya resuelto contra el catálogo y el estado.
public struct ElementoResuelto: Sendable, Equatable, Identifiable {
    public enum Clase: Sendable, Equatable {
        case medida(Medida)
        case propio(ElementoPropio)
    }

    public let clase: Clase
    public let hecho: Bool

    public var id: String {
        switch clase {
        case .medida(let medida): return medida.id
        case .propio(let propio): return propio.id
        }
    }

    public var titulo: Texto {
        switch clase {
        case .medida(let medida): return medida.titulo
        case .propio(let propio): return propio.titulo
        }
    }

    public init(clase: Clase, hecho: Bool) {
        self.clase = clase
        self.hecho = hecho
    }
}

/// Dónde va un modo: «Fase 2 de 3 · 4 de 11».
public struct ProgresoModo: Sendable, Equatable {
    /// Fase en curso, desde 1: la primera con algo pendiente; si no queda nada, la última.
    public let fase: Int
    public let fases: Int
    public let hechos: Int
    public let total: Int

    public init(fase: Int, fases: Int, hechos: Int, total: Int) {
        self.fase = fase
        self.fases = fases
        self.hechos = hechos
        self.total = total
    }
}

/// Reglas de los modos de situación (sección 8 del plan).
public enum Modos {
    /// Perfil con el que se decide si una medida se muestra dentro de un modo: un modo es
    /// una decisión de la persona, así que valen todas las señales salvo las `usa:` que no
    /// marcó (no se proponen pasos de apps que no tiene).
    static func perfilDeModo(cuestionario: Cuestionario, respuestas: Respuestas?) -> Perfil {
        var senales = cuestionario.senalesConocidas
        let usadas = Set(respuestas?.usa ?? [])
        for opcion in cuestionario.usa where !usadas.contains(opcion.id) {
            if let senal = opcion.senal { senales.remove(senal) }
        }
        return Perfil(riesgo: 4, tolerancia: 3, costeMax: 3, sigilo: true, senales: senales, causas: [])
    }

    /// `true` si la condición menciona alguna señal `usa:`.
    static func mencionaUso(_ condicion: Condicion) -> Bool {
        switch condicion {
        case .siempre, .riesgoMin, .toleranciaMin:
            return false
        case .tiene(let senal):
            return senal.hasPrefix("usa:")
        case .todos(let lista), .alguno(let lista):
            return lista.contains { mencionaUso($0) }
        case .no(let interior):
            return mencionaUso(interior)
        }
    }

    /// Elementos de una fase que se muestran, con su marca. Las referencias a medidas que
    /// no existen se ignoran; las que dependen de una app que la persona no usa, se ocultan.
    public static func elementos(de fase: FaseModo, catalogo: Catalogo, estado: Estado) -> [ElementoResuelto] {
        let perfil = perfilDeModo(cuestionario: catalogo.cuestionario, respuestas: estado.respuestas)
        var resultado: [ElementoResuelto] = []
        for elemento in fase.elementos {
            switch elemento {
            case .medida(let id):
                guard let medida = catalogo.medida(id) else { continue }
                if mencionaUso(medida.cuando), !Evaluador.cumple(medida.cuando, perfil: perfil) { continue }
                let hecha = estado.medidas[id]?.situacion == .hecha
                resultado.append(ElementoResuelto(clase: .medida(medida), hecho: hecha))
            case .propio(let propio):
                resultado.append(ElementoResuelto(clase: .propio(propio), hecho: estado.propios.contains(propio.id)))
            }
        }
        return resultado
    }

    public static func progreso(de modo: Modo, catalogo: Catalogo, estado: Estado) -> ProgresoModo {
        var hechos = 0
        var total = 0
        var enCurso: Int?
        for (indice, fase) in modo.fases.enumerated() {
            let lista = elementos(de: fase, catalogo: catalogo, estado: estado)
            total += lista.count
            hechos += lista.filter(\.hecho).count
            if enCurso == nil, lista.contains(where: { !$0.hecho }) {
                enCurso = indice + 1
            }
        }
        return ProgresoModo(
            fase: enCurso ?? max(1, modo.fases.count),
            fases: modo.fases.count,
            hechos: hechos,
            total: total
        )
    }
}

public extension Estado {
    /// Cambia la situación de una medida. `.pendiente` borra su entrada (deshacer).
    /// `.pospuesta` necesita `dias` (7 o 30).
    mutating func marcar(_ idMedida: String, _ situacion: Situacion, ahora: Date, dias: Int? = nil) {
        switch situacion {
        case .pendiente:
            medidas[idMedida] = nil
        case .pospuesta:
            let plazo = TimeInterval(dias ?? 7) * 86_400
            medidas[idMedida] = EstadoMedida(
                situacion: .pospuesta, fechaCambio: ahora, posponerHasta: ahora.addingTimeInterval(plazo)
            )
        case .hecha, .noAplica:
            medidas[idMedida] = EstadoMedida(situacion: situacion, fechaCambio: ahora)
        }
    }

    /// Marca o desmarca un elemento propio de un modo.
    mutating func alternarPropio(_ id: String) {
        if propios.contains(id) {
            propios.remove(id)
        } else {
            propios.insert(id)
        }
    }

    /// El modo si está activo ahora (activado y sin cerrar).
    func modoActivo(_ idModo: String) -> ModoActivo? {
        modos.first { $0.modo == idModo && $0.cerradoEl == nil }
    }

    /// Modos activos, en el orden en que se activaron.
    var modosActivos: [ModoActivo] {
        modos.filter { $0.cerradoEl == nil }.sorted { $0.activadoEl < $1.activadoEl }
    }

    /// Activa un modo. De cada modo se conserva una sola entrada: la actual o su último cierre.
    mutating func activar(modo idModo: String, ahora: Date, fechaEvento: Date? = nil) {
        modos.removeAll { $0.modo == idModo }
        modos.append(ModoActivo(modo: idModo, activadoEl: ahora, fechaEvento: fechaEvento))
    }

    /// Cierra un modo activo. Si no lo estaba, no hace nada.
    mutating func terminar(modo idModo: String, ahora: Date) {
        guard let indice = modos.firstIndex(where: { $0.modo == idModo && $0.cerradoEl == nil }) else { return }
        modos[indice].cerradoEl = ahora
    }

    /// Cambia la fecha del evento de un modo activo.
    mutating func fijarFechaEvento(_ fecha: Date?, modo idModo: String) {
        guard let indice = modos.firstIndex(where: { $0.modo == idModo && $0.cerradoEl == nil }) else { return }
        modos[indice].fechaEvento = fecha
    }
}
