import Foundation

/// Un único fichero `estado.json` dentro de un directorio propio (sección 10 del plan):
/// escritura atómica, protección completa de datos en iOS y directorio excluido de la copia
/// de seguridad. Borrar todo es borrar ese directorio.
public struct AlmacenFichero: Almacen {
    public static let nombreDirectorio = "Parapeto"
    public static let nombreFichero = "estado.json"

    public let directorio: URL

    public init(directorio: URL) {
        self.directorio = directorio
    }

    /// `Application Support/Parapeto/` de la app.
    public static func directorioPorDefecto() throws -> URL {
        let base = try FileManager.default.url(
            for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true
        )
        return base.appendingPathComponent(nombreDirectorio, isDirectory: true)
    }

    public var fichero: URL {
        directorio.appendingPathComponent(AlmacenFichero.nombreFichero, isDirectory: false)
    }

    private struct SoloEsquema: Decodable {
        let esquema: Int
    }

    public func cargar() throws -> Estado {
        guard FileManager.default.fileExists(atPath: fichero.path) else {
            return Estado.inicial()
        }
        let datos: Data
        do {
            datos = try Data(contentsOf: fichero)
        } catch {
            throw ErrorAlmacen.corrupto("no se pudo leer")
        }
        let decodificador = JSONDecoder()
        decodificador.dateDecodingStrategy = .iso8601
        guard let cabecera = try? decodificador.decode(SoloEsquema.self, from: datos) else {
            throw ErrorAlmacen.corrupto("no es un estado")
        }
        guard cabecera.esquema <= Estado.esquemaActual else {
            throw ErrorAlmacen.esquemaFuturo(cabecera.esquema)
        }
        do {
            return try decodificador.decode(Estado.self, from: datos)
        } catch {
            throw ErrorAlmacen.corrupto("no tiene la forma esperada")
        }
    }

    public func guardar(_ estado: Estado) throws {
        do {
            try prepararDirectorio()
            let codificador = JSONEncoder()
            codificador.dateEncodingStrategy = .iso8601
            codificador.outputFormatting = [.sortedKeys]
            let datos = try codificador.encode(estado)
            #if os(iOS)
            try datos.write(to: fichero, options: [.atomic, .completeFileProtection])
            #else
            try datos.write(to: fichero, options: [.atomic])
            #endif
        } catch {
            throw ErrorAlmacen.escritura(String(describing: error))
        }
    }

    public func borrar() throws {
        guard FileManager.default.fileExists(atPath: directorio.path) else { return }
        do {
            try FileManager.default.removeItem(at: directorio)
        } catch {
            throw ErrorAlmacen.escritura(String(describing: error))
        }
    }

    private func prepararDirectorio() throws {
        #if os(iOS)
        try FileManager.default.createDirectory(
            at: directorio,
            withIntermediateDirectories: true,
            attributes: [.protectionKey: FileProtectionType.complete]
        )
        #else
        try FileManager.default.createDirectory(at: directorio, withIntermediateDirectories: true)
        #endif
        #if canImport(Darwin)
        // El modelo de amenaza no debe acabar en una copia de iCloud a la que otra persona
        // tenga acceso. Consecuencia: no se conserva al cambiar de iPhone.
        var valores = URLResourceValues()
        valores.isExcludedFromBackup = true
        var destino = directorio
        try destino.setResourceValues(valores)
        #endif
    }
}
