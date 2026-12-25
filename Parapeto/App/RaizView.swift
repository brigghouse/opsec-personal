import SwiftUI

/// Esqueleto (T00): una vista vacía con la marca y el título de la app. Demuestra que la
/// app arranca, que enlaza con `Nucleo`, que los tokens de `DISENO.md` compilan y que los
/// textos salen en español y en inglés. Las pantallas reales llegan con T11 en adelante.
struct RaizView: View {
    private let medidas = Arranque.medidasEnCatalogo()

    var body: some View {
        VStack(alignment: .leading, spacing: Tema.Hueco.s) {
            Abrigo(lado: 96)
            Text("raiz.titulo")
                .font(Tema.Letra.titular)
                .foregroundStyle(Tema.Tinte.tinta)
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("raiz.titulo")
            Text("raiz.texto")
                .font(Tema.Letra.cuerpo)
                .foregroundStyle(Tema.Tinte.tinta2)
            if let medidas {
                Text("raiz.catalogo \(medidas)")
                    .font(Tema.Letra.pie)
                    .foregroundStyle(Tema.Tinte.tinta2)
                    .accessibilityIdentifier("raiz.catalogo")
            } else {
                Text("raiz.catalogo.error")
                    .font(Tema.Letra.pie)
                    .foregroundStyle(Tema.Tinte.tinta2)
                    .accessibilityIdentifier("raiz.catalogo.error")
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .padding(Tema.Hueco.margen)
        .background(Tema.Tinte.suelo)
    }
}

#Preview {
    RaizView()
}
