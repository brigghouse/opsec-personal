import SwiftUI
import UIKit

/// La marca y el nombre, en el mismo sitio en Bloqueo y en Cubierta: al bloquearse no hay
/// salto. `bajo` ocupa una zona de alto reservado, esté llena o vacía.
struct MarcaCentrada<Bajo: View>: View {
    var conLumbre = true
    private let bajo: Bajo

    init(conLumbre: Bool = true, @ViewBuilder bajo: () -> Bajo) {
        self.conLumbre = conLumbre
        self.bajo = bajo()
    }

    var body: some View {
        VStack(spacing: 0) {
            Spacer(minLength: 0)
            Abrigo(lado: 120, conLumbre: conLumbre)
            Text(verbatim: "Parapeto")
                .font(Tema.Letra.titular)
                .foregroundStyle(Tema.Tinte.tinta)
                .padding(.top, Tema.Hueco.margen)
                .accessibilityAddTraits(.isHeader)
            VStack(spacing: Tema.Hueco.s) {
                bajo
            }
            .frame(maxWidth: .infinity, minHeight: 170, alignment: .top)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, Tema.Hueco.margen)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Tema.Tinte.suelo)
    }
}

/// Cubierta de privacidad (P10): opaca, sin desenfoque, sin nada del contenido.
struct CubiertaView: View {
    var body: some View {
        MarcaCentrada { EmptyView() }
            .accessibilityIdentifier("cubierta")
    }
}

/// La cubierta va en una ventana propia por encima de todo, hojas y diálogos incluidos,
/// para que la instantánea del selector de apps no enseñe el plan. Aparece sin animación.
@MainActor
final class VentanaCubierta {
    private var ventana: UIWindow?

    func mostrar() {
        guard ventana == nil else { return }
        let escenas = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        guard let escena = escenas.first else { return }
        let nueva = UIWindow(windowScene: escena)
        nueva.windowLevel = UIWindow.Level(rawValue: UIWindow.Level.alert.rawValue + 1)
        let anfitrion = UIHostingController(rootView: CubiertaView())
        anfitrion.view.backgroundColor = UIColor(named: "suelo")
        nueva.rootViewController = anfitrion
        nueva.isHidden = false
        ventana = nueva
    }

    func ocultar() {
        ventana?.isHidden = true
        ventana = nil
    }
}
