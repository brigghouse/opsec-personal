import Foundation
import Nucleo

/// Texto de la interfaz por su clave de `Localizable.xcstrings` (es y en).
func T(_ clave: String) -> String {
    NSLocalizedString(clave, comment: "")
}

/// Texto de la interfaz con huecos (`%lld`, `%@`).
func T(_ clave: String, _ argumentos: CVarArg...) -> String {
    String(format: NSLocalizedString(clave, comment: ""), locale: Locale.current, arguments: argumentos)
}

/// Nombres y frases que dependen de un valor del núcleo.
enum Nombres {
    /// «0808 200 0247» en vez de once cifras seguidas; los números cortos quedan igual.
    static func telefono(_ telefono: String) -> String {
        guard telefono.count == 11 else { return telefono }
        return "\(telefono.prefix(4)) \(telefono.dropFirst(4).prefix(3)) \(telefono.suffix(4))"
    }

    static func area(_ area: Area) -> String {
        T("area.\(area.rawValue)")
    }

    static func simbolo(_ area: Area) -> String {
        switch area {
        case .iphone: return "iphone"
        case .cuentas: return "key"
        case .comunicaciones: return "bubble.left"
        case .redes: return "person.2"
        case .viajes: return "airplane"
        case .huella: return "magnifyingglass"
        }
    }

    static func simbolo(modo id: String) -> String {
        switch id {
        case "frontera": return "globe"
        case "manifestacion": return "megaphone"
        case "viaje-trabajo": return "briefcase"
        case "ruptura": return "arrow.triangle.branch"
        case "doxxing": return "at"
        default: return "signpost.right"
        }
    }

    /// Título para listas. El de «Ruptura con una pareja que controla» se lee de reojo: en la
    /// lista y en el plan va corto; dentro, entero.
    static func enLista(_ modo: Modo, _ idioma: Idioma) -> String {
        modo.id == "ruptura" ? T("modo.ruptura.corto") : modo.titulo.valor(en: idioma)
    }

    static func coste(_ coste: Int) -> String {
        T("coste.\(min(3, max(1, coste)))")
    }

    static func costeAccesible(_ coste: Int) -> String {
        T("coste.\(min(3, max(1, coste))).a11y")
    }

    static func nivel(_ nivel: Int) -> String {
        T("nivel.\(min(4, max(1, nivel)))")
    }

    static func tramo(_ tramo: Tramo) -> String {
        T("tramo.\(tramo.rawValue)")
    }

    static func ambito(_ ambito: AmbitoRecurso) -> String {
        T("ambito.\(ambito.rawValue)")
    }

    static func pais(_ pais: Pais) -> String {
        T("pais.\(pais.rawValue)")
    }

    static func minutos(_ minutos: Int) -> String {
        T("medida.minutos", minutos)
    }

    /// «10 min, cambia un hábito, detectado»: datos de una fila en una sola línea.
    static func enLinea(_ partes: [String]) -> String {
        partes.enumerated().map { indice, parte -> String in
            indice == 0 ? parte : String(parte.prefix(1)).lowercased() + String(parte.dropFirst())
        }
        .joined(separator: ", ")
    }

    /// «25 dic» / «25 Dec».
    static func fechaCorta(_ fecha: Date) -> String {
        fecha.formatted(.dateTime.day().month(.abbreviated))
    }

    static func exclusion(_ exclusion: Exclusion) -> String {
        switch exclusion {
        case .requiereIOS(let version): return T("exclusion.ios", version)
        case .coste: return T("exclusion.coste")
        case .pospuesta(let hasta): return T("exclusion.pospuesta", fechaCorta(hasta))
        }
    }
}
