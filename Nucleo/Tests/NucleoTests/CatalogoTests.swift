import XCTest
@testable import Nucleo

final class CatalogoTests: XCTestCase {
    private var catalogo: Catalogo!

    override func setUpWithError() throws {
        catalogo = try Catalogo.cargar()
    }

    private func generar(_ respuestas: Respuestas?, medidas: [Medida]? = nil) -> (Perfil, Plan) {
        let perfil = Perfil.calcular(respuestas: respuestas, pais: .otro, cuestionario: catalogo.cuestionario)
        let plan = GeneradorPlan.generar(
            perfil: perfil, medidas: medidas ?? catalogo.medidas, estado: [:], ahora: instante, versionIOS: ios26
        )
        return (perfil, plan)
    }

    // MARK: Carga

    func testCargaCatalogo() throws {
        XCTAssertEqual(catalogo.cuestionario.preguntas.map(\.id),
                       ["activos", "adversarios", "acceso", "consecuencia", "probabilidad", "esfuerzo", "contexto"])
        XCTAssertEqual(catalogo.cuestionario.usa.count, 10)
        XCTAssertFalse(catalogo.medidas.isEmpty)
        XCTAssertFalse(catalogo.modos.isEmpty)
        XCTAssertFalse(catalogo.fuentes.isEmpty)
        XCTAssertFalse(catalogo.recursos.isEmpty)
        XCTAssertNotNil(VersionIOS(catalogo.versionIOSPasos))

        let codigo = try XCTUnwrap(catalogo.medida("iphone.codigo"))
        XCTAssertEqual(codigo.area, .iphone)
        XCTAssertEqual(codigo.autocomprobacion, .codigo)
        XCTAssertEqual(codigo.titulo.valor(en: .es), "Pon un código de seis cifras o más")
        XCTAssertEqual(codigo.titulo.valor(en: .en), "Set a passcode of six digits or more")
        XCTAssertEqual(try XCTUnwrap(catalogo.medida("iphone.robo")).versionMinima, VersionIOS("17.3"))
    }

    func testNombresDeNivelYMotivos() throws {
        let cuestionario = catalogo.cuestionario
        XCTAssertEqual(cuestionario.nombre(delNivel: 1)?.es, "Básico")
        XCTAssertEqual(cuestionario.nombre(delNivel: 4)?.en, "Critical")
        XCTAssertNotNil(cuestionario.motivo(de: "adversario:conocido"))
        XCTAssertNotNil(cuestionario.motivo(de: "usa:signal"))
        XCTAssertNotNil(cuestionario.motivo(de: "sigilo"))
        XCTAssertNil(cuestionario.motivo(de: "no:existe"))
        // Toda señal con peso en una medida tiene su frase de «por qué a ti».
        for medida in catalogo.medidas {
            for senal in medida.pesos.keys {
                XCTAssertNotNil(cuestionario.motivo(de: senal), "\(medida.id): «\(senal)» sin motivo")
            }
        }
    }

    func testFaltaUnFichero() throws {
        // Un bundle sobre una carpeta vacía: no tiene ninguno de los cinco JSON.
        let carpeta = FileManager.default.temporaryDirectory
            .appendingPathComponent("parapeto-vacio-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: carpeta, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: carpeta) }
        let vacio = try XCTUnwrap(Bundle(url: carpeta))
        XCTAssertThrowsError(try Catalogo.cargar(desde: vacio)) { error in
            XCTAssertEqual(error as? ErrorCatalogo, .faltaRecurso("cuestionario.json"))
        }
    }

    func testJSONRotoDaErrorTipado() {
        let roto = Data("{".utf8)
        XCTAssertThrowsError(
            try Catalogo.decodificar(cuestionario: roto, medidas: roto, modos: roto, fuentes: roto, recursos: roto)
        ) { error in
            guard case .jsonInvalido(let fichero, _)? = error as? ErrorCatalogo else {
                return XCTFail("Se esperaba jsonInvalido y llegó \(error)")
            }
            XCTAssertEqual(fichero, "medidas.json")
        }
        // Una condición con dos claves dentro de una medida también es un error de carga.
        let medidas = Data(#"{"versionIOSPasos": "26.0", "medidas": [{"cuando": {"siempre": true, "riesgoMin": 2}}]}"#.utf8)
        XCTAssertThrowsError(try Catalogo.leer(FicheroMedidas.self, de: medidas, fichero: "medidas.json"))
    }

    private func problemas(
        medidas: [Medida]? = nil,
        modos: [Modo]? = nil,
        fuentes: [Fuente]? = nil
    ) -> [String] {
        do {
            _ = try Catalogo(
                cuestionario: catalogo.cuestionario,
                versionIOSPasos: catalogo.versionIOSPasos,
                medidas: medidas ?? catalogo.medidas,
                modos: modos ?? catalogo.modos,
                fuentes: fuentes ?? catalogo.fuentes,
                recursos: catalogo.recursos
            )
            return []
        } catch ErrorCatalogo.contenido(let lista) {
            return lista
        } catch {
            return ["error inesperado: \(error)"]
        }
    }

    func testContenidoIncoherenteFalla() {
        XCTAssertEqual(problemas(), [])

        let repetida = problemas(medidas: catalogo.medidas + [catalogo.medidas[0]])
        XCTAssertTrue(repetida.contains { $0.contains("id repetido «\(catalogo.medidas[0].id)»") }, "\(repetida)")

        let senal = problemas(medidas: [medida("iphone.x", pesos: ["adversario:marciano": 10])])
        XCTAssertTrue(senal.contains { $0.contains("señal desconocida «adversario:marciano» en pesos") }, "\(senal)")

        let cuando = problemas(medidas: [medida("iphone.x", cuando: .no(.tiene("usa:fax")))])
        XCTAssertTrue(cuando.contains { $0.contains("señal desconocida «usa:fax» en cuando") }, "\(cuando)")

        let sinFuentes = problemas(fuentes: [])
        XCTAssertTrue(sinFuentes.contains { $0.contains("fuente desconocida") }, "\(sinFuentes)")

        let modo = Modo(
            id: "frontera", titulo: texto("t"), resumen: texto("r"), aviso: texto("a"),
            fases: [FaseModo(id: "antes", titulo: texto("f"), elementos: [.medida("iphone.no-existe")])]
        )
        let modoRoto = problemas(modos: [modo])
        XCTAssertTrue(modoRoto.contains { $0.contains("medida desconocida «iphone.no-existe»") }, "\(modoRoto)")
    }

    func testModosReferenciasExisten() {
        for modo in catalogo.modos {
            XCTAssertFalse(modo.fases.isEmpty, modo.id)
            for fase in modo.fases {
                XCTAssertFalse(fase.elementos.isEmpty, "\(modo.id).\(fase.id)")
                for elemento in fase.elementos {
                    if case .medida(let id) = elemento {
                        XCTAssertNotNil(catalogo.medida(id), "\(modo.id): \(id)")
                    }
                }
            }
        }
    }

    func testElementoDeModoTieneUnaSolaForma() {
        XCTAssertEqual(try decodificar(ElementoModo.self, #"{"medida": "iphone.codigo"}"#), .medida("iphone.codigo"))
        XCTAssertThrowsError(try decodificar(ElementoModo.self, "{}"))
        XCTAssertThrowsError(try decodificar(
            ElementoModo.self,
            #"{"medida": "a.b", "propio": {"id": "m.x", "titulo": {"es": "a", "en": "a"}, "detalle": {"es": "a", "en": "a"}, "fuentes": ["eff"]}}"#
        ))
    }

    // MARK: Ayuda

    func testOrdenPorPais() {
        let es = catalogo.recursosOrdenados(para: .es)
        XCTAssertEqual(es.first?.id, "es.112")
        XCTAssertEqual(es.dropFirst().first?.id, "gb.999", "Las emergencias van arriba siempre")
        XCTAssertEqual(es.dropFirst(2).first?.pais, .es)

        let gb = catalogo.recursosOrdenados(para: .gb)
        XCTAssertEqual(gb.first?.id, "gb.999")
        XCTAssertEqual(gb.dropFirst(2).first?.pais, .gb)

        XCTAssertEqual(Set(catalogo.recursosOrdenados(para: .otro).prefix(2).map(\.id)), ["es.112", "gb.999"])
        XCTAssertEqual(es.count, catalogo.recursos.count)
    }

    func testSinVerificarOcultaTelefono() {
        let sinVerificar = Recurso(id: "es.x", pais: .es, nombre: texto("n"), para: texto("p"), telefono: "016",
                                   web: "https://example.org/", horario: texto("24 horas"), orden: 1)
        XCTAssertNil(sinVerificar.telefonoVisible)
        XCTAssertNil(sinVerificar.horarioVisible)

        let verificado = Recurso(id: "es.x", pais: .es, nombre: texto("n"), para: texto("p"), telefono: "016",
                                 web: "https://example.org/", horario: texto("24 horas"), verificado: "2026-12-24", orden: 1)
        XCTAssertEqual(verificado.telefonoVisible, "016")
        XCTAssertNotNil(verificado.horarioVisible)

        let emergencia = Recurso(id: "es.y", pais: .es, nombre: texto("n"), para: texto("p"), telefono: "112",
                                 emergencia: true, orden: 1)
        XCTAssertEqual(emergencia.telefonoVisible, "112")
    }

    // MARK: Perfiles de 6.5 contra el contenido real (propiedades que no dependen del tamaño del catálogo)

    func testPerfilAConElCatalogoReal() {
        let (_, plan) = generar(PerfilDePrueba.a)
        XCTAssertEqual(plan.tramo(de: "iphone.codigo"), .empieza)
        XCTAssertEqual(plan.tramo(de: "cuentas.2fa-correo"), .empieza)
        XCTAssertNil(plan.tramo(de: "iphone.aislamiento"))
        let fuera = plan.todas.filter { $0.medida.coste > 1 && plan.tramo(de: $0.id) != .masAdelante }
        XCTAssertEqual(fuera.map(\.id), [], "Ninguna medida de coste 2 o 3 fuera de «Más adelante»")
    }

    func testPerfilBConElCatalogoReal() {
        let (perfil, plan) = generar(PerfilDePrueba.b)
        XCTAssertTrue(perfil.sigilo)
        XCTAssertEqual(plan.tramo(de: "iphone.revisar-compartido"), .empieza)
        XCTAssertEqual(plan.tramo(de: "iphone.cortar-compartido"), .conCuidado)
        XCTAssertFalse((plan.empieza + plan.despues).contains { $0.medida.visible })
    }

    func testPerfilCConElCatalogoReal() {
        let (_, plan) = generar(PerfilDePrueba.c)
        for id in ["iphone.aislamiento", "com.signal-bloqueo"] {
            let tramo = plan.tramo(de: id)
            XCTAssertNotNil(tramo, id)
            XCTAssertNotEqual(tramo, .masAdelante, id)
        }
    }

    func testPerfilDConElCatalogoReal() {
        let (_, plan) = generar(PerfilDePrueba.d)
        XCTAssertTrue(plan.empieza.prefix(3).contains { $0.id == "redes.bloqueo-documentar" })
        XCTAssertNotNil(plan.tramo(de: "huella.buscarte"))
    }

    func testPerfilEConElCatalogoReal() {
        let (perfil, plan) = generar(nil)
        XCTAssertEqual(perfil.riesgo, 2)
        XCTAssertEqual(plan.empieza.count, 5)
    }

    func testEstableAlBarajar() {
        var generador = SystemRandomNumberGenerator()
        for respuestas in [PerfilDePrueba.a, PerfilDePrueba.b, PerfilDePrueba.c, PerfilDePrueba.d] {
            let (_, referencia) = generar(respuestas)
            let (_, barajado) = generar(respuestas, medidas: catalogo.medidas.shuffled(using: &generador))
            XCTAssertEqual(barajado, referencia)
        }
    }

    func testMotivosEnFrases() throws {
        let (_, plan) = generar(PerfilDePrueba.b)
        let compartido = try XCTUnwrap(plan.todas.first { $0.id == "iphone.revisar-compartido" })
        let frases = Motivos.frases(para: compartido, cuestionario: catalogo.cuestionario, idioma: .es)
        XCTAssertEqual(frases.first, "Porque te preocupa alguien de tu entorno.")
        XCTAssertLessThanOrEqual(frases.count, 3)

        let (_, planE) = generar(nil)
        let robo = try XCTUnwrap(planE.todas.first { $0.id == "iphone.robo" })
        XCTAssertEqual(Motivos.frases(para: robo, cuestionario: catalogo.cuestionario, idioma: .en),
                       ["It is a basic step for anyone."])
    }
}
