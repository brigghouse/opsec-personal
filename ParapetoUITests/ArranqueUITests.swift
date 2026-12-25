import XCTest

final class ArranqueUITests: XCTestCase {
    @MainActor
    func testTituloVisible() {
        continueAfterFailure = false

        let app = XCUIApplication()
        app.launchArguments += ["-pruebas-memoria"]
        app.launch()

        let titulo = app.staticTexts["raiz.titulo"]
        XCTAssertTrue(titulo.waitForExistence(timeout: 30), "No aparece el título de la app")
        XCTAssertEqual(titulo.label, "Parapeto")
        XCTAssertTrue(app.staticTexts["raiz.catalogo"].exists, "El catálogo no se cargó en la app")
    }
}
