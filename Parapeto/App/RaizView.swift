import SwiftUI

/// Esqueleto (T00): una vista vacía con el título de la app. Demuestra que la app arranca,
/// que enlaza con `Nucleo` y que los textos salen en español y en inglés. Las pantallas
/// reales llegan con T11 en adelante y su aspecto lo fija `DISENO.md`.
struct RaizView: View {
    private let medidas = Arranque.medidasEnCatalogo()

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("raiz.titulo")
                .font(.largeTitle.bold())
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("raiz.titulo")
            Text("raiz.texto")
                .font(.body)
                .foregroundStyle(.secondary)
            if let medidas {
                Text("raiz.catalogo \(medidas)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .accessibilityIdentifier("raiz.catalogo")
            } else {
                Text("raiz.catalogo.error")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .accessibilityIdentifier("raiz.catalogo.error")
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .padding(24)
    }
}

#Preview {
    RaizView()
}
