import SwiftUI

/// «Borrar todo»: dos toques, desde Ajustes, desde el bloqueo o si los datos no se leen. El
/// aviso del sistema dice qué se borra y qué no puede asegurar.
private struct ConfirmaBorrado: ViewModifier {
    @Binding var presentada: Bool

    @Environment(Sesion.self) private var sesion
    @State private var fallo = false

    func body(content: Content) -> some View {
        content
            .alert(T("borrado.pregunta"), isPresented: $presentada) {
                Button(T("borrado.titulo"), role: .destructive) {
                    if !sesion.borrarTodo() { fallo = true }
                }
                Button(T("comun.cancelar"), role: .cancel) {}
            } message: {
                Text(T("borrado.texto"))
            }
            .alert(T("borrado.error"), isPresented: $fallo) {
                Button(T("comun.cerrar"), role: .cancel) {}
            }
    }
}

extension View {
    func confirmaBorrado(_ presentada: Binding<Bool>) -> some View {
        modifier(ConfirmaBorrado(presentada: presentada))
    }
}
