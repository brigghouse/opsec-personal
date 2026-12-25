import XCTest
@testable import Nucleo

final class TextoTests: XCTestCase {
    func testTextoEligeIdioma() {
        let saludo = Texto(es: "Hola", en: "Hello")
        XCTAssertEqual(saludo.valor(en: .es), "Hola")
        XCTAssertEqual(saludo.valor(en: .en), "Hello")
    }

    func testIdiomaPreferido() {
        XCTAssertEqual(Idioma.preferido(["es-ES", "en-GB"]), .es)
        XCTAssertEqual(Idioma.preferido(["es-419"]), .es)
        XCTAssertEqual(Idioma.preferido(["en-GB", "es-ES"]), .en)
        XCTAssertEqual(Idioma.preferido(["fr-FR"]), .en)
        XCTAssertEqual(Idioma.preferido([]), .en)
    }

    func testTextoSinUnIdiomaFalla() {
        XCTAssertThrowsError(try decodificar(Texto.self, #"{"es": "Hola"}"#))
        XCTAssertThrowsError(try decodificar(Texto.self, #"{"es": "Hola", "en": "  "}"#))
        XCTAssertNoThrow(try decodificar(Texto.self, #"{"es": "Hola", "en": "Hello"}"#))
    }

    func testVersionIOSComparaPorComponentes() throws {
        let v173 = try XCTUnwrap(VersionIOS("17.3"))
        let v1710 = try XCTUnwrap(VersionIOS("17.10"))
        let v18 = try XCTUnwrap(VersionIOS("18"))
        XCTAssertTrue(v173 < v1710)
        XCTAssertTrue(v1710 < v18)
        XCTAssertEqual(v18, VersionIOS(mayor: 18, menor: 0, parche: 0))
        XCTAssertFalse(v18 < VersionIOS(mayor: 18))
        XCTAssertNil(VersionIOS("17.x"))
        XCTAssertNil(VersionIOS(""))
        XCTAssertNil(VersionIOS("1.2.3.4"))
    }
}
