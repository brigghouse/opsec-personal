import SwiftUI

/// Cabecera de un tramo del plan o de una fase de un modo. Si lleva `alPulsar`, es un botón
/// que pliega y abre el tramo.
struct CabeceraTramo: View {
    let titulo: String
    var prefijo: String?
    var recuento: Int?
    var conPunto = false
    /// `nil` si el tramo no se pliega.
    var abierto: Bool?
    var alPulsar: (() -> Void)?

    private var etiqueta: String {
        if let prefijo { return "\(prefijo). \(titulo)" }
        return titulo
    }

    private var fila: some View {
        HStack(alignment: .firstTextBaseline, spacing: Tema.Hueco.xs) {
            if conPunto {
                PuntoLumbre()
                    .offset(y: -4)
            }
            if let prefijo {
                Text(prefijo)
                    .font(Tema.Letra.dato)
                    .foregroundStyle(Tema.Tinte.tinta3)
            }
            Text(titulo)
                .font(Tema.Letra.titulo)
                .foregroundStyle(Tema.Tinte.tinta)
                .sinTruncar()
            if let recuento {
                Text(verbatim: "\(recuento)")
                    .font(Tema.Letra.dato)
                    .foregroundStyle(Tema.Tinte.tinta3)
            }
            Spacer(minLength: 0)
            if let abierto {
                Image(systemName: "chevron.down")
                    .font(Tema.Letra.nota)
                    .foregroundStyle(Tema.Tinte.tinta3)
                    .rotationEffect(.degrees(abierto ? 180 : 0))
            }
        }
        .frame(maxWidth: .infinity, minHeight: Tema.Forma.tactilMinimo, alignment: .leading)
        .contentShape(Rectangle())
    }

    var body: some View {
        if let alPulsar {
            Button(action: alPulsar) { fila }
                .buttonStyle(EstiloFila())
                .accessibilityLabel(etiqueta)
                .accessibilityValue(valor)
                .accessibilityAddTraits(.isHeader)
        } else {
            fila
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(etiqueta)
                .accessibilityValue(valor)
                .accessibilityAddTraits(.isHeader)
        }
    }

    private var valor: String {
        var partes: [String] = []
        if let recuento { partes.append(T("tramo.recuento.a11y", recuento)) }
        if let abierto { partes.append(abierto ? T("tramo.abierto.a11y") : T("tramo.plegado.a11y")) }
        return partes.joined(separator: ", ")
    }
}
