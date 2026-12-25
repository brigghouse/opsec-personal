import SwiftUI

@main
struct ParapetoApp: App {
    init() {
        Tema.aplicarAparienciaUIKit()
    }

    var body: some Scene {
        WindowGroup {
            RaizView()
                .tint(Tema.Tinte.lumbre)
        }
    }
}
