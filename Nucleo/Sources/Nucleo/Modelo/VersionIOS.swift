import Foundation

/// Versión de iOS comparable por componentes («17.3» < «17.10» < «18.0»).
public struct VersionIOS: Sendable, Equatable, Hashable, Comparable, CustomStringConvertible {
    public let componentes: [Int]

    public init(_ componentes: [Int]) {
        self.componentes = componentes
    }

    public init(mayor: Int, menor: Int = 0, parche: Int = 0) {
        self.componentes = [mayor, menor, parche]
    }

    /// Lee «17», «17.3» o «17.3.1». Devuelve `nil` si algún componente no es un número.
    public init?(_ cadena: String) {
        let partes = cadena.split(separator: ".", omittingEmptySubsequences: false)
        guard !partes.isEmpty, partes.count <= 3 else { return nil }
        var numeros: [Int] = []
        for parte in partes {
            guard let numero = Int(parte), numero >= 0 else { return nil }
            numeros.append(numero)
        }
        self.componentes = numeros
    }

    private func componente(_ indice: Int) -> Int {
        indice < componentes.count ? componentes[indice] : 0
    }

    public static func == (a: VersionIOS, b: VersionIOS) -> Bool {
        let largo = max(a.componentes.count, b.componentes.count)
        for i in 0..<largo where a.componente(i) != b.componente(i) {
            return false
        }
        return true
    }

    public func hash(into hasher: inout Hasher) {
        var recortados = componentes
        while let ultimo = recortados.last, ultimo == 0 {
            recortados.removeLast()
        }
        hasher.combine(recortados)
    }

    public static func < (a: VersionIOS, b: VersionIOS) -> Bool {
        let largo = max(a.componentes.count, b.componentes.count)
        for i in 0..<largo {
            let x = a.componente(i)
            let y = b.componente(i)
            if x != y { return x < y }
        }
        return false
    }

    public var description: String {
        componentes.map(String.init).joined(separator: ".")
    }
}
