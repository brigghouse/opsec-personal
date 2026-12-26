import SwiftUI

/// Confirmación antes de salir de la app: una llamada queda en el registro del teléfono y
/// una página, en el historial del navegador.
struct ConfirmaSalida: ViewModifier {
    @Binding var salida: Salida?
    let alConfirmar: (Salida) -> Void

    private var titulo: String {
        guard let salida else { return "" }
        switch salida {
        case .llamada(let telefono): return T("salida.llamada.titulo", Nombres.telefono(telefono))
        case .enlace: return T("salida.enlace.titulo")
        }
    }

    private var presentada: Binding<Bool> {
        Binding(
            get: { salida != nil },
            set: { nueva in
                if !nueva { salida = nil }
            }
        )
    }

    func body(content: Content) -> some View {
        content.confirmationDialog(titulo, isPresented: presentada, titleVisibility: .visible, presenting: salida) { destino in
            switch destino {
            case .llamada:
                Button(T("salida.llamada.confirmar")) { alConfirmar(destino) }
            case .enlace:
                Button(T("salida.enlace.confirmar")) { alConfirmar(destino) }
            }
            Button(T("comun.cancelar"), role: .cancel) {}
        } message: { destino in
            switch destino {
            case .llamada: Text(T("salida.llamada.mensaje"))
            case .enlace: Text(T("salida.enlace.mensaje"))
            }
        }
    }
}

extension View {
    func confirmaSalida(_ salida: Binding<Salida?>, alConfirmar: @escaping (Salida) -> Void) -> some View {
        modifier(ConfirmaSalida(salida: salida, alConfirmar: alConfirmar))
    }
}
