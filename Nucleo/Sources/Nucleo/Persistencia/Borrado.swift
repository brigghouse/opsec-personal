import Foundation

/// Borrado rápido de todos los datos (sección 10 del plan). La app le pasa las carpetas
/// `Caches` y `tmp` y la cancelación de notificaciones; aquí no hay UIKit ni UserNotifications.
public enum Borrado {
    /// Hace, en orden: cancela las notificaciones, borra lo guardado, vacía las carpetas
    /// volátiles y devuelve el estado inicial. Intenta todos los pasos aunque alguno falle
    /// y, si alguno falló, lanza el primer error al terminar.
    @discardableResult
    public static func ejecutar(
        almacen: Almacen,
        vaciando carpetas: [URL] = [],
        cancelarNotificaciones: () -> Void = {}
    ) throws -> Estado {
        var primerError: Error?

        cancelarNotificaciones()

        do {
            try almacen.borrar()
        } catch {
            primerError = error
        }

        for carpeta in carpetas {
            do {
                try vaciar(carpeta)
            } catch {
                if primerError == nil { primerError = error }
            }
        }

        if let primerError {
            throw primerError
        }
        return Estado.inicial()
    }

    /// Borra el contenido de una carpeta sin borrar la carpeta. Si no existe, no hace nada.
    static func vaciar(_ carpeta: URL) throws {
        let gestor = FileManager.default
        guard gestor.fileExists(atPath: carpeta.path) else { return }
        var primerError: Error?
        for nombre in try gestor.contentsOfDirectory(atPath: carpeta.path) {
            do {
                try gestor.removeItem(at: carpeta.appendingPathComponent(nombre))
            } catch {
                if primerError == nil { primerError = error }
            }
        }
        if let primerError {
            throw ErrorAlmacen.escritura(String(describing: primerError))
        }
    }
}
