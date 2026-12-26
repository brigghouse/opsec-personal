import XCTest
@testable import Parapeto

/// `Sesion` con dobles de almacén, autenticador, programador y abridor.
@MainActor
final class SesionTests: XCTestCase {
    // MARK: Plan

    func testArranca() {
        let banco = BancoDePruebas()
        XCTAssertTrue(banco.hayCatalogo, "El catálogo no se cargó desde la app")
        XCTAssertFalse(banco.hayPlan, "Sin cuestionario no hay plan")
        XCTAssertFalse(banco.bienvenidaVista)
        XCTAssertFalse(banco.sesion.bloqueada)
        XCTAssertNil(banco.sesion.problemaDatos)
    }

    func testSesionRecalculaPlan() throws {
        let banco = BancoDePruebas(perfil: "A")
        XCTAssertTrue(banco.hayPlan)
        XCTAssertEqual(banco.riesgo, 2)
        XCTAssertEqual(banco.hechas, 0)
        let total = banco.total
        XCTAssertGreaterThan(total, 0)

        let primera = try XCTUnwrap(banco.ids(en: "empieza").first)
        banco.marcarHecha(primera)
        XCTAssertEqual(banco.tramo(de: primera), "hechas")
        XCTAssertEqual(banco.hechas, 1)
        XCTAssertEqual(banco.total, total)

        banco.deshacer(primera)
        XCTAssertNotEqual(banco.tramo(de: primera), "hechas")
        XCTAssertEqual(banco.hechas, 0)

        banco.descartar(primera)
        XCTAssertEqual(banco.tramo(de: primera), "descartadas")
        XCTAssertEqual(banco.total, total - 1, "Una medida descartada no cuenta para el progreso")

        banco.posponer(primera, dias: 7)
        XCTAssertEqual(banco.tramo(de: primera), "masAdelante")
    }

    func testPerfilBTieneTramoConCuidado() {
        let banco = BancoDePruebas(perfil: "B")
        XCTAssertEqual(banco.riesgo, 4)
        XCTAssertFalse(banco.ids(en: "conCuidado").isEmpty)
    }

    func testTerminarElCuestionarioCreaElPlan() {
        let banco = BancoDePruebas()
        banco.sesion.terminarBienvenida()
        XCTAssertTrue(banco.bienvenidaVista)
        XCTAssertEqual(banco.sesion.flujo, .cuestionario)
        XCTAssertFalse(banco.hayPlan)

        // Todo saltado: valen las respuestas por defecto (perfil E del plan).
        banco.sesion.terminarCuestionario()
        XCTAssertEqual(banco.sesion.flujo, .perfil)
        XCTAssertTrue(banco.hayPlan)
        XCTAssertEqual(banco.riesgo, 2)
        XCTAssertFalse(banco.ids(en: "empieza").isEmpty)
    }

    // MARK: Modos y país

    func testActivarYTerminarModo() throws {
        let banco = BancoDePruebas(perfil: "A")
        let modo = try XCTUnwrap(banco.primerModo)
        banco.sesion.activar(modo: modo)
        XCTAssertEqual(banco.modosActivos, [modo])
        banco.sesion.terminar(modo: modo)
        XCTAssertEqual(banco.modosActivos, [])
    }

    func testCambiarPaisReordenaAyuda() {
        let banco = BancoDePruebas(perfil: "A", pais: "es")
        XCTAssertEqual(banco.ordenAyuda.first, "es")
        banco.fijarPais("gb")
        XCTAssertEqual(banco.pais, "gb")
        XCTAssertEqual(banco.ordenAyuda.first, "gb")
        banco.fijarPais("otro")
        XCTAssertEqual(banco.ordenAyuda.first, "int")
    }

    // MARK: Bloqueo

    func testBloqueoImpideContenido() async {
        let banco = BancoDePruebas(perfil: "A", bloqueo: true, autenticacion: false)
        XCTAssertTrue(banco.sesion.bloqueada, "Con bloqueo, la app arranca bloqueada")

        await banco.sesion.alVolverActiva()
        XCTAssertTrue(banco.sesion.bloqueada)
        XCTAssertTrue(banco.sesion.autenticacionFallida)
        XCTAssertEqual(banco.autenticador.intentos, 1)

        // Un solo intento automático: después solo se reintenta a mano.
        await banco.sesion.alVolverActiva()
        XCTAssertEqual(banco.autenticador.intentos, 1)
        await banco.sesion.desbloquear()
        XCTAssertEqual(banco.autenticador.intentos, 2)
        XCTAssertTrue(banco.sesion.bloqueada)
    }

    func testDesbloqueaYVuelveABloquearAlSalir() async {
        let banco = BancoDePruebas(perfil: "A", bloqueo: true, autenticacion: true)
        XCTAssertTrue(banco.sesion.bloqueada)
        await banco.sesion.alVolverActiva()
        XCTAssertFalse(banco.sesion.bloqueada)
        XCTAssertFalse(banco.sesion.autenticacionFallida)

        banco.sesion.alPasarASegundoPlano()
        XCTAssertTrue(banco.sesion.bloqueada, "Sin periodo de gracia")
    }

    func testSinCodigoNoSeBloquea() async {
        let banco = BancoDePruebas(perfil: "A", bloqueo: true, codigo: false)
        XCTAssertFalse(banco.sesion.bloqueada)
        XCTAssertFalse(banco.sesion.bloqueoDisponible)

        let sinCodigo = BancoDePruebas(perfil: "A", codigo: false)
        let activado = await sinCodigo.sesion.fijarBloqueo(true)
        XCTAssertFalse(activado)
        XCTAssertFalse(sinCodigo.bloqueoActivado)
    }

    func testActivarElBloqueoPideAutenticarse() async {
        let falla = BancoDePruebas(perfil: "A", autenticacion: false)
        let rechazado = await falla.sesion.fijarBloqueo(true)
        XCTAssertFalse(rechazado)
        XCTAssertFalse(falla.bloqueoActivado)

        let bien = BancoDePruebas(perfil: "A", autenticacion: true)
        let aceptado = await bien.sesion.fijarBloqueo(true)
        XCTAssertTrue(aceptado)
        XCTAssertTrue(bien.bloqueoActivado)
        XCTAssertFalse(bien.sesion.bloqueada, "Activarlo no bloquea en el acto")
    }

    // MARK: Recordatorio

    func testRecordatorioTextoNeutro() async throws {
        let banco = BancoDePruebas(perfil: "B")
        await banco.sesion.fijarRecordatorio(dias: 30)
        XCTAssertEqual(banco.programador.peticiones, 1)
        XCTAssertEqual(banco.recordatorioDias, 30)

        let aviso = try XCTUnwrap(banco.programador.programados.last)
        XCTAssertEqual(aviso.dias, 30)
        XCTAssertEqual(aviso.titulo, "Parapeto")
        XCTAssertTrue(
            ["Tienes una revisión pendiente.", "You have a review pending."].contains(aviso.cuerpo),
            "El recordatorio lleva siempre el mismo texto neutro"
        )
    }

    func testDesactivarCancela() async {
        let banco = BancoDePruebas(perfil: "A")
        await banco.sesion.fijarRecordatorio(dias: 90)
        XCTAssertEqual(banco.programador.cancelaciones, 0)
        await banco.sesion.fijarRecordatorio(dias: 0)
        XCTAssertEqual(banco.programador.cancelaciones, 1)
        XCTAssertEqual(banco.recordatorioDias, 0)
    }

    func testSinPermisoElRecordatorioQuedaApagado() async {
        let banco = BancoDePruebas(perfil: "A", permiso: false)
        await banco.sesion.fijarRecordatorio(dias: 30)
        XCTAssertEqual(banco.recordatorioDias, 0)
        XCTAssertTrue(banco.sesion.permisoRecordatorioDenegado)
        XCTAssertTrue(banco.programador.programados.isEmpty)
    }

    // MARK: Salir de la app

    func testSoloSeAbrenTelefonosYHttps() {
        let banco = BancoDePruebas(perfil: "A")
        banco.sesion.abrir(.enlace("http://example.org"))
        banco.sesion.abrir(.enlace("javascript:alert(1)"))
        banco.sesion.abrir(.llamada("01 6"))
        banco.sesion.abrir(.llamada(""))
        XCTAssertTrue(banco.abridor.abiertas.isEmpty)

        banco.sesion.abrir(.enlace("https://example.org/ayuda"))
        banco.sesion.abrir(.llamada("016"))
        XCTAssertEqual(banco.abridor.abiertas.map(\.absoluteString), ["https://example.org/ayuda", "tel:016"])
    }

    // MARK: Borrado y datos

    func testBorradoVuelveABienvenida() {
        let banco = BancoDePruebas(perfil: "B", bloqueo: true, autenticacion: false)
        XCTAssertTrue(banco.sesion.bloqueada)

        // Desde la pantalla de bloqueo, sin autenticarse.
        XCTAssertTrue(banco.sesion.borrarTodo())
        XCTAssertFalse(banco.sesion.bloqueada)
        XCTAssertFalse(banco.hayPlan)
        XCTAssertFalse(banco.bienvenidaVista)
        XCTAssertFalse(banco.bloqueoActivado)
        XCTAssertTrue(banco.sesion.avisoBorrado)
        XCTAssertEqual(banco.programador.cancelaciones, 1)

        banco.sesion.terminarBienvenida()
        XCTAssertFalse(banco.sesion.avisoBorrado, "El aviso de borrado dura solo esa sesión")
    }

    func testDatosIlegiblesNoSeSobrescriben() {
        let banco = BancoDePruebas(datos: "ilegibles")
        XCTAssertEqual(banco.sesion.problemaDatos, .ilegibles)
        XCTAssertFalse(banco.sesion.bloqueada)
        banco.sesion.terminarBienvenida()
        XCTAssertFalse(banco.bienvenidaVista, "Con datos ilegibles no se cambia ni se guarda nada")
        XCTAssertFalse(banco.sesion.falloGuardado)

        let futuro = BancoDePruebas(datos: "futuros")
        XCTAssertEqual(futuro.sesion.problemaDatos, .versionNueva)

        // «Borrar y empezar» es la salida.
        XCTAssertTrue(futuro.sesion.borrarTodo())
        XCTAssertNil(futuro.sesion.problemaDatos)
    }

    /// Arrancar con el iPhone bloqueado no es tener los datos dañados: al volver se leen, y
    /// el bloqueo de la app sigue en su sitio.
    func testDatosProtegidosSeReleenAlVolver() async {
        let banco = BancoDePruebas(perfil: "B", bloqueo: true, autenticacion: false, datos: "protegidos")
        XCTAssertEqual(banco.sesion.problemaDatos, .ilegibles)
        await banco.sesion.alVolverActiva()
        XCTAssertEqual(banco.sesion.problemaDatos, .ilegibles)

        banco.hacerAccesible()
        await banco.sesion.alVolverActiva()
        XCTAssertNil(banco.sesion.problemaDatos)
        XCTAssertTrue(banco.hayPlan)
        XCTAssertTrue(banco.sesion.bloqueada, "Releer los datos no salta el bloqueo")
        XCTAssertTrue(banco.sesion.autenticacionFallida)
    }

    /// Si solo falla una carpeta volátil, los datos ya no están: la memoria también se vacía.
    func testBorradoVaciaLaMemoriaAunqueFalleUnaCarpeta() throws {
        let noEsCarpeta = FileManager.default.temporaryDirectory.appendingPathComponent("no-carpeta-\(UUID().uuidString)")
        try Data("x".utf8).write(to: noEsCarpeta)
        defer { try? FileManager.default.removeItem(at: noEsCarpeta) }
        let banco = BancoDePruebas(perfil: "B", carpetas: [noEsCarpeta])
        XCTAssertTrue(banco.hayPlan)
        XCTAssertTrue(banco.sesion.borrarTodo())
        XCTAssertFalse(banco.hayPlan)
        XCTAssertFalse(banco.bienvenidaVista)
    }

    /// Los pasos tachados viven en memoria y se van al marcar la medida o al borrar.
    func testPasosTachados() throws {
        let banco = BancoDePruebas(perfil: "A")
        let primera = try XCTUnwrap(banco.ids(en: "empieza").first)
        banco.sesion.alternarPaso(0, de: primera)
        banco.sesion.alternarPaso(1, de: primera)
        banco.sesion.alternarPaso(0, de: primera)
        XCTAssertEqual(banco.sesion.pasosVistos[primera], [1])
        banco.marcarHecha(primera)
        XCTAssertNil(banco.sesion.pasosVistos[primera])

        banco.sesion.alternarPaso(0, de: primera)
        banco.sesion.caminos[.plan] = [.medida(primera)]
        XCTAssertTrue(banco.sesion.borrarTodo())
        XCTAssertTrue(banco.sesion.pasosVistos.isEmpty)
        XCTAssertTrue(banco.sesion.caminos.isEmpty, "Tras borrar no queda rastro de por dónde iba")
    }

    // MARK: Textos

    func testTelefonosLargosEnGrupos() {
        XCTAssertEqual(Nombres.telefono("08082000247"), "0808 200 0247")
        XCTAssertEqual(Nombres.telefono("016"), "016")
    }

    /// Cada texto con huecos recibe los argumentos que su código le pasa: uno de más en el
    /// texto lee memoria ajena y cierra la app.
    func testHuecosDeLosTextos() {
        XCTAssertEqual(T("ajustes.version.valor", "1.0", "7"), "1.0 (7)")
        XCTAssertFalse(T("medida.version").contains("%"))
    }

    func testTextosDeLaInterfaz() {
        let borrado = T("borrado.texto")
        XCTAssertNotEqual(borrado, "borrado.texto", "Falta el catálogo de textos")
        for prohibida in ["garantiza", "guarantee"] {
            XCTAssertFalse(borrado.lowercased().contains(prohibida))
        }
        XCTAssertTrue(["Requiere iOS 18.0", "Needs iOS 18.0"].contains(T("exclusion.ios", "18.0")))
        XCTAssertTrue(["3 de 7", "3 of 7"].contains(T("plan.progreso", 3, 7)))
        XCTAssertNil(Salida.enlace("ftp://example.org").url)
    }
}
