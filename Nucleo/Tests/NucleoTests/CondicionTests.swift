import XCTest
@testable import Nucleo

final class CondicionTests: XCTestCase {
    // MARK: Carga (6.3: exactamente una clave)

    func testDecodificaLasSieteFormas() throws {
        XCTAssertEqual(try decodificar(Condicion.self, #"{"siempre": true}"#), .siempre)
        XCTAssertEqual(try decodificar(Condicion.self, #"{"tiene": "usa:signal"}"#), .tiene("usa:signal"))
        XCTAssertEqual(try decodificar(Condicion.self, #"{"riesgoMin": 3}"#), .riesgoMin(3))
        XCTAssertEqual(try decodificar(Condicion.self, #"{"toleranciaMin": 2}"#), .toleranciaMin(2))
        XCTAssertEqual(
            try decodificar(Condicion.self, #"{"todos": [{"riesgoMin": 4}, {"tiene": "a"}]}"#),
            .todos([.riesgoMin(4), .tiene("a")])
        )
        XCTAssertEqual(
            try decodificar(Condicion.self, #"{"alguno": [{"tiene": "a"}, {"tiene": "b"}]}"#),
            .alguno([.tiene("a"), .tiene("b")])
        )
        XCTAssertEqual(try decodificar(Condicion.self, #"{"no": {"tiene": "a"}}"#), .no(.tiene("a")))
    }

    func testCondicionInvalidaFalla() {
        // Dos claves.
        XCTAssertThrowsError(try decodificar(Condicion.self, #"{"siempre": true, "riesgoMin": 2}"#))
        // Clave desconocida.
        XCTAssertThrowsError(try decodificar(Condicion.self, #"{"quizas": true}"#))
        // Ninguna clave.
        XCTAssertThrowsError(try decodificar(Condicion.self, "{}"))
        // Listas vacías, valores fuera de rango y «siempre» falso.
        XCTAssertThrowsError(try decodificar(Condicion.self, #"{"todos": []}"#))
        XCTAssertThrowsError(try decodificar(Condicion.self, #"{"alguno": []}"#))
        XCTAssertThrowsError(try decodificar(Condicion.self, #"{"riesgoMin": 5}"#))
        XCTAssertThrowsError(try decodificar(Condicion.self, #"{"toleranciaMin": 0}"#))
        XCTAssertThrowsError(try decodificar(Condicion.self, #"{"siempre": false}"#))
        // Una condición inválida dentro de otra también falla.
        XCTAssertThrowsError(try decodificar(Condicion.self, #"{"no": {"tiene": "a", "siempre": true}}"#))
    }

    func testCodificaYVuelveADecodificar() throws {
        let original = Condicion.alguno([.tiene("a"), .todos([.riesgoMin(4), .no(.tiene("b"))]), .siempre])
        let datos = try JSONEncoder().encode(original)
        XCTAssertEqual(try JSONDecoder().decode(Condicion.self, from: datos), original)
    }

    func testSenalesDeUnaCondicion() {
        let condicion = Condicion.alguno([.tiene("a"), .todos([.riesgoMin(4), .no(.tiene("b"))])])
        XCTAssertEqual(condicion.senales, ["a", "b"])
    }

    // MARK: Evaluación

    func testSiempre() {
        XCTAssertTrue(Evaluador.cumple(.siempre, perfil: perfil()))
    }

    func testTiene() {
        let p = perfil(senales: ["usa:signal"])
        XCTAssertTrue(Evaluador.cumple(.tiene("usa:signal"), perfil: p))
        XCTAssertFalse(Evaluador.cumple(.tiene("usa:whatsapp"), perfil: p))
    }

    func testRiesgoMin() {
        XCTAssertTrue(Evaluador.cumple(.riesgoMin(3), perfil: perfil(riesgo: 3)))
        XCTAssertTrue(Evaluador.cumple(.riesgoMin(3), perfil: perfil(riesgo: 4)))
        XCTAssertFalse(Evaluador.cumple(.riesgoMin(3), perfil: perfil(riesgo: 2)))
    }

    func testToleranciaMin() {
        XCTAssertTrue(Evaluador.cumple(.toleranciaMin(2), perfil: perfil(tolerancia: 2)))
        XCTAssertFalse(Evaluador.cumple(.toleranciaMin(3), perfil: perfil(tolerancia: 2)))
    }

    func testTodos() {
        let p = perfil(riesgo: 4, senales: ["a"])
        XCTAssertTrue(Evaluador.cumple(.todos([.riesgoMin(4), .tiene("a")]), perfil: p))
        XCTAssertFalse(Evaluador.cumple(.todos([.riesgoMin(4), .tiene("b")]), perfil: p))
    }

    func testAlguno() {
        let p = perfil(senales: ["a"])
        XCTAssertTrue(Evaluador.cumple(.alguno([.tiene("b"), .tiene("a")]), perfil: p))
        XCTAssertFalse(Evaluador.cumple(.alguno([.tiene("b"), .tiene("c")]), perfil: p))
    }

    func testNo() {
        let p = perfil(senales: ["a"])
        XCTAssertFalse(Evaluador.cumple(.no(.tiene("a")), perfil: p))
        XCTAssertTrue(Evaluador.cumple(.no(.tiene("b")), perfil: p))
    }

    func testAnidamientoDeTresNiveles() {
        // alguno( estado, todos( riesgoMin 4, no( tiene compartido ) ) )
        let condicion = Condicion.alguno([
            .tiene("adversario:estado"),
            .todos([.riesgoMin(4), .no(.tiene("contexto:compartido"))])
        ])
        XCTAssertTrue(Evaluador.cumple(condicion, perfil: perfil(riesgo: 1, senales: ["adversario:estado"])))
        XCTAssertTrue(Evaluador.cumple(condicion, perfil: perfil(riesgo: 4)))
        XCTAssertFalse(Evaluador.cumple(condicion, perfil: perfil(riesgo: 4, senales: ["contexto:compartido"])))
        XCTAssertFalse(Evaluador.cumple(condicion, perfil: perfil(riesgo: 3)))
    }
}
