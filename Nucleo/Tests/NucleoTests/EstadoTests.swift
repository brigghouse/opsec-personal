import XCTest
@testable import Nucleo

final class EstadoTests: XCTestCase {
    func testEstadoInicial() {
        let estado = Estado.inicial(pais: .es)
        XCTAssertEqual(estado.esquema, 1)
        XCTAssertNil(estado.respuestas)
        XCTAssertTrue(estado.medidas.isEmpty)
        XCTAssertTrue(estado.propios.isEmpty)
        XCTAssertTrue(estado.modos.isEmpty)
        XCTAssertFalse(estado.ajustes.bloqueo, "El bloqueo viene desactivado")
        XCTAssertEqual(estado.ajustes.recordatorioDias, 0, "El recordatorio viene desactivado")
        XCTAssertEqual(estado.ajustes.pais, .es)
        XCTAssertFalse(estado.ajustes.bienvenidaVista)
    }

    func testCodificaYVuelveADecodificar() throws {
        var estado = Estado.inicial(pais: .gb)
        estado.respuestas = PerfilDePrueba.c
        estado.medidas["iphone.codigo"] = EstadoMedida(situacion: .hecha, fechaCambio: instante)
        estado.medidas["iphone.robo"] = EstadoMedida(
            situacion: .pospuesta, fechaCambio: instante, posponerHasta: instante.addingTimeInterval(7 * unDia)
        )
        estado.propios = ["frontera.papel"]
        estado.modos = [ModoActivo(modo: "frontera", activadoEl: instante, fechaEvento: instante.addingTimeInterval(unDia))]
        estado.ajustes.bloqueo = true
        estado.ajustes.recordatorioDias = 90

        let codificador = JSONEncoder()
        codificador.dateEncodingStrategy = .iso8601
        let decodificador = JSONDecoder()
        decodificador.dateDecodingStrategy = .iso8601
        let datos = try codificador.encode(estado)
        XCTAssertEqual(try decodificador.decode(Estado.self, from: datos), estado)

        // Lo guardado son identificadores y fechas: ningún texto del contenido.
        let json = try XCTUnwrap(String(data: datos, encoding: .utf8))
        XCTAssertFalse(json.contains("Signal"))
        XCTAssertTrue(json.contains("\"signal\""))
    }
}
