import Foundation

/// Condición de una medida (sección 6.3 del plan). En JSON es un objeto con exactamente una
/// clave; cualquier otra forma es un error de carga, nunca un silencio.
public indirect enum Condicion: Codable, Sendable, Equatable {
    case siempre
    case tiene(String)
    case riesgoMin(Int)
    case toleranciaMin(Int)
    case todos([Condicion])
    case alguno([Condicion])
    case no(Condicion)

    private struct Clave: CodingKey {
        let stringValue: String
        let intValue: Int? = nil

        init?(stringValue: String) {
            self.stringValue = stringValue
        }

        init?(intValue: Int) {
            return nil
        }

        init(_ nombre: String) {
            self.stringValue = nombre
        }
    }

    public init(from decoder: Decoder) throws {
        let caja = try decoder.container(keyedBy: Clave.self)
        let claves = caja.allKeys
        guard claves.count == 1, let clave = claves.first else {
            throw DecodingError.dataCorrupted(DecodingError.Context(
                codingPath: decoder.codingPath,
                debugDescription: "Una condición tiene exactamente una clave; esta tiene \(claves.count)"
            ))
        }
        switch clave.stringValue {
        case "siempre":
            let valor = try caja.decode(Bool.self, forKey: clave)
            guard valor else {
                throw DecodingError.dataCorruptedError(
                    forKey: clave, in: caja, debugDescription: "«siempre» solo admite true"
                )
            }
            self = .siempre
        case "tiene":
            let senal = try caja.decode(String.self, forKey: clave)
            guard !senal.isEmpty else {
                throw DecodingError.dataCorruptedError(
                    forKey: clave, in: caja, debugDescription: "«tiene» necesita una señal"
                )
            }
            self = .tiene(senal)
        case "riesgoMin":
            let n = try caja.decode(Int.self, forKey: clave)
            guard (1...4).contains(n) else {
                throw DecodingError.dataCorruptedError(
                    forKey: clave, in: caja, debugDescription: "«riesgoMin» va de 1 a 4"
                )
            }
            self = .riesgoMin(n)
        case "toleranciaMin":
            let n = try caja.decode(Int.self, forKey: clave)
            guard (1...3).contains(n) else {
                throw DecodingError.dataCorruptedError(
                    forKey: clave, in: caja, debugDescription: "«toleranciaMin» va de 1 a 3"
                )
            }
            self = .toleranciaMin(n)
        case "todos":
            let lista = try caja.decode([Condicion].self, forKey: clave)
            guard !lista.isEmpty else {
                throw DecodingError.dataCorruptedError(
                    forKey: clave, in: caja, debugDescription: "«todos» necesita una lista no vacía"
                )
            }
            self = .todos(lista)
        case "alguno":
            let lista = try caja.decode([Condicion].self, forKey: clave)
            guard !lista.isEmpty else {
                throw DecodingError.dataCorruptedError(
                    forKey: clave, in: caja, debugDescription: "«alguno» necesita una lista no vacía"
                )
            }
            self = .alguno(lista)
        case "no":
            self = .no(try caja.decode(Condicion.self, forKey: clave))
        default:
            throw DecodingError.dataCorruptedError(
                forKey: clave, in: caja, debugDescription: "Condición desconocida «\(clave.stringValue)»"
            )
        }
    }

    public func encode(to encoder: Encoder) throws {
        var caja = encoder.container(keyedBy: Clave.self)
        switch self {
        case .siempre:
            try caja.encode(true, forKey: Clave("siempre"))
        case .tiene(let senal):
            try caja.encode(senal, forKey: Clave("tiene"))
        case .riesgoMin(let n):
            try caja.encode(n, forKey: Clave("riesgoMin"))
        case .toleranciaMin(let n):
            try caja.encode(n, forKey: Clave("toleranciaMin"))
        case .todos(let lista):
            try caja.encode(lista, forKey: Clave("todos"))
        case .alguno(let lista):
            try caja.encode(lista, forKey: Clave("alguno"))
        case .no(let condicion):
            try caja.encode(condicion, forKey: Clave("no"))
        }
    }

    /// Todas las señales que la condición menciona en un «tiene», a cualquier profundidad.
    public var senales: Set<String> {
        switch self {
        case .siempre, .riesgoMin, .toleranciaMin:
            return []
        case .tiene(let senal):
            return [senal]
        case .todos(let lista), .alguno(let lista):
            return lista.reduce(into: Set<String>()) { $0.formUnion($1.senales) }
        case .no(let condicion):
            return condicion.senales
        }
    }
}
