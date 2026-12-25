import XCTest
@testable import Nucleo

/// Reglas del cuestionario, de los modos y de la ayuda que usa la interfaz.
final class FlujoTests: XCTestCase {
    private var real: Catalogo!

    override func setUpWithError() throws {
        real = try Catalogo.cargar()
    }

    private var cuestionario: Cuestionario { real.cuestionario }

    private func pregunta(_ id: String) throws -> Pregunta {
        try XCTUnwrap(cuestionario.pregunta(id))
    }

    // MARK: Cuestionario

    func testP3SoloSeHaceConAlguienDelEntorno() throws {
        let sinNada = FlujoCuestionario.preguntas(cuestionario, respuestas: nil).map(\.id)
        XCTAssertFalse(sinNada.contains("acceso"))
        XCTAssertEqual(sinNada.count, cuestionario.preguntas.count - 1)

        var respuestas = Respuestas(fecha: instante)
        respuestas.alternar("conocido", en: try pregunta("adversarios"))
        let conConocido = FlujoCuestionario.preguntas(cuestionario, respuestas: respuestas).map(\.id)
        XCTAssertEqual(conConocido, cuestionario.preguntas.map(\.id))
    }

    func testMinimoYMaximo() throws {
        let activos = try pregunta("activos")
        var respuestas = Respuestas(fecha: instante)
        XCTAssertFalse(FlujoCuestionario.cumpleMinimo(activos, respuestas: respuestas))
        XCTAssertFalse(FlujoCuestionario.cumpleMinimo(activos, respuestas: nil))
        for id in ["ubicacion", "comunicaciones", "cuentas"] {
            XCTAssertTrue(respuestas.alternar(id, en: activos))
        }
        XCTAssertTrue(FlujoCuestionario.cumpleMinimo(activos, respuestas: respuestas))
        XCTAssertFalse(FlujoCuestionario.maximoAlcanzado(activos, respuestas: respuestas))
        XCTAssertTrue(respuestas.alternar("fotos", en: activos))
        XCTAssertTrue(FlujoCuestionario.maximoAlcanzado(activos, respuestas: respuestas))
        XCTAssertFalse(respuestas.alternar("dinero", en: activos), "No se pasa de cuatro")
        XCTAssertEqual(FlujoCuestionario.elegidas(activos, respuestas: respuestas).count, 4)

        // El contexto puede quedar vacío.
        XCTAssertTrue(FlujoCuestionario.cumpleMinimo(try pregunta("contexto"), respuestas: respuestas))
    }

    func testNoLoSeDesmarcaLasDemas() throws {
        let adversarios = try pregunta("adversarios")
        var respuestas = Respuestas(fecha: instante)
        respuestas.alternar("oportunista", en: adversarios)
        respuestas.alternar("acosador", en: adversarios)
        respuestas.alternar("nose", en: adversarios)
        XCTAssertEqual(respuestas.elegidas["adversarios"], ["nose"])
        respuestas.alternar("estado", en: adversarios)
        XCTAssertEqual(respuestas.elegidas["adversarios"], ["estado"])
    }

    func testPrimeraSinResponder() throws {
        XCTAssertEqual(FlujoCuestionario.primeraSinResponder(cuestionario, respuestas: nil), 0)

        var respuestas = Respuestas(fecha: instante)
        respuestas.alternar("cuentas", en: try pregunta("activos"))
        XCTAssertEqual(FlujoCuestionario.primeraSinResponder(cuestionario, respuestas: respuestas), 1)

        // Una pregunta saltada (clave presente y vacía) no se vuelve a preguntar al retomar.
        respuestas.elegidas["adversarios"] = []
        XCTAssertEqual(FlujoCuestionario.primeraSinResponder(cuestionario, respuestas: respuestas), 2)

        var completas = PerfilDePrueba.b
        completas.elegidas["contexto"] = []
        XCTAssertNil(FlujoCuestionario.primeraSinResponder(cuestionario, respuestas: completas))
    }

    func testLimpiarQuitaLaRespuestaDeP3() throws {
        var respuestas = PerfilDePrueba.b
        XCTAssertEqual(respuestas.elegidas["acceso"], ["ahora"])
        respuestas.alternar("conocido", en: try pregunta("adversarios"))
        respuestas.alternar("oportunista", en: try pregunta("adversarios"))
        FlujoCuestionario.limpiar(&respuestas, cuestionario: cuestionario)
        XCTAssertNil(respuestas.elegidas["acceso"])
        let perfil = Perfil.calcular(respuestas: respuestas, pais: .es, cuestionario: cuestionario)
        XCTAssertFalse(perfil.sigilo)
    }

    // MARK: Estado de medidas

    func testMarcarYDeshacer() {
        var estado = Estado.inicial()
        estado.marcar("a.uno", .hecha, ahora: instante)
        XCTAssertEqual(estado.medidas["a.uno"], EstadoMedida(situacion: .hecha, fechaCambio: instante))
        estado.marcar("a.uno", .pospuesta, ahora: instante, dias: 30)
        XCTAssertEqual(estado.medidas["a.uno"]?.posponerHasta, instante.addingTimeInterval(30 * unDia))
        estado.marcar("a.uno", .noAplica, ahora: instante)
        XCTAssertEqual(estado.medidas["a.uno"]?.situacion, .noAplica)
        XCTAssertNil(estado.medidas["a.uno"]?.posponerHasta)
        estado.marcar("a.uno", .pendiente, ahora: instante)
        XCTAssertNil(estado.medidas["a.uno"])
    }

    // MARK: Modos

    private func catalogoDeModos() throws -> Catalogo {
        let medidas = [
            medida("iphone.uno"),
            medida("iphone.dos"),
            medida("iphone.wasap", cuando: .tiene("usa:whatsapp")),
            medida("iphone.riesgo", nivelMin: 4, cuando: .riesgoMin(4)),
        ]
        let propio = ElementoPropio(id: "prueba.papel", titulo: texto("papel"), detalle: texto("detalle"), fuentes: ["apple"])
        let modo = Modo(
            id: "prueba", titulo: texto("prueba"), resumen: texto("resumen"), aviso: texto("aviso"),
            fases: [
                FaseModo(id: "antes", titulo: texto("antes"), elementos: [.medida("iphone.uno"), .propio(propio)]),
                FaseModo(id: "durante", titulo: texto("durante"), elementos: [.medida("iphone.wasap"), .medida("iphone.dos")]),
                FaseModo(id: "despues", titulo: texto("despues"), elementos: [.medida("iphone.riesgo")]),
            ]
        )
        return try Catalogo(
            cuestionario: real.cuestionario, versionIOSPasos: "26.5", medidas: medidas, modos: [modo],
            fuentes: real.fuentes, recursos: real.recursos
        )
    }

    func testModoOcultaLoDeAppsQueNoSeUsan() throws {
        let catalogo = try catalogoDeModos()
        let modo = try XCTUnwrap(catalogo.modo("prueba"))
        var estado = Estado.inicial()

        // Sin WhatsApp: su medida no aparece. La de riesgo 4 aparece aunque el perfil sea bajo.
        estado.respuestas = PerfilDePrueba.a
        XCTAssertEqual(Modos.elementos(de: modo.fases[1], catalogo: catalogo, estado: estado).map(\.id), ["iphone.dos"])
        XCTAssertEqual(Modos.elementos(de: modo.fases[2], catalogo: catalogo, estado: estado).map(\.id), ["iphone.riesgo"])

        estado.respuestas?.usa = ["whatsapp"]
        XCTAssertEqual(
            Modos.elementos(de: modo.fases[1], catalogo: catalogo, estado: estado).map(\.id),
            ["iphone.wasap", "iphone.dos"]
        )
    }

    func testModoComparteEstado() throws {
        let catalogo = try catalogoDeModos()
        let modo = try XCTUnwrap(catalogo.modo("prueba"))
        var estado = Estado.inicial()
        estado.respuestas = PerfilDePrueba.a

        XCTAssertEqual(
            Modos.progreso(de: modo, catalogo: catalogo, estado: estado),
            ProgresoModo(fase: 1, fases: 3, hechos: 0, total: 4)
        )

        // Marcar en el modo es marcar en el plan: es el mismo estado.
        estado.marcar("iphone.uno", .hecha, ahora: instante)
        estado.alternarPropio("prueba.papel")
        let primera = Modos.elementos(de: modo.fases[0], catalogo: catalogo, estado: estado)
        XCTAssertEqual(primera.map(\.hecho), [true, true])
        XCTAssertEqual(
            Modos.progreso(de: modo, catalogo: catalogo, estado: estado),
            ProgresoModo(fase: 2, fases: 3, hechos: 2, total: 4)
        )
        let perfil = Perfil.calcular(respuestas: estado.respuestas, pais: .es, cuestionario: catalogo.cuestionario)
        let plan = GeneradorPlan.generar(perfil: perfil, catalogo: catalogo, estado: estado, ahora: instante, versionIOS: ios26)
        XCTAssertEqual(plan.tramo(de: "iphone.uno"), .hechas)

        estado.alternarPropio("prueba.papel")
        XCTAssertFalse(estado.propios.contains("prueba.papel"))

        estado.marcar("iphone.dos", .hecha, ahora: instante)
        estado.marcar("iphone.riesgo", .hecha, ahora: instante)
        estado.alternarPropio("prueba.papel")
        XCTAssertEqual(
            Modos.progreso(de: modo, catalogo: catalogo, estado: estado),
            ProgresoModo(fase: 3, fases: 3, hechos: 4, total: 4)
        )
    }

    func testActivarYTerminarModo() {
        var estado = Estado.inicial()
        XCTAssertNil(estado.modoActivo("frontera"))
        estado.activar(modo: "frontera", ahora: instante)
        estado.activar(modo: "doxxing", ahora: instante.addingTimeInterval(60))
        XCTAssertEqual(estado.modosActivos.map(\.modo), ["frontera", "doxxing"])

        let evento = instante.addingTimeInterval(3 * unDia)
        estado.fijarFechaEvento(evento, modo: "frontera")
        XCTAssertEqual(estado.modoActivo("frontera")?.fechaEvento, evento)

        estado.terminar(modo: "frontera", ahora: instante.addingTimeInterval(unDia))
        XCTAssertNil(estado.modoActivo("frontera"))
        XCTAssertEqual(estado.modosActivos.map(\.modo), ["doxxing"])
        XCTAssertEqual(estado.modos.count, 2, "Se conserva el último cierre")

        // Reactivar sustituye el cierre anterior: una sola entrada por modo.
        estado.activar(modo: "frontera", ahora: instante.addingTimeInterval(2 * unDia))
        XCTAssertEqual(estado.modos.filter { $0.modo == "frontera" }.count, 1)
        XCTAssertNotNil(estado.modoActivo("frontera"))

        estado.terminar(modo: "inexistente", ahora: instante)
        XCTAssertEqual(estado.modos.count, 2)
    }

    // MARK: Ayuda

    private func recursosDePrueba() -> [Recurso] {
        [
            Recurso(id: "gb.999", pais: .gb, nombre: texto("999"), para: texto("x"), telefono: "999", emergencia: true, orden: 1),
            Recurso(id: "gb.linea", pais: .gb, nombre: texto("linea"), para: texto("x"), telefono: "0808", web: "https://example.org", orden: 2),
            Recurso(id: "es.112", pais: .es, nombre: texto("112"), para: texto("x"), telefono: "112", emergencia: true, orden: 1),
            Recurso(id: "es.b", pais: .es, nombre: texto("b"), para: texto("x"), web: "https://example.org", orden: 3),
            Recurso(id: "es.a", pais: .es, nombre: texto("a"), para: texto("x"), telefono: "016", web: "https://example.org",
                    verificado: "2026-12-25", orden: 2),
            Recurso(id: "int.x", pais: .int, nombre: texto("x"), para: texto("x"), web: "https://example.org", orden: 1),
        ]
    }

    func testAyudaOrdenaPorPais() {
        let recursos = recursosDePrueba()

        let es = Ayuda.pantalla(recursos: recursos, pais: .es)
        XCTAssertEqual(es.emergencia?.id, "es.112")
        XCTAssertEqual(es.grupos.map(\.ambito), [.es, .gb, .int])
        XCTAssertEqual(es.grupos[0].recursos.map(\.id), ["es.a", "es.b"])
        XCTAssertEqual(es.grupos[1].recursos.map(\.id), ["gb.999", "gb.linea"])

        let gb = Ayuda.pantalla(recursos: recursos, pais: .gb)
        XCTAssertEqual(gb.emergencia?.id, "gb.999")
        XCTAssertEqual(gb.grupos.map(\.ambito), [.gb, .es, .int])
        XCTAssertEqual(gb.grupos[0].recursos.map(\.id), ["gb.linea"])

        let otro = Ayuda.pantalla(recursos: recursos, pais: .otro)
        XCTAssertEqual(otro.emergencia?.id, "es.112")
        XCTAssertEqual(otro.grupos.map(\.ambito), [.int, .es, .gb])
    }

    func testAyudaSinVerificarNoDaTelefono() {
        let pantalla = Ayuda.pantalla(recursos: recursosDePrueba(), pais: .gb)
        let linea = pantalla.grupos[0].recursos[0]
        XCTAssertNil(linea.telefonoVisible, "Sin fecha de verificación no se enseña el teléfono")
        XCTAssertEqual(pantalla.emergencia?.telefonoVisible, "999")
        let verificado = Ayuda.pantalla(recursos: recursosDePrueba(), pais: .es).grupos[0].recursos[0]
        XCTAssertEqual(verificado.telefonoVisible, "016")
    }

    func testAyudaConElCatalogoReal() {
        for pais in Pais.allCases {
            let pantalla = Ayuda.pantalla(recursos: real.recursos, pais: pais)
            XCTAssertNotNil(pantalla.emergencia)
            let ids = pantalla.grupos.flatMap { $0.recursos.map(\.id) } + [pantalla.emergencia?.id ?? ""]
            XCTAssertEqual(Set(ids), Set(real.recursos.map(\.id)), "Ningún recurso se pierde ni se repite")
            XCTAssertEqual(ids.count, real.recursos.count)
        }
    }
}
