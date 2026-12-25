import XCTest
@testable import Parapeto

final class ArranqueTests: XCTestCase {
    /// La app arranca y el contenido empaquetado en `Nucleo` se lee desde su bundle.
    func testArranca() throws {
        let medidas = try XCTUnwrap(Arranque.medidasEnCatalogo(), "El catálogo no se cargó desde la app")
        XCTAssertGreaterThan(medidas, 0)
    }
}
