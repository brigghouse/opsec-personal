import SwiftUI

/// P1 · Bienvenida: qué hace, qué no hace y dónde se queda. Tres páginas; «Necesito ayuda
/// ahora» está en todas.
struct BienvenidaView: View {
    @Environment(Sesion.self) private var sesion
    @Environment(\.accessibilityReduceMotion) private var reducir
    @State private var pagina = 0
    @State private var ayuda = false

    private static let paginas = 3

    var body: some View {
        VStack(spacing: 0) {
            TabView(selection: $pagina) {
                ForEach(0..<Self.paginas, id: \.self) { indice in
                    ScrollView {
                        contenido(indice)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, Tema.Hueco.margen)
                            .padding(.top, Tema.Hueco.xxl)
                            .padding(.bottom, Tema.Hueco.l)
                    }
                    .tag(indice)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))

            VStack(spacing: Tema.Hueco.xs) {
                BotonPrincipal(pagina < Self.paginas - 1 ? T("comun.siguiente") : T("bienvenida.empezar")) {
                    avanzar()
                }
                .accessibilityIdentifier("bienvenida.siguiente")
                BotonTexto(T("bienvenida.ayuda")) {
                    ayuda = true
                }
                .accessibilityIdentifier("bienvenida.ayuda")
            }
            .padding(.horizontal, Tema.Hueco.margen)
            .padding(.bottom, Tema.Hueco.xs)
        }
        .background(Tema.Tinte.suelo)
        .sheet(isPresented: $ayuda) {
            NavigationStack {
                AyudaView(comoHoja: true)
            }
        }
    }

    private func avanzar() {
        if pagina < Self.paginas - 1 {
            withAnimation(Tema.Gesto.si(reducir, Tema.Gesto.aparecer)) {
                pagina += 1
            }
        } else {
            sesion.terminarBienvenida()
        }
    }

    @ViewBuilder
    private func contenido(_ indice: Int) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            if indice == 0 {
                Abrigo(lado: 160)
            } else {
                Hilada(total: Self.paginas, hechas: indice + 1, porHilada: Self.paginas, alto: 10)
                    .frame(width: 96)
                    .accessibilityElement()
                    .accessibilityLabel(T("bienvenida.pagina.a11y", indice + 1, Self.paginas))
            }
            if indice == 0, sesion.avisoBorrado {
                Aviso(simbolo: "info.circle", texto: T("bienvenida.borrado"))
                    .padding(.top, Tema.Hueco.l)
                    .accessibilityIdentifier("bienvenida.borrado")
            }
            Text(T("bienvenida.\(indice + 1).titulo"))
                .font(Tema.Letra.titular)
                .foregroundStyle(Tema.Tinte.tinta)
                .sinTruncar()
                .padding(.top, Tema.Hueco.xl)
                .accessibilityAddTraits(.isHeader)
            switch indice {
            case 0:
                Text(T("bienvenida.1.texto"))
                    .font(Tema.Letra.cuerpo)
                    .foregroundStyle(Tema.Tinte.tinta2)
                    .sinTruncar()
                    .padding(.top, Tema.Hueco.s)
            case 1:
                VStack(spacing: Tema.Hueco.junta) {
                    ForEach(1...3, id: \.self) { numero in
                        Aviso(
                            simbolo: "info.circle",
                            texto: T("bienvenida.2.limite.\(numero)"),
                            volteada: numero % 2 == 0
                        )
                    }
                }
                .padding(.top, Tema.Hueco.m)
            default:
                VStack(alignment: .leading, spacing: Tema.Hueco.s) {
                    ForEach(1...3, id: \.self) { numero in
                        HStack(alignment: .firstTextBaseline, spacing: Tema.Hueco.s) {
                            Image(systemName: "checkmark")
                                .font(Tema.Letra.subtitulo)
                                .foregroundStyle(Tema.Tinte.piedra)
                                .accessibilityHidden(true)
                            Text(T("bienvenida.3.linea.\(numero)"))
                                .font(Tema.Letra.cuerpo)
                                .foregroundStyle(Tema.Tinte.tinta)
                                .sinTruncar()
                        }
                    }
                    // El rastro de la descarga ya existe: hay que decirlo antes de empezar.
                    Aviso(simbolo: "eye", texto: T("bienvenida.3.rastro"))
                        .padding(.top, Tema.Hueco.xs)
                        .accessibilityIdentifier("bienvenida.rastro")
                }
                .padding(.top, Tema.Hueco.m)
            }
        }
    }
}
