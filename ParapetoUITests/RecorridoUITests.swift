import XCTest

/// Recorrido principal y pantallas delicadas, con la app en memoria (nada toca el disco ni
/// sale de la app) y en español.
@MainActor
final class RecorridoUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    private func lanzar(_ extra: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments += ["-pruebas-memoria", "-AppleLanguages", "(es)", "-AppleLocale", "es_ES"] + extra
        app.launch()
        return app
    }

    private func elemento(_ app: XCUIApplication, _ id: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: id).firstMatch
    }

    /// Espera al elemento; si no está o no se puede tocar, desplaza hacia arriba hasta dar con él.
    @discardableResult
    private func buscar(
        _ app: XCUIApplication,
        _ id: String,
        espera: TimeInterval = 20,
        file: StaticString = #filePath,
        line: UInt = #line
    ) -> XCUIElement {
        let buscado = elemento(app, id)
        if !buscado.waitForExistence(timeout: espera) || !buscado.isHittable {
            var intentos = 0
            while intentos < 8, !(buscado.exists && buscado.isHittable) {
                app.swipeUp()
                intentos += 1
            }
        }
        XCTAssertTrue(buscado.waitForExistence(timeout: 5), "No aparece «\(id)»", file: file, line: line)
        return buscado
    }

    private func pulsar(_ app: XCUIApplication, _ id: String, file: StaticString = #filePath, line: UInt = #line) {
        let elemento = buscar(app, id, file: file, line: line)
        capturar(app, "antes de \(id)")
        elemento.tap()
    }

    /// Cambia de pestaña y comprueba que ha cambiado: un simulador recién arrancado puede
    /// tragarse el primer toque.
    private func pestana(_ app: XCUIApplication, _ nombre: String) {
        let enBarra = app.tabBars.buttons[nombre]
        guard enBarra.waitForExistence(timeout: 10) else {
            app.buttons[nombre].firstMatch.tap()
            return
        }
        for _ in 0..<4 {
            enBarra.tap()
            let elegida = XCTNSPredicateExpectation(predicate: NSPredicate(format: "isSelected == true"), object: enBarra)
            if XCTWaiter().wait(for: [elegida], timeout: 8) == .completed { break }
        }
        XCTAssertTrue(enBarra.isSelected, "No se abre la pestaña «\(nombre)»")
        capturar(app, nombre)
    }

    private func capturar(_ app: XCUIApplication, _ nombre: String) {
        let captura = XCTAttachment(screenshot: app.screenshot())
        captura.name = nombre
        captura.lifetime = .keepAlways
        add(captura)
    }

    /// Confirma «Borrar todo» en el aviso del sistema, que dice lo que no puede asegurar.
    private func confirmarBorrado(_ app: XCUIApplication) {
        let aviso = app.alerts.firstMatch
        XCTAssertTrue(aviso.waitForExistence(timeout: 10), "No se pide confirmación antes de borrar")
        let limite = aviso.staticTexts.containing(NSPredicate(format: "label CONTAINS 'No asegura'")).firstMatch
        XCTAssertTrue(limite.exists, "El aviso no dice lo que el borrado no asegura")
        capturar(app, "borrado")
        aviso.buttons["Borrar todo"].tap()
    }

    // MARK: Recorrido principal

    /// Bienvenida → cuestionario → perfil → plan → marcar una medida → borrado rápido.
    func testRecorridoPrincipal() {
        let app = lanzar()

        // Bienvenida: una pantalla, con el rastro que deja la app a la vista.
        XCTAssertTrue(elemento(app, "bienvenida.rastro").waitForExistence(timeout: 30))
        pulsar(app, "bienvenida.siguiente")

        // Preguntas: perfil A del plan, en cuatro pantallas. P3 no se pregunta.
        let respuestas: [(pregunta: String, opciones: [String])] = [
            ("activos", ["cuentas"]),
            ("adversarios", ["oportunista"]),
            ("consecuencia", ["perdida", "prevenir"]),
            ("esfuerzo", ["minimo"]),
        ]
        for respuesta in respuestas {
            XCTAssertTrue(
                elemento(app, "cuestionario.pregunta.\(respuesta.pregunta)").waitForExistence(timeout: 20),
                "No aparece la pregunta «\(respuesta.pregunta)»"
            )
            for opcion in respuesta.opciones {
                pulsar(app, "cuestionario.opcion.\(opcion)")
            }
            pulsar(app, "cuestionario.siguiente")
        }

        // Perfil y plan.
        XCTAssertTrue(elemento(app, "perfil.nivel").waitForExistence(timeout: 20))
        pulsar(app, "perfil.ver-plan")
        XCTAssertTrue(
            elemento(app, "plan.tramo.empieza").waitForExistence(timeout: 20),
            "El plan no tiene «Empieza por aquí»"
        )
        let muro = elemento(app, "plan.progreso")
        XCTAssertTrue(muro.label.hasPrefix("0 de "), "Progreso inicial inesperado: «\(muro.label)»")

        // Marcar la primera medida.
        let fila = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'plan.fila.' AND NOT identifier ENDSWITH '.marca'")).firstMatch
        XCTAssertTrue(fila.waitForExistence(timeout: 10))
        fila.tap()
        XCTAssertTrue(elemento(app, "medida.titulo").waitForExistence(timeout: 20))
        pulsar(app, "medida.hecha")
        XCTAssertTrue(elemento(app, "medida.deshacer").waitForExistence(timeout: 10), "La medida no quedó marcada")
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(muro.waitForExistence(timeout: 20))
        XCTAssertTrue(muro.label.hasPrefix("1 de "), "El progreso no subió: «\(muro.label)»")

        // Borrado rápido desde Ajustes: vuelve a la Bienvenida.
        pestana(app, "Ajustes")
        pulsar(app, "ajustes.borrar")
        confirmarBorrado(app)
        XCTAssertTrue(
            elemento(app, "bienvenida.borrado").waitForExistence(timeout: 20),
            "Tras borrar no se ve la Bienvenida"
        )
        XCTAssertFalse(elemento(app, "plan.progreso").exists)
    }

    // MARK: Plan

    func testPerfilBMuestraConCuidado() {
        let app = lanzar(["-pruebas-perfil", "B"])
        XCTAssertTrue(elemento(app, "plan.progreso").waitForExistence(timeout: 30))
        buscar(app, "plan.tramo.conCuidado")
        buscar(app, "plan.ayuda.conCuidado")
    }

    // MARK: Modos

    func testActivarModo() {
        let app = lanzar(["-pruebas-perfil", "A"])
        XCTAssertTrue(elemento(app, "plan.progreso").waitForExistence(timeout: 30))
        pestana(app, "Situaciones")
        pulsar(app, "modo.frontera")
        pulsar(app, "modo.frontera.activar")
        XCTAssertTrue(elemento(app, "modo.frontera.terminar").waitForExistence(timeout: 10))
        pestana(app, "Plan")
        XCTAssertTrue(
            elemento(app, "plan.modo.frontera").waitForExistence(timeout: 10),
            "El modo activo no está fijado en el plan"
        )
    }

    // MARK: Ayuda

    func testConfirmacionLlamada() {
        let app = lanzar(["-pruebas-perfil", "A"])
        XCTAssertTrue(elemento(app, "plan.progreso").waitForExistence(timeout: 30))
        pestana(app, "Ayuda")
        pulsar(app, "ayuda.emergencia")
        XCTAssertTrue(app.buttons["Llamar"].waitForExistence(timeout: 10), "No se pide confirmación antes de llamar")
    }

    // MARK: Bloqueo

    /// Con el bloqueo activado y la autenticación fallida no se ve el plan; desde ahí se
    /// puede borrar todo sin autenticarse.
    func testBorradoDesdeBloqueo() {
        let app = lanzar(["-pruebas-perfil", "B", "-pruebas-bloqueo", "-pruebas-autenticador", "falla"])
        XCTAssertTrue(elemento(app, "bloqueo.desbloquear").waitForExistence(timeout: 30))
        XCTAssertFalse(elemento(app, "plan.progreso").exists, "El plan se ve estando bloqueada")
        XCTAssertFalse(app.tabBars.firstMatch.exists)

        pulsar(app, "bloqueo.desbloquear")
        XCTAssertFalse(elemento(app, "plan.progreso").waitForExistence(timeout: 2))

        pulsar(app, "bloqueo.borrar")
        confirmarBorrado(app)
        XCTAssertTrue(elemento(app, "bienvenida.siguiente").waitForExistence(timeout: 20))
        XCTAssertTrue(elemento(app, "bienvenida.borrado").exists)
    }
}
