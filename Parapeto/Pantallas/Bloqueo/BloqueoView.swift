import SwiftUI

/// P9 · Bloqueo. Solo el nombre de la app, «Desbloquear» y «Borrar datos». Sin animación.
struct BloqueoView: View {
    @Environment(Sesion.self) private var sesion
    @State private var borrando = false

    var body: some View {
        MarcaCentrada {
            if sesion.autenticacionFallida {
                Text(T("bloqueo.fallo"))
                    .font(Tema.Letra.nota)
                    .foregroundStyle(Tema.Tinte.tinta2)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, Tema.Hueco.s)
            }
            BotonPrincipal(sesion.autenticacionFallida ? T("comun.reintentar") : T("bloqueo.desbloquear")) {
                Task { await sesion.desbloquear() }
            }
            .frame(maxWidth: 280)
            .padding(.top, sesion.autenticacionFallida ? Tema.Hueco.xs : 40)
            .accessibilityIdentifier("bloqueo.desbloquear")
        }
        .overlay(alignment: .bottom) {
            BotonBorrar(T("bloqueo.borrar"), soloTexto: true) {
                borrando = true
            }
            .padding(.bottom, Tema.Hueco.m)
            .accessibilityIdentifier("bloqueo.borrar")
        }
        .sheet(isPresented: $borrando) {
            BorradoView()
        }
    }
}

/// `estado.json` ilegible o de una versión más nueva (DISENO 9.4). Nunca se sobrescribe:
/// la única salida desde la app es borrar y empezar.
struct ErrorDatosView: View {
    let problema: ProblemaDatos
    @State private var borrando = false

    var body: some View {
        VStack(spacing: 0) {
            Spacer(minLength: 0)
            Abrigo(lado: 120, conLumbre: false)
            Text(problema == .versionNueva ? T("datos.version-nueva") : T("datos.ilegibles"))
                .font(Tema.Letra.titulo)
                .foregroundStyle(Tema.Tinte.tinta)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, Tema.Hueco.margen)
                .accessibilityAddTraits(.isHeader)
            Text(T("datos.texto"))
                .font(Tema.Letra.cuerpo)
                .foregroundStyle(Tema.Tinte.tinta2)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, Tema.Hueco.s)
            BotonBorrar(T("datos.borrar")) {
                borrando = true
            }
            .padding(.top, Tema.Hueco.xl)
            .accessibilityIdentifier("datos.borrar")
            Spacer(minLength: 0)
        }
        .padding(.horizontal, Tema.Hueco.margen)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Tema.Tinte.suelo)
        .sheet(isPresented: $borrando) {
            BorradoView()
        }
    }
}
