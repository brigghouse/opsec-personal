import SwiftUI

/// Una opción del cuestionario. Círculo si la pregunta es de respuesta única; piedra menor
/// si admite varias. Seleccionada: fondo `lumbreSuave`, contorno y marca de `lumbre`.
struct OpcionCuestionario: View {
    let texto: String
    let multiple: Bool
    let seleccionada: Bool
    /// Máximo alcanzado: no se puede marcar.
    var atenuada = false
    var volteada = false
    let accion: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reducir

    @ViewBuilder
    private var marca: some View {
        ZStack {
            if multiple {
                let forma = Piedra(amplio: Tema.Forma.cantoAmplioMenor, corto: Tema.Forma.cantoCortoMenor)
                if seleccionada {
                    forma.fill(Tema.Tinte.lumbre)
                } else {
                    forma.stroke(Tema.Tinte.borde, lineWidth: Tema.Forma.contorno)
                }
            } else {
                if seleccionada {
                    Circle().fill(Tema.Tinte.lumbre)
                } else {
                    Circle().stroke(Tema.Tinte.borde, lineWidth: Tema.Forma.contorno)
                }
            }
            if seleccionada {
                Image(systemName: "checkmark")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(Tema.Tinte.sobreLumbre)
            }
        }
        .frame(width: 24, height: 24)
        .accessibilityHidden(true)
    }

    var body: some View {
        Button(action: accion) {
            HStack(spacing: Tema.Hueco.s) {
                marca
                Text(texto)
                    .font(Tema.Letra.cuerpo)
                    .foregroundStyle(atenuada ? Tema.Tinte.tinta3 : Tema.Tinte.tinta)
                    .sinTruncar()
                Spacer(minLength: 0)
            }
            .padding(Tema.Forma.rellenoPiedra)
            .frame(maxWidth: .infinity, minHeight: 56, alignment: .leading)
            .background(seleccionada ? Tema.Tinte.lumbreSuave : Tema.Tinte.losa, in: Piedra(volteada: volteada))
            .overlay {
                if seleccionada {
                    Piedra(volteada: volteada)
                        .stroke(Tema.Tinte.lumbre, lineWidth: Tema.Forma.contornoSeleccion)
                }
            }
            .contentShape(Piedra(volteada: volteada))
        }
        .buttonStyle(EstiloFila())
        .animation(Tema.Gesto.si(reducir, Tema.Gesto.aparecer), value: seleccionada)
        .accessibilityAddTraits(seleccionada ? .isSelected : [])
        .accessibilityHint(atenuada ? T("cuestionario.maximo.a11y") : "")
    }
}
