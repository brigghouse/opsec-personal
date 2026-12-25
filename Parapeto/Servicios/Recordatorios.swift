import Foundation
import UserNotifications

/// Recordatorio local de revisión, tras un protocolo para poder probarlo.
@MainActor
protocol Programador {
    /// Pide permiso de notificaciones (iOS solo pregunta la primera vez).
    func pedirPermiso() async -> Bool
    /// Deja una sola notificación pendiente, dentro de `dias` días.
    func programar(dias: Int, titulo: String, cuerpo: String) async
    /// Quita las pendientes y las entregadas.
    func cancelarTodo()
}

struct RecordatoriosLocales: Programador {
    static let identificador = "revision"

    func pedirPermiso() async -> Bool {
        let centro = UNUserNotificationCenter.current()
        do {
            return try await centro.requestAuthorization(options: [.alert])
        } catch {
            return false
        }
    }

    func programar(dias: Int, titulo: String, cuerpo: String) async {
        guard dias > 0 else { return }
        let centro = UNUserNotificationCenter.current()
        centro.removePendingNotificationRequests(withIdentifiers: [Self.identificador])
        let contenido = UNMutableNotificationContent()
        contenido.title = titulo
        contenido.body = cuerpo
        let disparo = UNTimeIntervalNotificationTrigger(timeInterval: TimeInterval(dias) * 86_400, repeats: false)
        let peticion = UNNotificationRequest(identifier: Self.identificador, content: contenido, trigger: disparo)
        do {
            try await centro.add(peticion)
        } catch {
            // Sin permiso o sin sitio: no hay recordatorio. No es un error que mostrar.
        }
    }

    func cancelarTodo() {
        let centro = UNUserNotificationCenter.current()
        centro.removeAllPendingNotificationRequests()
        centro.removeAllDeliveredNotifications()
    }
}

/// Doble para pruebas: apunta lo que se le pide y no toca el sistema.
final class ProgramadorFalso: Programador {
    struct Peticion: Equatable {
        let dias: Int
        let titulo: String
        let cuerpo: String
    }

    var permiso: Bool
    private(set) var peticiones = 0
    private(set) var programados: [Peticion] = []
    private(set) var cancelaciones = 0

    init(permiso: Bool = true) {
        self.permiso = permiso
    }

    func pedirPermiso() async -> Bool {
        peticiones += 1
        return permiso
    }

    func programar(dias: Int, titulo: String, cuerpo: String) async {
        programados.append(Peticion(dias: dias, titulo: titulo, cuerpo: cuerpo))
    }

    func cancelarTodo() {
        cancelaciones += 1
    }
}
