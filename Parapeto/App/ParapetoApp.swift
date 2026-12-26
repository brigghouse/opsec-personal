import SwiftUI

@main
struct ParapetoApp: App {
    @State private var sesion: Sesion

    init() {
        Tema.aplicarAparienciaUIKit()
        _sesion = State(initialValue: Sesion(Entorno.dependencias()))
    }

    var body: some Scene {
        WindowGroup {
            RaizView()
                .environment(sesion)
                .tint(Tema.Tinte.lumbre)
                .preferredColorScheme(Entorno.argumentosDePrueba.contains("-pruebas-oscuro") ? .dark : nil)
        }
    }
}
