import XCTest
@testable import Nucleo

/// El catálogo entero del plan: las 65 medidas de la sección 7, los cinco modos de la
/// sección 8 y las propiedades de los perfiles de 6.5 que dependen de tenerlo completo.
final class CatalogoCompletoTests: XCTestCase {
    private var catalogo: Catalogo!

    override func setUpWithError() throws {
        catalogo = try Catalogo.cargar()
    }

    private func planDe(_ respuestas: Respuestas?, pais: Pais = .otro) -> Plan {
        let perfil = Perfil.calcular(respuestas: respuestas, pais: pais, cuestionario: catalogo.cuestionario)
        return GeneradorPlan.generar(
            perfil: perfil, medidas: catalogo.medidas, estado: [:], ahora: instante, versionIOS: ios26
        )
    }

    // MARK: Medidas

    func testMinimosPorArea() {
        let minimos: [Area: Int] = [.iphone: 16, .cuentas: 13, .comunicaciones: 10, .redes: 9, .viajes: 8, .huella: 9]
        for (area, minimo) in minimos {
            let cuenta = catalogo.medidas.filter { $0.area == area }.count
            XCTAssertGreaterThanOrEqual(cuenta, minimo, area.rawValue)
        }
        XCTAssertEqual(Set(catalogo.medidas.map(\.id)).count, catalogo.medidas.count, "Hay ids repetidos")
    }

    func testCadaMedidaCitaFuentesQueExisten() {
        let fuentes = Set(catalogo.fuentes.map(\.id))
        for medida in catalogo.medidas {
            XCTAssertFalse(medida.fuentes.isEmpty, medida.id)
            for fuente in medida.fuentes {
                XCTAssertTrue(fuentes.contains(fuente), "\(medida.id): fuente «\(fuente)»")
            }
            XCTAssertGreaterThanOrEqual(medida.pasos.count, 2, medida.id)
        }
    }

    func testMedidasDePaisSoloEnSuPais() {
        XCTAssertNotNil(planDe(nil, pais: .es).tramo(de: "huella.guias-es"))
        XCTAssertNil(planDe(nil, pais: .es).tramo(de: "huella.registro-gb"))
        XCTAssertNotNil(planDe(nil, pais: .gb).tramo(de: "huella.registro-gb"))
        XCTAssertNil(planDe(nil, pais: .gb).tramo(de: "huella.guias-es"))
        XCTAssertNil(planDe(nil, pais: .otro).tramo(de: "huella.guias-es"))
        XCTAssertNil(planDe(nil, pais: .otro).tramo(de: "huella.registro-gb"))
    }

    // MARK: Modos

    func testModosReferenciasExisten() {
        XCTAssertEqual(Set(catalogo.modos.map(\.id)), ["frontera", "manifestacion", "viaje-trabajo", "ruptura", "doxxing"])
        let fuentes = Set(catalogo.fuentes.map(\.id))
        var propios: [String] = []
        for modo in catalogo.modos {
            XCTAssertFalse(modo.aviso.es.isEmpty, modo.id)
            XCTAssertFalse(modo.aviso.en.isEmpty, modo.id)
            XCTAssertEqual(modo.fases.count, 3, modo.id)
            for fase in modo.fases {
                XCTAssertFalse(fase.elementos.isEmpty, "\(modo.id), fase \(fase.id)")
                for elemento in fase.elementos {
                    switch elemento {
                    case .medida(let id):
                        XCTAssertNotNil(catalogo.medida(id), "\(modo.id): medida «\(id)»")
                    case .propio(let propio):
                        propios.append(propio.id)
                        XCTAssertTrue(propio.id.hasPrefix(modo.id + "."), propio.id)
                        XCTAssertFalse(propio.fuentes.isEmpty, propio.id)
                        for fuente in propio.fuentes {
                            XCTAssertTrue(fuentes.contains(fuente), "\(propio.id): fuente «\(fuente)»")
                        }
                    }
                }
            }
        }
        XCTAssertEqual(Set(propios).count, propios.count, "Hay propios repetidos")
    }

    // MARK: Perfiles de 6.5 que necesitan el catálogo completo

    func testPerfilBDejaLoVisibleConCuidado() {
        let plan = planDe(PerfilDePrueba.b)
        XCTAssertEqual(plan.tramo(de: "cuentas.contrasenas-cambiar"), .conCuidado)
        XCTAssertEqual(plan.tramo(de: "iphone.cortar-compartido"), .conCuidado)
    }

    /// Seguridad de las personas: lo que un agresor con acceso notaría (códigos, contraseñas,
    /// segundo paso, bloqueos, ajustes que ve al coger el teléfono) es visible y avisa.
    func testLoQueSeNotaVaConCuidadoYConAviso() {
        let seNota = [
            "iphone.codigo", "iphone.pantalla-bloqueada", "iphone.previsualizaciones", "iphone.apps-bloqueadas",
            "iphone.permisos", "iphone.cortar-compartido", "cuentas.gestor", "cuentas.filtraciones",
            "cuentas.2fa-correo", "cuentas.2fa-app", "cuentas.recuperacion-correo", "cuentas.apple-recuperacion",
            "cuentas.contrasenas-cambiar", "com.signal", "com.whatsapp-privacidad", "com.mensajes-temporales",
            "redes.2fa", "redes.privada", "redes.bloqueo-documentar"
        ]
        for id in seNota {
            XCTAssertEqual(catalogo.medida(id)?.visible, true, id)
        }
        for medida in catalogo.medidas where medida.visible {
            XCTAssertNotNil(medida.aviso ?? (medida.id == "cuentas.google-avanzada" ? medida.costeTexto : nil), medida.id)
        }
        let plan = planDe(PerfilDePrueba.b)
        XCTAssertFalse((plan.empieza + plan.despues).contains { seNota.contains($0.id) })
    }

    /// La primera fase de `ruptura` es mirar y preparar: ninguna medida que se note.
    func testRupturaEmpiezaSinNadaQueSeNote() throws {
        let fase = try XCTUnwrap(catalogo.modo("ruptura")?.fases.first)
        for elemento in fase.elementos {
            if case .medida(let id) = elemento {
                XCTAssertEqual(catalogo.medida(id)?.visible, false, id)
            }
        }
    }

    func testPerfilCLlavesFisicasYSinWhatsApp() {
        let plan = planDe(PerfilDePrueba.c)
        let llaves = plan.tramo(de: "cuentas.llaves-fisicas")
        XCTAssertNotNil(llaves)
        XCTAssertNotEqual(llaves, .masAdelante)
        XCTAssertNil(plan.tramo(de: "com.whatsapp-copia"), "No usa WhatsApp")
        XCTAssertNil(plan.tramo(de: "com.signal"), "Ya usa Signal")
    }
}
