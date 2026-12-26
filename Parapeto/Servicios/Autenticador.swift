import Foundation
import LocalAuthentication

/// Qué biometría tiene el dispositivo. Solo sirve para elegir palabra y símbolo.
enum Biometria: Equatable {
    case faceID
    case touchID
    case ninguna
}

/// Bloqueo de la app y autocomprobaciones, tras un protocolo para poder probar sin Face ID.
@MainActor
protocol Autenticador {
    /// El dispositivo tiene código: se puede pedir autenticación.
    var disponible: Bool { get }
    /// Hay una cara o una huella registrada.
    var hayBiometria: Bool { get }
    var biometria: Biometria { get }
    /// Face ID o Touch ID, con el código del dispositivo como alternativa.
    func autenticar(razon: String) async -> Bool
}

/// `LocalAuthentication`. Lo único que la app llega a saber: si hay código y si hay biometría.
struct AutenticadorLocal: Autenticador {
    var disponible: Bool {
        LAContext().canEvaluatePolicy(.deviceOwnerAuthentication, error: nil)
    }

    var hayBiometria: Bool {
        LAContext().canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: nil)
    }

    var biometria: Biometria {
        let contexto = LAContext()
        _ = contexto.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: nil)
        switch contexto.biometryType {
        case .faceID: return .faceID
        case .touchID: return .touchID
        default: return .ninguna
        }
    }

    func autenticar(razon: String) async -> Bool {
        let contexto = LAContext()
        do {
            return try await contexto.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: razon)
        } catch {
            return false
        }
    }
}

/// Doble para pruebas y para los argumentos `-pruebas-autenticador ok|falla`.
final class AutenticadorFalso: Autenticador {
    let disponible: Bool
    let hayBiometria: Bool
    let exito: Bool
    private(set) var intentos = 0

    /// Tras estos aciertos, falla: para probar qué se ve al volver a la app bloqueada.
    let maximoExitos: Int

    init(disponible: Bool = true, exito: Bool = true, maximoExitos: Int = .max) {
        self.maximoExitos = maximoExitos
        self.disponible = disponible
        self.hayBiometria = disponible
        self.exito = exito
    }

    var biometria: Biometria { disponible ? .faceID : .ninguna }

    func autenticar(razon: String) async -> Bool {
        intentos += 1
        return exito && intentos <= maximoExitos
    }
}
