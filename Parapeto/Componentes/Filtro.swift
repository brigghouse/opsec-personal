import SwiftUI
import Nucleo

/// Filtro del plan por área: una fila de piedras menores que se desplaza. `nil` es «Todas».
struct FiltroArea: View {
    @Binding var seleccion: Area?
    let areas: [Area]

    private func piedra(_ titulo: String, activa: Bool, id: String, accion: @escaping () -> Void) -> some View {
        let forma = Piedra(amplio: Tema.Forma.cantoAmplioMenor, corto: Tema.Forma.cantoCortoMenor)
        return Button(action: accion) {
            Text(titulo)
                .font(Tema.Letra.dato)
                .foregroundStyle(activa ? Tema.Tinte.sobrePiedra : Tema.Tinte.tinta)
                .padding(.horizontal, Tema.Hueco.s)
                .frame(minHeight: 36)
                .background(activa ? Tema.Tinte.piedra : Tema.Tinte.losa, in: forma)
                .overlay {
                    if !activa {
                        forma.stroke(Tema.Tinte.borde, lineWidth: Tema.Forma.contorno)
                    }
                }
                .frame(minHeight: Tema.Forma.tactilMinimo)
                .contentShape(Rectangle())
        }
        .buttonStyle(EstiloFila())
        .accessibilityAddTraits(activa ? .isSelected : [])
        .accessibilityIdentifier(id)
    }

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: Tema.Hueco.xs) {
                piedra(T("area.todas"), activa: seleccion == nil, id: "plan.filtro.todas") {
                    seleccion = nil
                }
                ForEach(areas, id: \.self) { area in
                    piedra(Nombres.area(area), activa: seleccion == area, id: "plan.filtro.\(area.rawValue)") {
                        seleccion = area
                    }
                }
            }
            .padding(.horizontal, Tema.Hueco.margen)
        }
    }
}
