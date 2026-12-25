import Foundation

/// Idiomas del contenido. La app elige `es` si el idioma preferido empieza por «es»;
/// en cualquier otro caso, `en` (inglés británico).
public enum Idioma: String, Codable, Sendable, Equatable, CaseIterable {
    case es
    case en

    /// Idioma del contenido para una lista de idiomas preferidos (`Locale.preferredLanguages`).
    public static func preferido(_ codigos: [String]) -> Idioma {
        guard let primero = codigos.first?.lowercased() else { return .en }
        return primero.hasPrefix("es") ? .es : .en
    }
}

/// Todo texto visible del contenido: español e inglés, ambos obligatorios y no vacíos.
public struct Texto: Codable, Sendable, Equatable, Hashable {
    public let es: String
    public let en: String

    public init(es: String, en: String) {
        self.es = es
        self.en = en
    }

    private enum Claves: String, CodingKey {
        case es
        case en
    }

    public init(from decoder: Decoder) throws {
        let caja = try decoder.container(keyedBy: Claves.self)
        let es = try caja.decode(String.self, forKey: .es)
        let en = try caja.decode(String.self, forKey: .en)
        let vacio = CharacterSet.whitespacesAndNewlines
        if es.trimmingCharacters(in: vacio).isEmpty {
            throw DecodingError.dataCorruptedError(forKey: .es, in: caja, debugDescription: "Texto «es» vacío")
        }
        if en.trimmingCharacters(in: vacio).isEmpty {
            throw DecodingError.dataCorruptedError(forKey: .en, in: caja, debugDescription: "Texto «en» vacío")
        }
        self.es = es
        self.en = en
    }

    public func encode(to encoder: Encoder) throws {
        var caja = encoder.container(keyedBy: Claves.self)
        try caja.encode(es, forKey: .es)
        try caja.encode(en, forKey: .en)
    }

    /// El texto en el idioma pedido.
    public func valor(en idioma: Idioma) -> String {
        switch idioma {
        case .es: return es
        case .en: return en
        }
    }
}
