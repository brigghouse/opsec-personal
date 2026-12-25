import UIKit

/// Lo único que sale de la app: una llamada (`tel:`) o una página (`https:`), siempre
/// después de que la persona pulse y confirme.
@MainActor
protocol Abridor {
    func abrir(_ url: URL)
}

struct AbridorSistema: Abridor {
    func abrir(_ url: URL) {
        UIApplication.shared.open(url)
    }
}

/// Doble para pruebas: apunta la dirección y no sale de la app.
final class AbridorFalso: Abridor {
    private(set) var abiertas: [URL] = []

    func abrir(_ url: URL) {
        abiertas.append(url)
    }
}

/// A dónde se va a salir. Solo se construyen direcciones `tel:` y `https:`.
enum Salida: Identifiable, Equatable {
    case llamada(String)
    case enlace(String)

    var id: String {
        switch self {
        case .llamada(let telefono): return "tel:\(telefono)"
        case .enlace(let direccion): return direccion
        }
    }

    var url: URL? {
        switch self {
        case .llamada(let telefono):
            guard !telefono.isEmpty, telefono.allSatisfy(\.isNumber) else { return nil }
            return URL(string: "tel:\(telefono)")
        case .enlace(let direccion):
            guard direccion.hasPrefix("https://") else { return nil }
            return URL(string: direccion)
        }
    }
}
