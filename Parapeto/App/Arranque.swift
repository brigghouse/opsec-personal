import Foundation
import Nucleo

/// Lo mínimo que el esqueleto necesita saber al arrancar: que el contenido empaquetado en
/// `Nucleo` se lee desde la app. `Sesion` (tarea T11) lo sustituirá.
enum Arranque {
    /// Número de medidas del catálogo, o `nil` si el catálogo no se pudo cargar.
    static func medidasEnCatalogo() -> Int? {
        do {
            return try Catalogo.cargar().medidas.count
        } catch {
            return nil
        }
    }
}
