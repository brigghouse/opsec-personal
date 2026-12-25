import SwiftUI

/// Aviso en frío (`sombra`), error (`borrar`) o neutro (`losa`). Nunca amarillo ni triángulos.
struct Aviso<Extra: View>: View {
    enum Clase {
        case nota
        case error
        case neutro
    }

    let simbolo: String
    let texto: String
    var clase: Clase = .nota
    var volteada = false
    private let extra: Extra

    init(
        simbolo: String,
        texto: String,
        clase: Clase = .nota,
        volteada: Bool = false,
        @ViewBuilder extra: () -> Extra
    ) {
        self.simbolo = simbolo
        self.texto = texto
        self.clase = clase
        self.volteada = volteada
        self.extra = extra()
    }

    private var fondo: Color {
        switch clase {
        case .nota: return Tema.Tinte.sombraSuave
        case .error: return Tema.Tinte.borrarSuave
        case .neutro: return Tema.Tinte.losa
        }
    }

    private var tinteSimbolo: Color {
        switch clase {
        case .nota: return Tema.Tinte.sombra
        case .error: return Tema.Tinte.borrar
        case .neutro: return Tema.Tinte.piedra
        }
    }

    var body: some View {
        HStack(alignment: .top, spacing: Tema.Hueco.s) {
            Image(systemName: simbolo)
                .font(.system(size: 20))
                .foregroundStyle(tinteSimbolo)
                .frame(width: 24, height: 24)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: Tema.Hueco.xs) {
                Text(texto)
                    .font(Tema.Letra.nota)
                    .foregroundStyle(Tema.Tinte.tinta)
                    .sinTruncar()
                extra
            }
            Spacer(minLength: 0)
        }
        .sobrePiedra(fondo, volteada: volteada)
    }
}

extension Aviso where Extra == EmptyView {
    init(simbolo: String, texto: String, clase: Clase = .nota, volteada: Bool = false) {
        self.init(simbolo: simbolo, texto: texto, clase: clase, volteada: volteada) { EmptyView() }
    }
}
