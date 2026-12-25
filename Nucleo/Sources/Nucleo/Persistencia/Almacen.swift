import Foundation

/// Errores tipados de la persistencia. Ninguno debe cerrar la app.
public enum ErrorAlmacen: Error, Equatable, Sendable {
    /// `estado.json` es de una versión más nueva de la app: no se sobrescribe.
    case esquemaFuturo(Int)
    /// `estado.json` existe pero no se puede leer: no se sobrescribe.
    case corrupto(String)
    /// No se pudo escribir o borrar.
    case escritura(String)
}

/// Dónde vive el estado. Todo lo que la app guarda pasa por aquí: nada de `UserDefaults`.
public protocol Almacen: Sendable {
    /// El estado guardado, o el inicial si todavía no hay nada.
    func cargar() throws -> Estado
    func guardar(_ estado: Estado) throws
    /// Borra todo lo guardado. Después, `cargar()` devuelve el estado inicial.
    func borrar() throws
}

/// Almacén en memoria para pruebas y para el argumento `-pruebas-memoria`.
public final class AlmacenMemoria: Almacen, @unchecked Sendable {
    private let cerrojo = NSLock()
    private var estado: Estado?

    public init(estado: Estado? = nil) {
        self.estado = estado
    }

    public func cargar() throws -> Estado {
        cerrojo.lock()
        defer { cerrojo.unlock() }
        return estado ?? Estado.inicial()
    }

    public func guardar(_ estado: Estado) throws {
        cerrojo.lock()
        defer { cerrojo.unlock() }
        self.estado = estado
    }

    public func borrar() throws {
        cerrojo.lock()
        defer { cerrojo.unlock() }
        estado = nil
    }
}
