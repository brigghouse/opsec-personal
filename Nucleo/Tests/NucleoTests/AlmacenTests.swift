import XCTest
@testable import Nucleo

final class AlmacenTests: XCTestCase {
    private var raiz: URL!
    private var almacen: AlmacenFichero!

    override func setUpWithError() throws {
        raiz = FileManager.default.temporaryDirectory
            .appendingPathComponent("parapeto-pruebas-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: raiz, withIntermediateDirectories: true)
        almacen = AlmacenFichero(directorio: raiz.appendingPathComponent("Parapeto", isDirectory: true))
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: raiz)
    }

    private func estadoDeEjemplo() -> Estado {
        var estado = Estado.inicial(pais: .es)
        estado.respuestas = PerfilDePrueba.b
        estado.medidas["iphone.codigo"] = EstadoMedida(situacion: .hecha, fechaCambio: instante)
        estado.propios = ["frontera.papel"]
        estado.ajustes.bienvenidaVista = true
        return estado
    }

    private func existe(_ url: URL) -> Bool {
        FileManager.default.fileExists(atPath: url.path)
    }

    func testSinFicheroDevuelveElEstadoInicial() throws {
        XCTAssertEqual(try almacen.cargar(), Estado.inicial())
        XCTAssertFalse(existe(almacen.directorio), "Cargar no crea nada en disco")
    }

    func testGuardaYCarga() throws {
        let estado = estadoDeEjemplo()
        try almacen.guardar(estado)
        XCTAssertTrue(existe(almacen.fichero))
        XCTAssertEqual(try almacen.cargar(), estado)
        // Otro almacén sobre el mismo directorio lee lo mismo: no hay estado en memoria.
        XCTAssertEqual(try AlmacenFichero(directorio: almacen.directorio).cargar(), estado)
        // Solo hay un fichero: la escritura atómica no deja temporales.
        XCTAssertEqual(try FileManager.default.contentsOfDirectory(atPath: almacen.directorio.path), ["estado.json"])
    }

    func testBorradoDejaVacio() throws {
        try almacen.guardar(estadoDeEjemplo())
        let caches = raiz.appendingPathComponent("Caches", isDirectory: true)
        try FileManager.default.createDirectory(at: caches.appendingPathComponent("sub"), withIntermediateDirectories: true)
        try Data("x".utf8).write(to: caches.appendingPathComponent("resto.bin"))
        try Data("x".utf8).write(to: caches.appendingPathComponent("sub").appendingPathComponent("otro.bin"))
        let noExiste = raiz.appendingPathComponent("tmp-que-no-existe", isDirectory: true)

        var canceladas = 0
        let inicial = try Borrado.ejecutar(almacen: almacen, vaciando: [caches, noExiste]) { canceladas += 1 }

        XCTAssertEqual(canceladas, 1)
        XCTAssertEqual(inicial, Estado.inicial())
        XCTAssertFalse(existe(almacen.directorio), "El directorio del estado ya no existe")
        XCTAssertTrue(existe(caches), "La carpeta volátil se vacía, no se borra")
        XCTAssertEqual(try FileManager.default.contentsOfDirectory(atPath: caches.path), [])
        XCTAssertEqual(try almacen.cargar(), Estado.inicial())
        // Borrar dos veces no falla.
        XCTAssertNoThrow(try Borrado.ejecutar(almacen: almacen))
    }

    func testEsquemaFuturo() throws {
        try FileManager.default.createDirectory(at: almacen.directorio, withIntermediateDirectories: true)
        let futuro = Data(#"{"esquema": 99, "algo": "que esta version no entiende"}"#.utf8)
        try futuro.write(to: almacen.fichero)
        XCTAssertThrowsError(try almacen.cargar()) { error in
            XCTAssertEqual(error as? ErrorAlmacen, .esquemaFuturo(99))
        }
        XCTAssertEqual(try Data(contentsOf: almacen.fichero), futuro, "Cargar no sobrescribe")
    }

    func testCorrupto() throws {
        try FileManager.default.createDirectory(at: almacen.directorio, withIntermediateDirectories: true)
        for contenido in ["{ esto no es JSON", #"{"sin": "esquema"}"#, #"{"esquema": 1}"#] {
            let datos = Data(contenido.utf8)
            try datos.write(to: almacen.fichero)
            XCTAssertThrowsError(try almacen.cargar(), contenido) { error in
                guard case .corrupto? = error as? ErrorAlmacen else {
                    return XCTFail("Se esperaba corrupto y llegó \(error)")
                }
            }
            XCTAssertEqual(try Data(contentsOf: almacen.fichero), datos, "Cargar no sobrescribe")
        }
    }

    func testExcluidoDeCopia() throws {
        #if canImport(Darwin)
        try almacen.guardar(estadoDeEjemplo())
        let valores = try almacen.directorio.resourceValues(forKeys: [.isExcludedFromBackupKey])
        XCTAssertEqual(valores.isExcludedFromBackup, true)
        #else
        throw XCTSkip("La exclusión de la copia de seguridad solo existe en plataformas de Apple")
        #endif
    }

    func testAlmacenMemoria() throws {
        let memoria = AlmacenMemoria()
        XCTAssertEqual(try memoria.cargar(), Estado.inicial())
        let estado = estadoDeEjemplo()
        try memoria.guardar(estado)
        XCTAssertEqual(try memoria.cargar(), estado)
        XCTAssertEqual(try Borrado.ejecutar(almacen: memoria), Estado.inicial())
        XCTAssertEqual(try memoria.cargar(), Estado.inicial())
    }
}
