import SwiftUI

@main
struct ParapetoApp: App {
    @State private var sesion: Sesion

    init() {
        _sesion = State(initialValue: Sesion(Entorno.dependencias()))
    }

    var body: some Scene {
        WindowGroup {
            RaizView()
                .environment(sesion)
                .tint(Color.marca)
                .preferredColorScheme(Entorno.argumentosDePrueba.contains("-pruebas-oscuro") ? .dark : nil)
        }
    }
}
