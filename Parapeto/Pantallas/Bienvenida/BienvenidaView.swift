import SwiftUI

/// P1 · Bienvenida: una sola pantalla. Qué hace, dónde se queda, que se puede ver que está
/// instalada y qué no hace. «Necesito ayuda ahora» siempre al pie.
struct BienvenidaView: View {
    /// Crece con la letra: con un ancho fijo, el icono acababa pegado al texto.
    @ScaledMetric(relativeTo: .title2) private var anchoIcono: CGFloat = 32
    @Environment(Sesion.self) private var sesion
    @State private var ayuda = false

    /// Los tres límites, enteros y juntos. Se repiten sueltos en Ajustes.
    private var limites: String {
        (1...3).map { T("bienvenida.2.limite.\($0)") }.joined(separator: " ")
    }

    private func punto(_ simbolo: String, _ titulo: String, _ texto: String) -> some View {
        HStack(alignment: .top, spacing: 16) {
            Image(systemName: simbolo)
                .font(.title2)
                .foregroundStyle(Color.marca)
                .frame(width: anchoIcono)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(titulo)
                    .font(.headline)
                Text(texto)
                    .font(.subheadline)
            }
        }
        .accessibilityElement(children: .combine)
    }

    var body: some View {
        PantallaLectura {
            if sesion.avisoBorrado {
                Label(T("bienvenida.borrado"), systemImage: "checkmark.circle.fill")
                    .font(.headline)
                    .foregroundStyle(Color.marca)
                    .accessibilityIdentifier("bienvenida.borrado")
            }
            Text(T("bienvenida.titulo"))
                .font(.largeTitle.bold())
                .accessibilityAddTraits(.isHeader)
            punto("checklist", T("bienvenida.plan.titulo"), T("bienvenida.plan.texto"))
            punto("iphone", T("bienvenida.datos.titulo"), T("bienvenida.datos.texto"))
            // El rastro de la descarga ya existe: hay que decirlo antes de empezar.
            punto("eye", T("bienvenida.rastro.titulo"), T("bienvenida.rastro.texto"))
                .accessibilityIdentifier("bienvenida.rastro")
            punto("hand.raised", T("bienvenida.limites.titulo"), limites)
                .accessibilityIdentifier("bienvenida.limites")
        } pie: {
            BotonPrincipal(T("bienvenida.empezar")) {
                sesion.terminarBienvenida()
            }
            .accessibilityIdentifier("bienvenida.siguiente")
            Button {
                ayuda = true
            } label: {
                RotuloEnlace(T("bienvenida.ayuda"))
            }
            .accessibilityIdentifier("bienvenida.ayuda")
        }
        .sheet(isPresented: $ayuda) { HojaAyuda() }
    }
}
