#if DEBUG
import Foundation
import Nucleo

/// Almacén que no se puede leer: para probar la pantalla de datos ilegibles.
private struct AlmacenRoto: Almacen {
    let futuro: Bool

    func cargar() throws -> Estado {
        throw futuro ? ErrorAlmacen.esquemaFuturo(99) : ErrorAlmacen.corrupto("prueba")
    }

    func guardar(_ estado: Estado) throws {
        throw ErrorAlmacen.escritura("prueba")
    }

    func borrar() throws {}
}

/// Almacén que al principio no se puede leer y luego sí: el fichero protegido mientras el
/// iPhone está bloqueado.
final class AlmacenProtegido: Almacen, @unchecked Sendable {
    private let interior: AlmacenMemoria
    var accesible = false

    init(estado: Estado) { interior = AlmacenMemoria(estado: estado) }

    func cargar() throws -> Estado {
        guard accesible else { throw ErrorAlmacen.corrupto("protegido") }
        return try interior.cargar()
    }

    func guardar(_ estado: Estado) throws {
        guard accesible else { throw ErrorAlmacen.escritura("protegido") }
        try interior.guardar(estado)
    }

    func borrar() throws { try interior.borrar() }
}

/// Una `Sesion` con dobles, para las pruebas unitarias de la app. Sus lecturas devuelven
/// tipos básicos: así el paquete de pruebas no necesita enlazar `Nucleo` por su cuenta.
@MainActor
struct BancoDePruebas {
    static let fecha = Date(timeIntervalSince1970: 1_800_000_000)

    let sesion: Sesion
    let autenticador: AutenticadorFalso
    let programador: ProgramadorFalso
    let abridor: AbridorFalso
    private let protegido: AlmacenProtegido?

    /// - Parameters:
    ///   - perfil: letra de un perfil de la sección 6.5 del plan, o `nil` para una instalación nueva.
    ///   - datos: `"bien"`, `"ilegibles"`, `"futuros"` o `"protegidos"` (ilegibles hasta `hacerAccesible()`).
    init(
        perfil: String? = nil,
        bloqueo: Bool = false,
        codigo: Bool = true,
        autenticacion: Bool = true,
        permiso: Bool = true,
        pais: String = "es",
        datos: String = "bien",
        carpetas: [URL] = []
    ) {
        var estado = Estado.inicial(pais: Pais(rawValue: pais) ?? .otro)
        if let perfil, let respuestas = Entorno.respuestasDePrueba(perfil, fecha: Self.fecha) {
            estado.respuestas = respuestas
            estado.ajustes.bienvenidaVista = true
        }
        estado.ajustes.bloqueo = bloqueo

        let almacen: any Almacen
        let protegido = datos == "protegidos" ? AlmacenProtegido(estado: estado) : nil
        self.protegido = protegido
        switch datos {
        case "protegidos": almacen = protegido ?? AlmacenProtegido(estado: estado)
        case "ilegibles": almacen = AlmacenRoto(futuro: false)
        case "futuros": almacen = AlmacenRoto(futuro: true)
        default: almacen = AlmacenMemoria(estado: estado)
        }

        let autenticador = AutenticadorFalso(disponible: codigo, exito: autenticacion)
        let programador = ProgramadorFalso(permiso: permiso)
        let abridor = AbridorFalso()
        self.autenticador = autenticador
        self.programador = programador
        self.abridor = abridor
        let fecha = Self.fecha
        self.sesion = Sesion(Dependencias(
            almacen: almacen,
            autenticador: autenticador,
            programador: programador,
            abridor: abridor,
            reloj: { fecha },
            carpetasVolatiles: carpetas,
            region: "ES",
            idioma: .es,
            versionIOS: VersionIOS(mayor: 26)
        ))
    }

    /// El iPhone se desbloquea y el fichero vuelve a poder leerse.
    func hacerAccesible() { protegido?.accesible = true }

    // MARK: Lecturas en tipos básicos

    var hayCatalogo: Bool { sesion.catalogo != nil }
    var hayPlan: Bool { sesion.plan != nil }
    var hechas: Int { sesion.plan?.hechasCuenta ?? -1 }
    var total: Int { sesion.plan?.totalCuenta ?? -1 }
    var riesgo: Int { sesion.perfil?.riesgo ?? -1 }
    var bienvenidaVista: Bool { sesion.estado.ajustes.bienvenidaVista }
    var bloqueoActivado: Bool { sesion.estado.ajustes.bloqueo }
    var recordatorioDias: Int { sesion.estado.ajustes.recordatorioDias }
    var pais: String { sesion.estado.ajustes.pais.rawValue }
    var modosActivos: [String] { sesion.estado.modosActivos.map(\.modo) }

    func ids(en tramo: String) -> [String] {
        guard let plan = sesion.plan, let tramo = Tramo(rawValue: tramo) else { return [] }
        return plan.medidas(en: tramo).map(\.id)
    }

    func tramo(de idMedida: String) -> String? {
        sesion.plan?.tramo(de: idMedida)?.rawValue
    }

    /// Ámbitos de la pantalla de Ayuda, en el orden en que se muestran.
    var ordenAyuda: [String] {
        guard let catalogo = sesion.catalogo else { return [] }
        return Ayuda.pantalla(recursos: catalogo.recursos, pais: sesion.estado.ajustes.pais).grupos.map(\.id)
    }

    var primerModo: String? { sesion.catalogo?.modos.first?.id }

    // MARK: Cambios

    func marcarHecha(_ idMedida: String) { sesion.marcar(idMedida, .hecha) }
    func deshacer(_ idMedida: String) { sesion.marcar(idMedida, .pendiente) }
    func descartar(_ idMedida: String) { sesion.marcar(idMedida, .noAplica) }
    func posponer(_ idMedida: String, dias: Int) { sesion.marcar(idMedida, .pospuesta, dias: dias) }
    func fijarPais(_ codigo: String) { sesion.fijarPais(Pais(rawValue: codigo) ?? .otro) }
}
#endif
