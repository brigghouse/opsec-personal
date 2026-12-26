import SwiftUI
import Nucleo

/// Un recurso de ayuda. Sin fecha de verificación solo ofrece la web (sección 9 del plan).
struct FilaRecurso: View {
    let recurso: Recurso
    let idioma: Idioma
    var volteada = false
    let alSalir: (Salida) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Tema.Hueco.xxs) {
            Text(recurso.nombre.valor(en: idioma))
                .font(Tema.Letra.subtitulo)
                .foregroundStyle(Tema.Tinte.tinta)
                .sinTruncar()
                .accessibilityAddTraits(.isHeader)
            Text(recurso.para.valor(en: idioma))
                .font(Tema.Letra.nota)
                .foregroundStyle(Tema.Tinte.tinta2)
                .sinTruncar()
            if let horario = recurso.horarioVisible {
                Text(horario.valor(en: idioma))
                    .font(Tema.Letra.pie)
                    .foregroundStyle(Tema.Tinte.tinta3)
                    .sinTruncar()
            }
            if recurso.verificado != nil, let correo = recurso.correo {
                Text(T("ayuda.correo", correo))
                    .font(Tema.Letra.pie)
                    .foregroundStyle(Tema.Tinte.tinta3)
                    .sinTruncar()
                    .textSelection(.enabled)
            }
            if recurso.telefonoVisible != nil, let nota = recurso.nota {
                Text(nota.valor(en: idioma))
                    .font(Tema.Letra.pie)
                    .foregroundStyle(Tema.Tinte.tinta3)
                    .sinTruncar()
            }
            if recurso.verificado == nil, !recurso.emergencia {
                Text(T("ayuda.sin-verificar"))
                    .font(Tema.Letra.pie)
                    .foregroundStyle(Tema.Tinte.tinta3)
                    .sinTruncar()
            }
            FilaAdaptable {
                if let telefono = recurso.telefonoVisible {
                    BotonSecundario(T("ayuda.llamar", Nombres.telefono(telefono)), simbolo: "phone") {
                        alSalir(.llamada(telefono))
                    }
                    .accessibilityIdentifier("ayuda.llamar.\(recurso.id)")
                }
                if let web = recurso.web {
                    BotonSecundario(T("ayuda.abrir-web"), simbolo: "arrow.up.right") {
                        alSalir(.enlace(web))
                    }
                    .accessibilityIdentifier("ayuda.web.\(recurso.id)")
                }
            }
            .padding(.top, Tema.Hueco.xs)
        }
        .sobrePiedra(volteada: volteada)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("ayuda.recurso.\(recurso.id)")
    }
}

/// Confirmación antes de salir de la app: una llamada queda en el registro del teléfono y
/// una página, en el historial del navegador.
struct ConfirmaSalida: ViewModifier {
    @Binding var salida: Salida?
    let alConfirmar: (Salida) -> Void

    private var titulo: String {
        guard let salida else { return "" }
        switch salida {
        case .llamada(let telefono): return T("salida.llamada.titulo", Nombres.telefono(telefono))
        case .enlace: return T("salida.enlace.titulo")
        }
    }

    private var presentada: Binding<Bool> {
        Binding(
            get: { salida != nil },
            set: { nueva in
                if !nueva { salida = nil }
            }
        )
    }

    func body(content: Content) -> some View {
        content.confirmationDialog(titulo, isPresented: presentada, titleVisibility: .visible, presenting: salida) { destino in
            switch destino {
            case .llamada:
                Button(T("salida.llamada.confirmar")) { alConfirmar(destino) }
            case .enlace:
                Button(T("salida.enlace.confirmar")) { alConfirmar(destino) }
            }
            Button(T("comun.cancelar"), role: .cancel) {}
        } message: { destino in
            switch destino {
            case .llamada: Text(T("salida.llamada.mensaje"))
            case .enlace: Text(T("salida.enlace.mensaje"))
            }
        }
    }
}

extension View {
    func confirmaSalida(_ salida: Binding<Salida?>, alConfirmar: @escaping (Salida) -> Void) -> some View {
        modifier(ConfirmaSalida(salida: salida, alConfirmar: alConfirmar))
    }
}
