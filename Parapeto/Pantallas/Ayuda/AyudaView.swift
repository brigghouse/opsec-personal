import SwiftUI
import Nucleo

/// P7 · Ayuda: emergencias arriba, después el país elegido y luego los demás. Antes de
/// llamar o de abrir una página se confirma y se dice qué rastro deja.
struct AyudaView: View {
    let comoHoja: Bool

    @Environment(Sesion.self) private var sesion
    @Environment(\.dismiss) private var cerrar
    @State private var salida: Salida?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                if let catalogo = sesion.catalogo {
                    contenido(Ayuda.pantalla(recursos: catalogo.recursos, pais: sesion.estado.ajustes.pais))
                } else {
                    ErrorCatalogoView()
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, Tema.Hueco.margen)
            .padding(.bottom, Tema.Hueco.l)
        }
        .background(Tema.Tinte.suelo)
        .navigationTitle(T("pestana.ayuda"))
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            if comoHoja {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        cerrar()
                    } label: {
                        Label(T("comun.cerrar"), systemImage: "xmark")
                    }
                    .accessibilityIdentifier("ayuda.cerrar")
                }
            }
        }
        .confirmaSalida($salida) { destino in
            sesion.abrir(destino)
        }
    }

    @ViewBuilder
    private func contenido(_ pantalla: PantallaAyuda) -> some View {
        if let emergencia = pantalla.emergencia, let telefono = emergencia.telefono {
            VStack(alignment: .leading, spacing: Tema.Hueco.s) {
                Text(T("ayuda.peligro"))
                    .font(Tema.Letra.subtitulo)
                    .foregroundStyle(Tema.Tinte.tinta)
                    .sinTruncar()
                    .accessibilityAddTraits(.isHeader)
                BotonSecundario(T("ayuda.llamar", telefono), simbolo: "phone") {
                    salida = .llamada(telefono)
                }
                .accessibilityIdentifier("ayuda.emergencia")
            }
            .sobrePiedra()
            .padding(.top, Tema.Hueco.xs)
        }

        ForEach(pantalla.grupos) { grupo in
            CabeceraTramo(titulo: Nombres.ambito(grupo.ambito))
                .padding(.top, Tema.Hueco.l)
                .padding(.bottom, Tema.Hueco.xs)
                .accessibilityIdentifier("ayuda.grupo.\(grupo.ambito.rawValue)")
            ForEach(Array(grupo.recursos.enumerated()), id: \.element.id) { indice, recurso in
                FilaRecurso(recurso: recurso, idioma: sesion.idioma, volteada: indice % 2 == 1) { destino in
                    salida = destino
                }
                .padding(.bottom, Tema.Hueco.junta)
            }
        }
    }
}
