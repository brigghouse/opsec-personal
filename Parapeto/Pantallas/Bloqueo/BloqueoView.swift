import SwiftUI

/// P9 · Bloqueo. Solo el nombre de la app, «Desbloquear» y «Borrar datos».
struct BloqueoView: View {
    @Environment(Sesion.self) private var sesion
    @State private var borrando = false

    var body: some View {
        MarcaCentrada()
            .ignoresSafeArea()
            .safeAreaInset(edge: .bottom) {
                VStack(spacing: 12) {
                    if sesion.autenticacionFallida {
                        Text(T("bloqueo.fallo"))
                            .font(.subheadline)
                            .foregroundStyle(Color.texto2)
                            .multilineTextAlignment(.center)
                    }
                    BotonPrincipal(sesion.autenticacionFallida ? T("comun.reintentar") : T("bloqueo.desbloquear")) {
                        Task { await sesion.desbloquear() }
                    }
                    .accessibilityIdentifier("bloqueo.desbloquear")
                    Button(role: .destructive) {
                        borrando = true
                    } label: {
                        RotuloEnlace(T("bloqueo.borrar"))
                    }
                    .accessibilityIdentifier("bloqueo.borrar")
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 12)
            }
            .confirmaBorrado($borrando)
    }
}

/// `estado.json` ilegible o de una versión más nueva. Nunca se sobrescribe: la única salida
/// desde la app es borrar y empezar.
struct ErrorDatosView: View {
    let problema: ProblemaDatos
    @State private var borrando = false

    var body: some View {
        ContentUnavailableView {
            Label(
                problema == .versionNueva ? T("datos.version-nueva") : T("datos.ilegibles"),
                systemImage: "exclamationmark.triangle"
            )
        } description: {
            Text(T("datos.texto"))
        } actions: {
            Button(T("datos.borrar"), role: .destructive) {
                borrando = true
            }
            .accessibilityIdentifier("datos.borrar")
        }
        .confirmaBorrado($borrando)
    }
}
