import Foundation

/// Un grupo de la pantalla «Ayuda»: un ámbito y sus recursos en orden.
public struct GrupoAyuda: Sendable, Equatable, Identifiable {
    public let ambito: AmbitoRecurso
    public let recursos: [Recurso]

    public var id: String { ambito.rawValue }

    public init(ambito: AmbitoRecurso, recursos: [Recurso]) {
        self.ambito = ambito
        self.recursos = recursos
    }
}

/// Contenido de la pantalla «Ayuda» ya ordenado (sección 9 del plan).
public struct PantallaAyuda: Sendable, Equatable {
    /// El número de emergencias del primer bloque: 999 en Reino Unido, 112 en España y el resto.
    public let emergencia: Recurso?
    /// Primero el país elegido; después los demás. Sin el recurso del primer bloque.
    public let grupos: [GrupoAyuda]

    public init(emergencia: Recurso?, grupos: [GrupoAyuda]) {
        self.emergencia = emergencia
        self.grupos = grupos
    }
}

public enum Ayuda {
    /// Orden de los ámbitos para un país: el suyo delante. Con «Otro», lo internacional delante.
    public static func ordenAmbitos(para pais: Pais) -> [AmbitoRecurso] {
        switch pais {
        case .es: return [.es, .gb, .int]
        case .gb: return [.gb, .es, .int]
        case .otro: return [.int, .es, .gb]
        }
    }

    public static func pantalla(recursos: [Recurso], pais: Pais) -> PantallaAyuda {
        let ambitoEmergencia: AmbitoRecurso = pais == .gb ? .gb : .es
        let emergencia = recursos
            .filter { $0.emergencia && $0.pais == ambitoEmergencia }
            .sorted { $0.orden != $1.orden ? $0.orden < $1.orden : $0.id < $1.id }
            .first
        let grupos: [GrupoAyuda] = ordenAmbitos(para: pais).compactMap { ambito in
            let lista = recursos
                .filter { $0.pais == ambito && $0.id != emergencia?.id }
                .sorted { $0.orden != $1.orden ? $0.orden < $1.orden : $0.id < $1.id }
            return lista.isEmpty ? nil : GrupoAyuda(ambito: ambito, recursos: lista)
        }
        return PantallaAyuda(emergencia: emergencia, grupos: grupos)
    }
}
