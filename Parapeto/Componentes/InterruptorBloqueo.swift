import SwiftUI

/// Pedir Face ID, Touch ID o el código al abrir. Está en Ajustes y al terminar las preguntas.
struct InterruptorBloqueo: View {
    @Environment(Sesion.self) private var sesion

    private var texto: String {
        switch sesion.biometria {
        case .faceID: return T("ajustes.bloqueo.faceid")
        case .touchID: return T("ajustes.bloqueo.touchid")
        case .ninguna: return T("ajustes.bloqueo.codigo")
        }
    }

    var body: some View {
        let activo = Binding<Bool>(
            get: { sesion.estado.ajustes.bloqueo },
            set: { nuevo in
                Task { await sesion.fijarBloqueo(nuevo) }
            }
        )
        Toggle(texto, isOn: activo)
            .tint(Color.marca)
            .disabled(!sesion.bloqueoDisponible)
    }
}
