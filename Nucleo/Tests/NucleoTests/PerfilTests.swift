import XCTest
@testable import Nucleo

final class PerfilTests: XCTestCase {
    private var cuestionario: Cuestionario!

    override func setUpWithError() throws {
        cuestionario = try Catalogo.cargar().cuestionario
    }

    private func calcular(_ respuestas: Respuestas?, pais: Pais = .otro) -> Perfil {
        Perfil.calcular(respuestas: respuestas, pais: pais, cuestionario: cuestionario)
    }

    // MARK: Perfiles de la sección 6.5

    func testPerfilAPrevencion() {
        let p = calcular(PerfilDePrueba.a)
        XCTAssertEqual(p.riesgo, 2)
        XCTAssertEqual(p.tolerancia, 1)
        XCTAssertEqual(p.costeMax, 1)
        XCTAssertFalse(p.sigilo)
        XCTAssertTrue(p.senales.contains("acceso:no"), "Sin «conocido», P3 no se pregunta y vale «no»")
    }

    func testPerfilBEntornoCercano() {
        let p = calcular(PerfilDePrueba.b)
        XCTAssertEqual(p.riesgo, 4)
        XCTAssertEqual(p.tolerancia, 2)
        XCTAssertEqual(p.costeMax, 3)
        XCTAssertTrue(p.sigilo)
        XCTAssertTrue(p.senales.contains("sigilo"))
        XCTAssertEqual(p.causas.first, .sigilo)
    }

    func testPerfilCTrabajoSensible() {
        let p = calcular(PerfilDePrueba.c)
        XCTAssertEqual(p.riesgo, 4)
        XCTAssertEqual(p.tolerancia, 3)
        XCTAssertEqual(p.costeMax, 3)
        XCTAssertFalse(p.sigilo)
        XCTAssertTrue(p.senales.isSuperset(of: ["usa:signal", "usa:icloud", "contexto:sensible", "contexto:viaje"]))
        XCTAssertFalse(p.senales.contains("usa:whatsapp"))
    }

    func testPerfilDAcosoEnRedes() {
        let p = calcular(PerfilDePrueba.d)
        XCTAssertEqual(p.riesgo, 4)
        XCTAssertEqual(p.tolerancia, 2)
        XCTAssertEqual(p.costeMax, 3)
        XCTAssertFalse(p.sigilo)
        XCTAssertTrue(p.causas.contains(.probabilidad))
    }

    func testPerfilETodoPorDefecto() {
        for respuestas in [nil, Respuestas(fecha: instante)] {
            let p = calcular(respuestas)
            XCTAssertEqual(p.riesgo, 2)
            XCTAssertEqual(p.tolerancia, 2)
            XCTAssertEqual(p.costeMax, 2)
            XCTAssertFalse(p.sigilo)
            XCTAssertEqual(p.senales, ["activo:cuentas", "adversario:nose", "acceso:no", "pais:otro"])
        }
    }

    // MARK: Bordes

    func testNoSeEsExcluyente() {
        // Mezcladas (la interfaz lo impide), mandan las opciones concretas: no se rebaja el riesgo.
        let p = calcular(respuestas(["adversarios": ["nose", "estado"]]))
        XCTAssertFalse(p.senales.contains("adversario:nose"))
        XCTAssertTrue(p.senales.contains("adversario:estado"))
        XCTAssertEqual(p.riesgo, 4)

        // La regla de selección: marcar «No lo sé» desmarca las demás, y al revés.
        let pregunta = cuestionario.pregunta("adversarios")!
        var r = Respuestas(fecha: instante)
        r.alternar("estado", en: pregunta)
        r.alternar("conocido", en: pregunta)
        XCTAssertEqual(r.elegidas["adversarios"], ["estado", "conocido"])
        r.alternar("nose", en: pregunta)
        XCTAssertEqual(r.elegidas["adversarios"], ["nose"])
        r.alternar("oportunista", en: pregunta)
        XCTAssertEqual(r.elegidas["adversarios"], ["oportunista"])
        r.alternar("oportunista", en: pregunta)
        XCTAssertEqual(r.elegidas["adversarios"], [])
    }

    func testMaximoDeActivosYPreguntaUnica() {
        let activos = cuestionario.pregunta("activos")!
        var r = Respuestas(fecha: instante)
        for id in ["ubicacion", "comunicaciones", "cuentas", "fotos"] {
            XCTAssertTrue(r.alternar(id, en: activos))
        }
        XCTAssertFalse(r.alternar("dinero", en: activos), "El máximo de P1 es 4")
        XCTAssertFalse(r.alternar("no-existe", en: activos))
        XCTAssertEqual(r.elegidas["activos"]?.count, 4)

        let esfuerzo = cuestionario.pregunta("esfuerzo")!
        r.alternar("minimo", en: esfuerzo)
        r.alternar("todo", en: esfuerzo)
        XCTAssertEqual(r.elegidas["esfuerzo"], ["todo"])
    }

    func testAccesoSeIgnoraSinConocido() {
        // Hay una respuesta guardada a P3, pero P2 ya no incluye «conocido».
        let p = calcular(respuestas(["adversarios": ["oportunista"], "acceso": ["ahora"]]))
        XCTAssertFalse(p.sigilo)
        XCTAssertTrue(p.senales.contains("acceso:no"))
        XCTAssertFalse(p.senales.contains("acceso:ahora"))
    }

    /// Saltar la pregunta del acceso no es decir que no: vale «No lo sé».
    func testAccesoSaltadoActivaElSigilo() {
        for elegidas in [["adversarios": ["conocido"]], ["adversarios": ["conocido"], "acceso": []]] {
            let p = calcular(respuestas(elegidas))
            XCTAssertTrue(p.sigilo)
            XCTAssertTrue(p.senales.contains("acceso:nose"))
            XCTAssertFalse(p.senales.contains("acceso:no"))
        }
        XCTAssertFalse(calcular(respuestas(["adversarios": ["conocido"], "acceso": ["no"]])).sigilo)
    }

    func testSigiloSubeElRiesgoATres() {
        for acceso in ["ahora", "nose"] {
            let p = calcular(respuestas([
                "adversarios": ["conocido"], "acceso": [acceso], "consecuencia": ["molestia"],
                "probabilidad": ["prevenir"], "esfuerzo": ["minimo"]
            ]))
            XCTAssertTrue(p.sigilo, acceso)
            XCTAssertEqual(p.riesgo, 3, acceso)
            XCTAssertEqual(p.costeMax, 2, "Tolerancia 1 con riesgo 3 admite coste 2")
        }
        for acceso in ["no", "antes"] {
            let p = calcular(respuestas([
                "adversarios": ["conocido"], "acceso": [acceso], "consecuencia": ["molestia"]
            ]))
            XCTAssertFalse(p.sigilo, acceso)
            XCTAssertEqual(p.riesgo, 2, acceso)
        }
    }

    func testRiesgoCuatroElevaLaTolerancia() {
        let p = calcular(respuestas(["adversarios": ["estado"], "esfuerzo": ["minimo"]]))
        XCTAssertEqual(p.riesgo, 4)
        XCTAssertEqual(p.tolerancia, 2)
        XCTAssertEqual(p.costeMax, 3)
    }

    func testProbabilidadSubeUnNivelSinPasarDeCuatro() {
        let base = ["adversarios": ["oportunista"], "consecuencia": ["perdida"]]
        XCTAssertEqual(calcular(respuestas(base.merging(["probabilidad": ["indicios"]]) { $1 })).riesgo, 2)
        XCTAssertEqual(calcular(respuestas(base.merging(["probabilidad": ["pasando"]]) { $1 })).riesgo, 3)
        let alto = ["adversarios": ["estado"], "probabilidad": ["pasando"]]
        XCTAssertEqual(calcular(respuestas(alto)).riesgo, 4)
    }

    func testOpcionesDesconocidasSeIgnoran() {
        let p = calcular(respuestas(["activos": ["inventada"], "consecuencia": ["inventada"]]))
        XCTAssertTrue(p.senales.contains("activo:cuentas"), "Sin opciones válidas vale la de por defecto")
        XCTAssertEqual(p.riesgo, 2)
    }

    func testPaisAnadeSuSenal() {
        XCTAssertTrue(calcular(nil, pais: .es).senales.contains("pais:es"))
        XCTAssertTrue(calcular(nil, pais: .gb).senales.contains("pais:gb"))
        XCTAssertEqual(Pais.desde(region: "ES"), .es)
        XCTAssertEqual(Pais.desde(region: "gb"), .gb)
        XCTAssertEqual(Pais.desde(region: "FR"), .otro)
        XCTAssertEqual(Pais.desde(region: nil), .otro)
    }

    func testEsFuncionPura() {
        XCTAssertEqual(calcular(PerfilDePrueba.b), calcular(PerfilDePrueba.b))
    }
}
