import XCTest

/// Capturas de las pantallas que el recorrido principal no visita: los cinco modos, varias
/// medidas, la ayuda del Reino Unido en inglés, la letra más grande y el modo oscuro. Sirven
/// para mirarlas; lo que se comprueba es que las pantallas abren y tienen contenido.
@MainActor
final class CapturasUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    private func lanzar(_ perfil: String, idioma: String = "es", extra: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        let region = idioma == "es" ? "es_ES" : "en_GB"
        app.launchArguments += ["-pruebas-memoria", "-pruebas-perfil", perfil,
                                "-AppleLanguages", "(\(idioma))", "-AppleLocale", region] + extra
        app.launch()
        return app
    }

    private func elemento(_ app: XCUIApplication, _ id: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: id).firstMatch
    }

    private func capturar(_ app: XCUIApplication, _ nombre: String) {
        let captura = XCTAttachment(screenshot: app.screenshot())
        captura.name = nombre
        captura.lifetime = .keepAlways
        add(captura)
    }

    /// Luminosidad media de la pantalla, de 0 (negro) a 1 (blanco).
    private func luminosidad(_ app: XCUIApplication) -> Double {
        guard let imagen = app.screenshot().image.cgImage else { return 1 }
        var pixel: [UInt8] = [0]
        let contexto = CGContext(data: &pixel, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 1,
                                 space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue)
        contexto?.interpolationQuality = .medium
        contexto?.draw(imagen, in: CGRect(x: 0, y: 0, width: 1, height: 1))
        return Double(pixel[0]) / 255
    }

    private func recorrer(_ app: XCUIApplication, _ nombre: String, pantallas: Int) {
        capturar(app, "\(nombre) 0")
        for numero in 1..<max(2, pantallas) {
            app.swipeUp()
            capturar(app, "\(nombre) \(numero)")
        }
    }

    private func abrir(_ app: XCUIApplication, _ id: String, desplazar: Int = 14) {
        let buscado = elemento(app, id)
        _ = buscado.waitForExistence(timeout: 5)
        var intentos = 0
        while intentos < desplazar, !(buscado.exists && buscado.isHittable) {
            app.swipeUp()
            intentos += 1
        }
        XCTAssertTrue(buscado.exists, "No aparece «\(id)»")
        buscado.tap()
    }

    private func pestana(_ app: XCUIApplication, _ numero: Int) {
        let boton = app.tabBars.buttons.element(boundBy: numero)
        XCTAssertTrue(boton.waitForExistence(timeout: 30))
        for _ in 0..<4 {
            boton.tap()
            if boton.isSelected { return }
            _ = XCTWaiter().wait(for: [XCTestExpectation(description: "espera")], timeout: 2)
        }
    }

    private func volver(_ app: XCUIApplication) {
        app.navigationBars.buttons.firstMatch.tap()
    }

    func testCapturasModos() {
        let app = lanzar("B")
        pestana(app, 1)
        for modo in ["frontera", "manifestacion", "viaje-trabajo", "ruptura", "doxxing"] {
            abrir(app, "modo.\(modo)", desplazar: 3)
            if modo == "ruptura" {
                XCTAssertTrue(elemento(app, "ruptura.ayuda").waitForExistence(timeout: 10), "Falta el aviso previo")
                capturar(app, "ruptura aviso")
                abrir(app, "ruptura.seguir", desplazar: 2)
            }
            XCTAssertTrue(elemento(app, "modo.\(modo).activar").waitForExistence(timeout: 10))
            recorrer(app, modo, pantallas: 4)
            volver(app)
        }
    }

    func testCapturasMedidas() {
        let app = lanzar("B")
        XCTAssertTrue(elemento(app, "plan.hilada").waitForExistence(timeout: 30))
        for medida in ["iphone.revisar-compartido", "huella.evidencias", "iphone.codigo"] {
            abrir(app, "plan.fila.\(medida)")
            XCTAssertTrue(elemento(app, "medida.titulo").waitForExistence(timeout: 10))
            recorrer(app, medida, pantallas: 3)
            volver(app)
        }
    }

    func testCapturasInglesReinoUnido() {
        let app = lanzar("D", idioma: "en", extra: ["-pruebas-pais", "gb"])
        XCTAssertTrue(elemento(app, "plan.hilada").waitForExistence(timeout: 30))
        recorrer(app, "en plan", pantallas: 2)
        pestana(app, 1)
        capturar(app, "en modos")
        pestana(app, 2)
        XCTAssertTrue(app.buttons["Call 999"].waitForExistence(timeout: 10), "En el Reino Unido, el 999 va primero")
        recorrer(app, "en ayuda", pantallas: 4)
        abrir(app, "ayuda.web.int.accessnow", desplazar: 6)
        XCTAssertTrue(app.buttons["Open"].waitForExistence(timeout: 10), "No se avisa antes de abrir una web")
        capturar(app, "en salida")
        app.terminate()

        let ajustes = lanzar("D", idioma: "en", extra: ["-pruebas-pais", "gb"])
        pestana(ajustes, 3)
        for pagina in ["ajustes.limites", "ajustes.rastro", "ajustes.privacidad", "ajustes.fuentes"] {
            abrir(ajustes, pagina, desplazar: 4)
            _ = ajustes.navigationBars.firstMatch.waitForExistence(timeout: 5)
            recorrer(ajustes, "en \(pagina)", pantallas: 2)
            volver(ajustes)
        }
        for enlace in ["ajustes.politica", "ajustes.soporte"] {
            abrir(ajustes, enlace, desplazar: 4)
            XCTAssertTrue(ajustes.buttons["Open"].waitForExistence(timeout: 10), "«\(enlace)» no avisa antes de salir")
            ajustes.buttons["Open"].tap()
        }
        capturar(ajustes, "en ajustes")
    }

    // MARK: Ficha de la App Store

    /// Solo con `CAPTURAS_TIENDA=1` (flujo `capturas`). Perfil A, el del robo o el descuido: la
    /// ficha la ve cualquiera, y no debe enseñar el plan de alguien a quien maltratan o vigilan.
    private func capturasTienda(_ idioma: String) throws {
        try XCTSkipUnless(ProcessInfo.processInfo.environment["CAPTURAS_TIENDA"] == "1", "Solo en el flujo «capturas»")
        let plan = lanzar("A", idioma: idioma)
        XCTAssertTrue(elemento(plan, "plan.hilada").waitForExistence(timeout: 60))
        capturar(plan, "tienda-\(idioma)-1-plan")
        plan.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'plan.fila.'")).firstMatch.tap()
        XCTAssertTrue(elemento(plan, "medida.titulo").waitForExistence(timeout: 20))
        capturar(plan, "tienda-\(idioma)-2-medida")
        pestana(plan, 1)
        abrir(plan, "modo.viaje-trabajo", desplazar: 3)
        XCTAssertTrue(elemento(plan, "modo.viaje-trabajo.activar").waitForExistence(timeout: 20))
        capturar(plan, "tienda-\(idioma)-4-viaje")
        pestana(plan, 3)
        abrir(plan, "ajustes.limites", desplazar: 4)
        _ = plan.navigationBars.firstMatch.waitForExistence(timeout: 5)
        capturar(plan, "tienda-\(idioma)-5-limites")
        plan.terminate()

        let nueva = XCUIApplication()
        nueva.launchArguments = ["-pruebas-memoria", "-AppleLanguages", "(\(idioma))",
                                 "-AppleLocale", idioma == "es" ? "es_ES" : "en_GB"]
        nueva.launch()
        for _ in 0..<3 {
            let siguiente = elemento(nueva, "bienvenida.siguiente")
            XCTAssertTrue(siguiente.waitForExistence(timeout: 60))
            siguiente.tap()
        }
        XCTAssertTrue(elemento(nueva, "cuestionario.opcion.cuentas").waitForExistence(timeout: 20))
        elemento(nueva, "cuestionario.opcion.cuentas").tap()
        capturar(nueva, "tienda-\(idioma)-3-preguntas")
    }

    func testTiendaEspanol() throws { try capturasTienda("es") }
    func testTiendaIngles() throws { try capturasTienda("en") }

    func testCapturasLetraGrande() {
        let app = lanzar("B", extra: ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
        XCTAssertTrue(elemento(app, "plan.hilada").waitForExistence(timeout: 30))
        recorrer(app, "grande plan", pantallas: 3)
        for (numero, nombre) in [(1, "grande modos"), (2, "grande ayuda"), (3, "grande ajustes")] {
            pestana(app, numero)
            recorrer(app, nombre, pantallas: 3)
        }
        abrir(app, "ajustes.borrar")
        XCTAssertTrue(elemento(app, "borrado.mantener").waitForExistence(timeout: 10))
        recorrer(app, "grande borrado", pantallas: 2)
        app.terminate()

        let modo = lanzar("B", extra: ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
        pestana(modo, 1)
        abrir(modo, "modo.ruptura")
        XCTAssertTrue(elemento(modo, "ruptura.ayuda").waitForExistence(timeout: 10))
        recorrer(modo, "grande ruptura", pantallas: 2)
    }

    func testCapturasOscuro() {
        let app = lanzar("B", extra: ["-pruebas-oscuro"])
        XCTAssertTrue(elemento(app, "plan.hilada").waitForExistence(timeout: 30))
        XCTAssertLessThan(luminosidad(app), 0.4, "La captura no está en modo oscuro")
        recorrer(app, "oscuro plan", pantallas: 3)
        pestana(app, 1)
        capturar(app, "oscuro modos")
        abrir(app, "modo.frontera", desplazar: 2)
        recorrer(app, "oscuro frontera", pantallas: 2)
        pestana(app, 2)
        recorrer(app, "oscuro ayuda", pantallas: 2)
        pestana(app, 3)
        abrir(app, "ajustes.borrar")
        XCTAssertTrue(elemento(app, "borrado.mantener").waitForExistence(timeout: 10))
        capturar(app, "oscuro borrado")
    }

    /// Con una hoja abierta, salir y volver con la autenticación fallida: ni el plan ni la
    /// hoja se ven detrás del bloqueo.
    func testElBloqueoCierraLasHojas() {
        let app = lanzar("B", extra: ["-pruebas-bloqueo", "-pruebas-autenticador", "una-vez"])
        XCTAssertTrue(elemento(app, "plan.hilada").waitForExistence(timeout: 30), "El primer desbloqueo falla")
        abrir(app, "plan.nivel", desplazar: 2)
        abrir(app, "perfil.ayuda", desplazar: 4)
        XCTAssertTrue(elemento(app, "ayuda.emergencia").waitForExistence(timeout: 10))

        XCUIDevice.shared.press(.home)
        capturar(app, "fuera de la app")
        app.activate()
        XCTAssertTrue(elemento(app, "bloqueo.desbloquear").waitForExistence(timeout: 20))
        capturar(app, "bloqueo al volver")
        XCTAssertFalse(elemento(app, "ayuda.emergencia").exists, "La hoja de ayuda sigue sobre el bloqueo")
        XCTAssertFalse(elemento(app, "perfil.nivel").exists)
        XCTAssertFalse(app.tabBars.firstMatch.exists)
        XCTAssertTrue(elemento(app, "bloqueo.desbloquear").isHittable)
    }
}
