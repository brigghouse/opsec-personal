import Foundation
import Observation
import Nucleo

/// Por qué no se pueden usar los datos guardados (sección 13 del plan). Nunca se sobrescriben.
enum ProblemaDatos: Equatable {
    case versionNueva
    case ilegibles
}

/// Recorrido a pantalla completa por encima de las pestañas.
enum Flujo: Equatable {
    case cuestionario
    case perfil
}

/// Lo que `Sesion` necesita del exterior. `Entorno` lo monta para la app y para las pruebas.
struct Dependencias {
    var almacen: any Almacen
    var autenticador: any Autenticador
    var programador: any Programador
    var abridor: any Abridor
    var reloj: () -> Date
    /// Carpetas que el borrado rápido vacía (`Caches` y `tmp`).
    var carpetasVolatiles: [URL]
    var region: String?
    var idioma: Idioma
    var versionIOS: VersionIOS
}

/// Estado de la app. Las vistas no llaman al motor: leen de aquí y piden cambios aquí.
/// Guarda tras cada cambio; si falla, lo dice sin bloquear y lo reintenta en el siguiente.
@MainActor
@Observable
final class Sesion {
    @ObservationIgnored private let dependencias: Dependencias
    @ObservationIgnored private var autenticando = false
    @ObservationIgnored private var intentoAutomatico = false

    let idioma: Idioma

    private(set) var catalogo: Catalogo?
    private(set) var estado: Estado
    private(set) var problemaDatos: ProblemaDatos?
    private(set) var perfil: Perfil?
    private(set) var plan: Plan?
    private(set) var detectadas: Set<Autocomprobacion> = []
    private(set) var bloqueada: Bool
    private(set) var autenticacionFallida = false
    private(set) var falloGuardado = false
    /// «Se ha borrado todo.» en la Bienvenida, solo durante esta sesión.
    private(set) var avisoBorrado = false
    private(set) var permisoRecordatorioDenegado = false
    var flujo: Flujo?
    /// Dónde está la persona. Vive aquí, y no en las vistas, para volver al mismo paso después
    /// de ir a los Ajustes del iPhone con el bloqueo activado. Nunca se guarda.
    var pestana: Pestana = .plan
    var caminos: [Pestana: [Ruta]] = [:]
    /// Sube cada vez que se completa algo: dispara la vibración.
    private(set) var completadas = 0
    /// Pasos tachados mientras se sigue una medida. Solo en memoria.
    private(set) var pasosVistos: [String: Set<Int>] = [:]

    init(_ dependencias: Dependencias) {
        var inicial = Estado.inicial(pais: Pais.desde(region: dependencias.region))
        var problema: ProblemaDatos?
        do {
            let cargado = try dependencias.almacen.cargar()
            if cargado != Estado.inicial() {
                inicial = cargado
            }
        } catch ErrorAlmacen.esquemaFuturo(_) {
            problema = .versionNueva
        } catch {
            problema = .ilegibles
        }

        // Primero las propiedades sin valor inicial; después, las demás.
        self.dependencias = dependencias
        self.idioma = dependencias.idioma
        self.estado = inicial
        // Sin código en el dispositivo no hay con qué desbloquear: no se bloquea.
        self.bloqueada = problema == nil && inicial.ajustes.bloqueo && dependencias.autenticador.disponible
        self.problemaDatos = problema
        self.catalogo = try? Catalogo.cargar()
        refrescarDetectadas()
        recalcular()
    }

    // MARK: Consultas

    var ahora: Date { dependencias.reloj() }

    var bloqueoDisponible: Bool { dependencias.autenticador.disponible }

    var biometria: Biometria { dependencias.autenticador.biometria }

    var respuestasCompletas: Bool { estado.respuestas?.completas == true }

    var cuestionarioEmpezado: Bool { estado.respuestas != nil }

    func texto(_ texto: Texto) -> String {
        texto.valor(en: idioma)
    }

    /// La medida tal como está en el plan, o `nil` si no es aplicable a este perfil.
    func enPlan(_ idMedida: String) -> MedidaPlan? {
        plan?.todas.first { $0.id == idMedida }
    }

    func situacion(_ idMedida: String) -> EstadoMedida? {
        estado.medidas[idMedida]
    }

    func detectada(_ medida: Medida) -> Bool {
        medida.autocomprobacion.map { detectadas.contains($0) } ?? false
    }

    // MARK: Cálculo y guardado

    private func refrescarDetectadas() {
        var nuevas: Set<Autocomprobacion> = []
        if dependencias.autenticador.disponible { nuevas.insert(.codigo) }
        if dependencias.autenticador.hayBiometria { nuevas.insert(.biometria) }
        if nuevas != detectadas {
            detectadas = nuevas
        }
    }

    private func recalcular() {
        guard let catalogo else {
            perfil = nil
            plan = nil
            return
        }
        let nuevo = Perfil.calcular(
            respuestas: estado.respuestas, pais: estado.ajustes.pais, cuestionario: catalogo.cuestionario
        )
        perfil = nuevo
        if estado.respuestas?.completas == true {
            plan = GeneradorPlan.generar(
                perfil: nuevo, catalogo: catalogo, estado: estado, ahora: dependencias.reloj(),
                versionIOS: dependencias.versionIOS, detectadas: detectadas
            )
        } else {
            plan = nil
        }
    }

    private func guardar() {
        do {
            try dependencias.almacen.guardar(estado)
            falloGuardado = false
        } catch {
            falloGuardado = true
        }
    }

    private func cambiar(_ cambio: (inout Estado) -> Void) {
        guard problemaDatos == nil else { return }
        var copia = estado
        cambio(&copia)
        guard copia != estado else { return }
        estado = copia
        recalcular()
        guardar()
    }

    func reintentarCatalogo() {
        catalogo = try? Catalogo.cargar()
        recalcular()
    }

    // MARK: Bienvenida y cuestionario

    func terminarBienvenida() {
        avisoBorrado = false
        cambiar { $0.ajustes.bienvenidaVista = true }
        flujo = .cuestionario
    }

    func empezarCuestionario() {
        flujo = .cuestionario
    }

    func cerrarFlujo() {
        flujo = nil
    }

    private func conRespuestas(_ cambio: (inout Respuestas) -> Void) {
        let fecha = dependencias.reloj()
        cambiar { estado in
            var respuestas = estado.respuestas ?? Respuestas(fecha: fecha)
            cambio(&respuestas)
            estado.respuestas = respuestas
        }
    }

    /// Marca o desmarca una opción con las reglas del núcleo (única, máximo, «No lo sé»).
    func alternar(_ idOpcion: String, en pregunta: Pregunta) {
        guard let cuestionario = catalogo?.cuestionario else { return }
        conRespuestas { respuestas in
            respuestas.alternar(idOpcion, en: pregunta)
            FlujoCuestionario.limpiar(&respuestas, cuestionario: cuestionario)
        }
    }

    /// Deja constancia de que la pregunta se vio. Si queda vacía, valen sus opciones por defecto.
    func darPorVista(_ pregunta: Pregunta) {
        conRespuestas { respuestas in
            if respuestas.elegidas[pregunta.id] == nil {
                respuestas.elegidas[pregunta.id] = []
            }
        }
    }

    func alternarUso(_ idOpcion: String) {
        conRespuestas { respuestas in
            if let indice = respuestas.usa.firstIndex(of: idOpcion) {
                respuestas.usa.remove(at: indice)
            } else {
                respuestas.usa.append(idOpcion)
            }
        }
    }

    func terminarCuestionario() {
        let fecha = dependencias.reloj()
        conRespuestas { respuestas in
            respuestas.completas = true
            respuestas.fecha = fecha
        }
        flujo = .perfil
    }

    // MARK: Medidas y modos

    func marcar(_ idMedida: String, _ situacion: Situacion, dias: Int? = nil) {
        let fecha = dependencias.reloj()
        if situacion != .pospuesta { pasosVistos[idMedida] = nil }
        if situacion == .hecha { completadas += 1 }
        cambiar { $0.marcar(idMedida, situacion, ahora: fecha, dias: dias) }
    }

    func alternarPaso(_ indice: Int, de idMedida: String) {
        pasosVistos[idMedida, default: []].formSymmetricDifference([indice])
    }

    func alternarPropio(_ id: String) {
        if !estado.propios.contains(id) { completadas += 1 }
        cambiar { $0.alternarPropio(id) }
    }

    func activar(modo idModo: String) {
        let fecha = dependencias.reloj()
        cambiar { $0.activar(modo: idModo, ahora: fecha) }
    }

    func terminar(modo idModo: String) {
        let fecha = dependencias.reloj()
        cambiar { $0.terminar(modo: idModo, ahora: fecha) }
    }

    func darAvisoRupturaPorVisto() {
        cambiar { $0.ajustes.avisoRupturaVisto = true }
    }

    // MARK: Ajustes

    func fijarPais(_ pais: Pais) {
        cambiar { $0.ajustes.pais = pais }
    }

    /// Activar el bloqueo pide autenticarse una vez: así no se queda nadie fuera por error.
    @discardableResult
    func fijarBloqueo(_ activo: Bool) async -> Bool {
        if activo {
            guard dependencias.autenticador.disponible else { return false }
            let correcto = await dependencias.autenticador.autenticar(razon: T("bloqueo.razon"))
            guard correcto else { return false }
        }
        cambiar { $0.ajustes.bloqueo = activo }
        return true
    }

    /// 0 lo apaga. Al encenderlo se pide permiso; sin permiso, se queda apagado.
    func fijarRecordatorio(dias: Int) async {
        permisoRecordatorioDenegado = false
        guard dias > 0 else {
            dependencias.programador.cancelarTodo()
            cambiar { $0.ajustes.recordatorioDias = 0 }
            return
        }
        let permiso = await dependencias.programador.pedirPermiso()
        guard permiso else {
            permisoRecordatorioDenegado = true
            cambiar { $0.ajustes.recordatorioDias = 0 }
            return
        }
        cambiar { $0.ajustes.recordatorioDias = dias }
        await reprogramarRecordatorio()
    }

    /// Texto neutro, siempre el mismo: nunca nombres de medidas ni de modos.
    private func reprogramarRecordatorio() async {
        let dias = estado.ajustes.recordatorioDias
        guard dias > 0, problemaDatos == nil else { return }
        await dependencias.programador.programar(
            dias: dias, titulo: "Parapeto", cuerpo: T("recordatorio.cuerpo")
        )
    }

    // MARK: Bloqueo y segundo plano

    func desbloquear() async {
        guard bloqueada, !autenticando else { return }
        autenticando = true
        let correcto = await dependencias.autenticador.autenticar(razon: T("bloqueo.razon"))
        autenticando = false
        if correcto {
            bloqueada = false
            autenticacionFallida = false
        } else {
            autenticacionFallida = true
        }
    }

    /// Sin periodo de gracia: al salir a segundo plano se vuelve a bloquear.
    func alPasarASegundoPlano() {
        guard problemaDatos == nil, estado.ajustes.bloqueo, dependencias.autenticador.disponible else { return }
        guard !autenticando else { return }
        bloqueada = true
        autenticacionFallida = false
        intentoAutomatico = false
    }

    /// Con el iPhone bloqueado, iOS no deja leer ni escribir el fichero. Si la app arrancó o
    /// guardó en ese momento, los datos no están dañados: se vuelve a intentar al activarse.
    private func releerSiHaceFalta() {
        if problemaDatos == .ilegibles, let cargado = try? dependencias.almacen.cargar() {
            estado = cargado
            problemaDatos = nil
            bloqueada = cargado.ajustes.bloqueo && dependencias.autenticador.disponible
            intentoAutomatico = false
        } else if falloGuardado {
            guardar()
        }
    }

    /// Al arrancar o volver: un solo intento automático de desbloqueo, y el recordatorio al día.
    func alVolverActiva() async {
        releerSiHaceFalta()
        refrescarDetectadas()
        recalcular()
        if bloqueada {
            guard !intentoAutomatico else { return }
            intentoAutomatico = true
            await desbloquear()
        }
        if !bloqueada {
            await reprogramarRecordatorio()
        }
    }

    // MARK: Abrir fuera de la app

    func abrir(_ salida: Salida) {
        guard let url = salida.url else { return }
        dependencias.abridor.abrir(url)
    }

    // MARK: Borrado rápido

    /// Sección 10 del plan: notificaciones, datos, carpetas volátiles y memoria. Devuelve
    /// `false` si algo no se pudo borrar; en ese caso la hoja lo dice y se puede repetir.
    func borrarTodo() -> Bool {
        dependencias.programador.cancelarTodo()
        do {
            try Borrado.ejecutar(almacen: dependencias.almacen, vaciando: dependencias.carpetasVolatiles)
        } catch {
            // Puede haber fallado solo una carpeta volátil, que no guarda nada de la app. Si los
            // datos ya no están, hay que vaciar la memoria: si no, el siguiente cambio los
            // volvería a escribir. Si siguen ahí, se dice y se puede repetir.
            guard let resto = try? dependencias.almacen.cargar(), resto == Estado.inicial() else { return false }
        }
        estado = Estado.inicial(pais: Pais.desde(region: dependencias.region))
        problemaDatos = nil
        bloqueada = false
        autenticacionFallida = false
        falloGuardado = false
        permisoRecordatorioDenegado = false
        flujo = nil
        pestana = .plan
        caminos = [:]
        pasosVistos = [:]
        avisoBorrado = true
        recalcular()
        return true
    }
}
