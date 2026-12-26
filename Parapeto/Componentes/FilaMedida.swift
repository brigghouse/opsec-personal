import SwiftUI
import Nucleo

/// Lo que dice la marca de una fila. Nunca depende solo del color.
enum MarcaClase: Equatable {
    case pendiente
    case hecha
    case detectada
    case noAplica
    case pospuesta

    var nombre: String {
        switch self {
        case .pendiente: return T("estado.pendiente")
        case .hecha: return T("estado.hecha")
        case .detectada: return T("estado.detectada.a11y")
        case .noAplica: return T("estado.noAplica")
        case .pospuesta: return T("estado.pospuesta")
        }
    }
}

/// Piedra menor de 28 × 24: maciza con marca si está hecha, en contorno si no.
struct MarcaEstado: View {
    let clase: MarcaClase

    private var simbolo: String? {
        switch clase {
        case .pendiente, .hecha: return nil
        case .detectada: return "iphone"
        case .noAplica: return "minus"
        case .pospuesta: return "clock"
        }
    }

    var body: some View {
        ZStack {
            if clase == .hecha {
                Piedra(amplio: Tema.Forma.cantoAmplioMenor, corto: Tema.Forma.cantoCortoMenor)
                    .fill(Tema.Tinte.piedra)
                Image(systemName: "checkmark")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(Tema.Tinte.sobrePiedra)
            } else {
                Piedra(amplio: Tema.Forma.cantoAmplioMenor, corto: Tema.Forma.cantoCortoMenor)
                    .stroke(Tema.Tinte.borde, lineWidth: Tema.Forma.contorno)
                if let simbolo {
                    Image(systemName: simbolo)
                        .font(.system(size: 11))
                        .foregroundStyle(clase == .detectada ? Tema.Tinte.tinta2 : Tema.Tinte.tinta3)
                }
            }
        }
        .frame(width: 28, height: 24)
        .accessibilityHidden(true)
    }
}

/// Dato extra de la línea de metadatos («Se nota», «Requiere iOS 18», «Hecha hace 3 meses»).
struct DatoFila: Equatable {
    var simbolo: String?
    let texto: String
}

/// Una medida en una lista: marca, título y una línea de metadatos. La pinta quien la usa
/// dentro de un enlace o un botón; `etiquetaAccesible` da la frase única de VoiceOver.
struct FilaMedida: View {
    let titulo: String
    let marca: MarcaClase
    let area: Area
    let minutos: Int
    let coste: Int
    var extras: [DatoFila] = []
    var volteada = false

    @Environment(\.dynamicTypeSize) private var tipo

    /// «Pon un código… iPhone. 5 minutos. Coste bajo. Pendiente.»
    var etiquetaAccesible: String {
        var partes = [
            titulo,
            Nombres.area(area),
            T("medida.minutos.a11y", minutos),
            Nombres.costeAccesible(coste),
            marca.nombre
        ]
        partes.append(contentsOf: extras.map(\.texto))
        return partes.joined(separator: ". ")
    }

    private var baseEnLinea: some View {
        HStack(spacing: Tema.Hueco.xs) {
            Text(Nombres.area(area))
            Text(verbatim: "·")
            Text(Nombres.minutos(minutos))
        }
    }

    private var datosBase: some View {
        ViewThatFits(in: .horizontal) {
            baseEnLinea
            VStack(alignment: .leading, spacing: Tema.Hueco.xxs) {
                Text(Nombres.area(area))
                Text(Nombres.minutos(minutos))
            }
        }
    }

    private var datosCoste: some View {
        HStack(spacing: Tema.Hueco.junta) {
            PilaCoste(coste: coste)
            Text(Nombres.coste(coste))
        }
    }

    private var datosExtra: some View {
        ForEach(extras, id: \.texto) { dato in
            HStack(spacing: Tema.Hueco.xxs) {
                if let simbolo = dato.simbolo {
                    Image(systemName: simbolo)
                }
                Text(dato.texto)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var metadatos: some View {
        VStack(alignment: .leading, spacing: Tema.Hueco.xxs) {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: Tema.Hueco.xs) {
                    baseEnLinea
                    Text(verbatim: "·")
                    datosCoste
                }
                VStack(alignment: .leading, spacing: Tema.Hueco.xxs) {
                    datosBase
                    datosCoste
                }
            }
            datosExtra
        }
        .font(Tema.Letra.dato)
        .foregroundStyle(Tema.Tinte.tinta3)
    }

    private var textos: some View {
        VStack(alignment: .leading, spacing: Tema.Hueco.xxs) {
            Text(titulo)
                .font(Tema.Letra.subtitulo)
                .foregroundStyle(Tema.Tinte.tinta)
                .sinTruncar()
            metadatos
        }
    }

    var body: some View {
        Group {
            if tipo.isAccessibilitySize {
                VStack(alignment: .leading, spacing: Tema.Hueco.xs) {
                    MarcaEstado(clase: marca)
                    textos
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                HStack(alignment: .center, spacing: Tema.Hueco.s) {
                    MarcaEstado(clase: marca)
                    textos
                    Spacer(minLength: Tema.Hueco.xs)
                    Image(systemName: "chevron.right")
                        .font(Tema.Letra.nota)
                        .foregroundStyle(Tema.Tinte.tinta3)
                        .accessibilityHidden(true)
                }
            }
        }
        .frame(minHeight: Tema.Forma.altoFilaMinimo - 2 * Tema.Forma.rellenoPiedra)
        .sobrePiedra(volteada: volteada)
        .contentShape(Piedra(volteada: volteada))
    }
}
