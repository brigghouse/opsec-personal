import SwiftUI

/// Un paso numerado de una medida. Sin línea que los una.
struct Paso: View {
    let numero: Int
    let texto: String

    var body: some View {
        HStack(alignment: .top, spacing: Tema.Hueco.s) {
            Text(verbatim: "\(numero)")
                .font(Tema.Letra.numero)
                .foregroundStyle(Tema.Tinte.sobrePiedra)
                .frame(minWidth: 28, minHeight: 28)
                .background(
                    Tema.Tinte.piedra,
                    in: Piedra(amplio: Tema.Forma.cantoAmplioMenor, corto: Tema.Forma.cantoCortoMenor)
                )
                .accessibilityHidden(true)
            Text(texto)
                .font(Tema.Letra.cuerpo)
                .lineSpacing(Tema.Letra.interlineadoLectura)
                .foregroundStyle(Tema.Tinte.tinta)
                .sinTruncar()
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(T("medida.paso.a11y", numero, texto))
    }
}
