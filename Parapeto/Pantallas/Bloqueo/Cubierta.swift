import SwiftUI
import UIKit

/// La torre y el nombre, en el mismo sitio en Bloqueo y en Cubierta: al bloquearse no hay
/// salto. En gris: nada que llame la atención.
struct MarcaCentrada: View {
    var body: some View {
        VStack(spacing: 16) {
            Image("torre")
                .resizable()
                .scaledToFit()
                .frame(height: 64)
                .foregroundStyle(Color(.tertiaryLabel))
                .accessibilityHidden(true)
            Text(verbatim: "Parapeto")
                .font(.title2.bold())
                .accessibilityAddTraits(.isHeader)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.systemBackground))
    }
}

/// Cubierta de privacidad (P10): opaca, sin desenfoque, sin nada del contenido.
struct CubiertaView: View {
    var body: some View {
        MarcaCentrada()
            .ignoresSafeArea()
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
        anfitrion.view.backgroundColor = .systemBackground
        nueva.rootViewController = anfitrion
        nueva.isHidden = false
        ventana = nueva
    }

    func ocultar() {
        ventana?.isHidden = true
        ventana = nil
    }
}
