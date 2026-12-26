import XCTest
@testable import Nucleo

final class GeneradorPlanTests: XCTestCase {
    private func generar(
        _ p: Perfil,
        _ medidas: [Medida],
        estado: [String: EstadoMedida] = [:],
        ahora: Date = instante,
        ios: VersionIOS = ios26,
        detectadas: Set<Autocomprobacion> = []
    ) -> Plan {
        GeneradorPlan.generar(
            perfil: p, medidas: medidas, estado: estado, ahora: ahora, versionIOS: ios, detectadas: detectadas
        )
    }

    private func ids(_ lista: [MedidaPlan]) -> [String] {
        lista.map(\.id)
    }

    // MARK: Puntos y orden

    func testPuntos() {
        // 30 × 3 + min(45, 20 + 20 + 20) + 10 (≤ 5 min) + 5 (nivel 1) − coste 2 × factor.
        let m = medida("a.a", coste: 2, impacto: 3, minutos: 5, nivelMin: 1, pesos: ["x": 20, "y": 20, "z": 20, "w": 25])
        let senales: Set<String> = ["x", "y", "z"]
        XCTAssertEqual(GeneradorPlan.puntos(m, perfil: perfil(tolerancia: 1, senales: senales)), 126)
        XCTAssertEqual(GeneradorPlan.puntos(m, perfil: perfil(tolerancia: 2, senales: senales)), 138)
        XCTAssertEqual(GeneradorPlan.puntos(m, perfil: perfil(tolerancia: 3, senales: senales)), 146)

        // Sin señales en común, más de 5 minutos y nivel mínimo 2: solo impacto y coste.
        let n = medida("a.b", coste: 1, impacto: 1, minutos: 6, nivelMin: 2, pesos: ["x": 20])
        XCTAssertEqual(GeneradorPlan.puntos(n, perfil: perfil(riesgo: 2, tolerancia: 2)), 24)
    }

    func testEmpates() {
        // Mismos puntos: primero la más corta; a igual duración, por id.
        let medidas = [
            medida("a.zeta", minutos: 10),
            medida("a.beta", minutos: 10),
            medida("a.larga", minutos: 12),
            medida("a.corta", minutos: 8)
        ]
        let plan = generar(perfil(), medidas)
        XCTAssertEqual(ids(plan.empieza), ["a.corta", "a.beta", "a.zeta", "a.larga"])
    }

    func testOrdenPorPuntosDescendente() {
        let medidas = [medida("a.poco", impacto: 1), medida("a.mucho", impacto: 3), medida("a.medio", impacto: 2)]
        XCTAssertEqual(ids(generar(perfil(), medidas).empieza), ["a.mucho", "a.medio", "a.poco"])
    }

    /// Lo que cuenta un área sigue las reglas del total: ni descartadas ni las que piden otro iOS.
    func testCuentaPorArea() {
        let medidas = [medida("a.uno"), medida("a.dos"), medida("a.tres"), medida("a.futura", iosMin: "99.0")]
        let plan = generar(perfil(), medidas, estado: [
            "a.uno": EstadoMedida(situacion: .hecha, fechaCambio: instante),
            "a.dos": EstadoMedida(situacion: .noAplica, fechaCambio: instante)
        ])
        let areas = Area.allCases.map { plan.cuenta(en: $0) }
        XCTAssertEqual(areas.map(\.hechas).reduce(0, +), plan.hechasCuenta)
        XCTAssertEqual(areas.map(\.total).reduce(0, +), plan.totalCuenta)
        XCTAssertEqual(plan.cuenta(en: medidas[0].area).hechas, 1)
        XCTAssertEqual(plan.cuenta(en: medidas[0].area).total, 2)
    }

    // MARK: Tramos

    func testNoAplicablesNoAparecen() {
        let medidas = [
            medida("a.siempre"),
            medida("a.nivel", nivelMin: 3),
            medida("a.signal", cuando: .tiene("usa:signal"))
        ]
        let plan = generar(perfil(riesgo: 2), medidas)
        XCTAssertEqual(ids(plan.todas), ["a.siempre"])
        XCTAssertNil(plan.tramo(de: "a.nivel"))
        XCTAssertNil(plan.tramo(de: "a.signal"))
    }

    func testEmpiezaTieneCincoComoMaximoYSoloCortas() {
        var medidas = (1...7).map { medida("a.m\($0)", impacto: 2, minutos: 10) }
        medidas.append(medida("a.larga", impacto: 3, minutos: 30))
        let plan = generar(perfil(), medidas)
        XCTAssertEqual(ids(plan.empieza), ["a.m1", "a.m2", "a.m3", "a.m4", "a.m5"])
        // La larga es la de más puntos, pero tarda más de 15 minutos: va a «Después», la primera.
        XCTAssertEqual(ids(plan.despues), ["a.larga", "a.m6", "a.m7"])
    }

    func testSigiloMueveVisibles() {
        let medidas = [medida("a.visible", impacto: 3, visible: true), medida("a.discreta", impacto: 1)]
        let conSigilo = generar(perfil(riesgo: 3, sigilo: true, senales: ["sigilo"]), medidas)
        XCTAssertEqual(ids(conSigilo.conCuidado), ["a.visible"])
        XCTAssertEqual(ids(conSigilo.empieza), ["a.discreta"])

        let sinSigilo = generar(perfil(riesgo: 3), medidas)
        XCTAssertTrue(sinSigilo.conCuidado.isEmpty)
        XCTAssertEqual(ids(sinSigilo.empieza), ["a.visible", "a.discreta"])
    }

    func testCosteMaxExcluye() {
        let medidas = [medida("a.barata", coste: 1), medida("a.cara", coste: 3)]
        let plan = generar(perfil(costeMax: 2), medidas)
        XCTAssertEqual(ids(plan.empieza), ["a.barata"])
        XCTAssertEqual(ids(plan.masAdelante), ["a.cara"])
        XCTAssertEqual(plan.masAdelante.first?.exclusion, .coste)
    }

    func testRequiereIOS() throws {
        let medidas = [medida("a.nueva", iosMin: "18.0"), medida("a.vieja", iosMin: "17.3"), medida("a.cualquiera")]
        let plan = generar(perfil(), medidas, ios: try XCTUnwrap(VersionIOS("17.4")))
        XCTAssertEqual(ids(plan.masAdelante), ["a.nueva"])
        XCTAssertEqual(plan.masAdelante.first?.exclusion, .requiereIOS("18.0"))
        XCTAssertEqual(Set(ids(plan.empieza)), ["a.vieja", "a.cualquiera"])
        // Con la versión justa ya no se excluye.
        XCTAssertTrue(generar(perfil(), medidas, ios: VersionIOS(mayor: 18)).masAdelante.isEmpty)
    }

    func testTocaRevisar() {
        let medidas = [medida("a.revisable", revisar: 90), medida("a.fija")]
        let estado = [
            "a.revisable": EstadoMedida(situacion: .hecha, fechaCambio: instante),
            "a.fija": EstadoMedida(situacion: .hecha, fechaCambio: instante)
        ]
        let antes = generar(perfil(), medidas, estado: estado, ahora: instante.addingTimeInterval(89 * unDia))
        XCTAssertEqual(Set(ids(antes.hechas)), ["a.revisable", "a.fija"])
        XCTAssertTrue(antes.tocaRevisar.isEmpty)

        let despues = generar(perfil(), medidas, estado: estado, ahora: instante.addingTimeInterval(90 * unDia))
        XCTAssertEqual(ids(despues.tocaRevisar), ["a.revisable"])
        XCTAssertEqual(ids(despues.hechas), ["a.fija"])
    }

    func testPospuestaVuelve() {
        let medidas = [medida("a.pospuesta")]
        let hasta = instante.addingTimeInterval(7 * unDia)
        let estado = ["a.pospuesta": EstadoMedida(situacion: .pospuesta, fechaCambio: instante, posponerHasta: hasta)]

        let durante = generar(perfil(), medidas, estado: estado, ahora: instante.addingTimeInterval(6 * unDia))
        XCTAssertEqual(ids(durante.masAdelante), ["a.pospuesta"])
        XCTAssertEqual(durante.masAdelante.first?.exclusion, .pospuesta(hasta))

        let cumplida = generar(perfil(), medidas, estado: estado, ahora: hasta)
        XCTAssertEqual(ids(cumplida.empieza), ["a.pospuesta"])
        XCTAssertTrue(cumplida.masAdelante.isEmpty)
    }

    func testPrecedenciaDeTramos() {
        // Cada medida cumple varias reglas a la vez; gana la primera de la lista de 6.4.
        let medidas = [
            medida("a.descartada", coste: 3, iosMin: "99.0", visible: true),
            medida("a.hecha", coste: 3, iosMin: "99.0", visible: true),
            medida("a.revisar", coste: 3, visible: true, revisar: 1),
            medida("a.ios", coste: 3, iosMin: "99.0", visible: true),
            medida("a.cara", coste: 3, visible: true),
            medida("a.visible", visible: true)
        ]
        let estado = [
            "a.descartada": EstadoMedida(situacion: .noAplica, fechaCambio: instante),
            "a.hecha": EstadoMedida(situacion: .hecha, fechaCambio: instante),
            "a.revisar": EstadoMedida(situacion: .hecha, fechaCambio: instante.addingTimeInterval(-2 * unDia))
        ]
        let plan = generar(perfil(riesgo: 3, costeMax: 2, sigilo: true), medidas, estado: estado)
        XCTAssertEqual(plan.tramo(de: "a.descartada"), .descartadas)
        XCTAssertEqual(plan.tramo(de: "a.hecha"), .hechas)
        XCTAssertEqual(plan.tramo(de: "a.revisar"), .tocaRevisar)
        XCTAssertEqual(plan.tramo(de: "a.ios"), .masAdelante)
        XCTAssertEqual(plan.masAdelante.first { $0.id == "a.ios" }?.exclusion, .requiereIOS("99.0"))
        XCTAssertEqual(plan.tramo(de: "a.cara"), .masAdelante)
        XCTAssertEqual(plan.tramo(de: "a.visible"), .conCuidado)
        XCTAssertEqual(plan.todas.count, medidas.count, "Cada medida cae en un solo tramo")
    }

    func testProgreso() {
        let medidas = [
            medida("a.hecha1"), medida("a.hecha2"), medida("a.pendiente"), medida("a.descartada"),
            medida("a.ios", iosMin: "99.0"), medida("a.cara", coste: 3)
        ]
        let estado = [
            "a.hecha1": EstadoMedida(situacion: .hecha, fechaCambio: instante),
            "a.hecha2": EstadoMedida(situacion: .hecha, fechaCambio: instante),
            "a.descartada": EstadoMedida(situacion: .noAplica, fechaCambio: instante)
        ]
        // Cuentan: hecha1, hecha2, pendiente y cara. No cuentan la descartada ni la que pide otro iOS.
        let plan = generar(perfil(costeMax: 2), medidas, estado: estado)
        XCTAssertEqual(plan.hechasCuenta, 2)
        XCTAssertEqual(plan.totalCuenta, 4)
        XCTAssertEqual(plan.progreso, 0.5, accuracy: 0.0001)

        XCTAssertEqual(generar(perfil(), []).progreso, 0)
    }

    // MARK: Motivos y detección

    func testMotivosMaxTres() {
        let m = medida("a.a", pesos: ["s:c": 10, "s:a": 20, "s:b": 20, "s:d": 25, "s:e": 5, "s:ausente": 25])
        let p = perfil(senales: ["s:a", "s:b", "s:c", "s:d", "s:e"])
        // Por peso descendente; a igual peso, orden alfabético; como mucho tres.
        XCTAssertEqual(GeneradorPlan.motivos(m, perfil: p), ["s:d", "s:a", "s:b"])
        XCTAssertEqual(GeneradorPlan.motivos(m, perfil: perfil()), [])
        XCTAssertEqual(generar(p, [m]).empieza.first?.motivos, ["s:d", "s:a", "s:b"])
    }

    func testDetectadaNoMarcaComoHecha() {
        let medidas = [medida("a.codigo", auto: .codigo), medida("a.biometria", auto: .biometria), medida("a.otra")]
        let plan = generar(perfil(), medidas, detectadas: [.codigo])
        XCTAssertTrue(plan.hechas.isEmpty, "La autocomprobación no marca sola la medida")
        let porId = Dictionary(uniqueKeysWithValues: plan.empieza.map { ($0.id, $0.detectada) })
        XCTAssertEqual(porId, ["a.codigo": true, "a.biometria": false, "a.otra": false])
    }

    // MARK: Determinismo

    func testDeterministaYEstableAlBarajar() {
        let medidas = (1...30).map { n in
            medida(
                "a.m\(n)",
                coste: 1 + n % 3,
                impacto: 1 + n % 3,
                minutos: 3 + (n * 7) % 25,
                nivelMin: 1 + n % 2,
                pesos: ["s:a": 5 + n % 20, "s:b": 10],
                visible: n % 4 == 0
            )
        }
        let p = perfil(riesgo: 3, tolerancia: 2, costeMax: 2, sigilo: true, senales: ["s:a", "sigilo"])
        let referencia = generar(p, medidas)
        XCTAssertEqual(generar(p, medidas), referencia)
        XCTAssertEqual(generar(p, medidas.reversed()), referencia)
        var generador = SystemRandomNumberGenerator()
        for _ in 0..<5 {
            XCTAssertEqual(generar(p, medidas.shuffled(using: &generador)), referencia)
        }
    }
}
