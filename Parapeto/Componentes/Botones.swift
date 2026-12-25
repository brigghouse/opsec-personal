import SwiftUI

/// Aspecto de un botón secundario: piedra de `losa` con contorno. Lo comparten el estilo de
/// botón y las etiquetas de menú.
struct AspectoSecundario: ViewModifier {
    var pulsado = false
    @Environment(\.isEnabled) private var activo

    func body(content: Content) -> some View {
        content
            .font(Tema.Letra.boton)
            .multilineTextAlignment(.center)
            .foregroundStyle(activo ? Tema.Tinte.tinta : Tema.Tinte.tinta3)
            .padding(.horizontal, Tema.Hueco.m)
            .padding(.vertical, Tema.Hueco.s)
            .frame(maxWidth: .infinity, minHeight: Tema.Forma.altoBoton)
            .background(pulsado ? Tema.Tinte.losaHundida : Tema.Tinte.losa, in: Piedra())
            .overlay { Piedra().stroke(Tema.Tinte.borde, lineWidth: Tema.Forma.contorno) }
            .contentShape(Piedra())
    }
}

struct EstiloPrincipal: ButtonStyle {
    @Environment(\.isEnabled) private var activo

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Tema.Letra.boton)
            .multilineTextAlignment(.center)
            .foregroundStyle(activo ? Tema.Tinte.sobreLumbre : Tema.Tinte.tinta3)
            .padding(.horizontal, Tema.Hueco.m)
            .padding(.vertical, Tema.Hueco.s)
            .frame(maxWidth: .infinity, minHeight: Tema.Forma.altoBoton)
            .background(activo ? Tema.Tinte.lumbre : Tema.Tinte.losaHundida, in: Piedra())
            .contentShape(Piedra())
            .opacity(configuration.isPressed ? 0.85 : 1)
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
    }
}

struct EstiloSecundario: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .modifier(AspectoSecundario(pulsado: configuration.isPressed))
    }
}

struct EstiloTexto: ButtonStyle {
    var color: Color = Tema.Tinte.lumbre

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Tema.Letra.boton)
            .foregroundStyle(color)
            .frame(minWidth: Tema.Forma.tactilMinimo, minHeight: Tema.Forma.tactilMinimo)
            .contentShape(Rectangle())
            .opacity(configuration.isPressed ? 0.6 : 1)
    }
}

/// Contorno `borrar` sobre `losa`, con papelera y la palabra «Borrar». Nunca relleno en reposo.
struct EstiloBorrar: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Tema.Letra.boton)
            .multilineTextAlignment(.center)
            .foregroundStyle(Tema.Tinte.borrar)
            .padding(.horizontal, Tema.Hueco.m)
            .padding(.vertical, Tema.Hueco.s)
            .frame(maxWidth: .infinity, minHeight: Tema.Forma.altoBoton)
            .background(configuration.isPressed ? Tema.Tinte.borrarSuave : Tema.Tinte.losa, in: Piedra())
            .overlay { Piedra().stroke(Tema.Tinte.borrar, lineWidth: Tema.Forma.contorno) }
            .contentShape(Piedra())
    }
}

/// Fila que se pulsa entera (medida, modo, fuente).
struct EstiloFila: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}

/// Texto de un botón con un símbolo opcional delante.
struct EtiquetaBoton: View {
    let titulo: String
    var simbolo: String?

    var body: some View {
        HStack(spacing: Tema.Hueco.xs) {
            if let simbolo {
                Image(systemName: simbolo)
                    .accessibilityHidden(true)
            }
            Text(titulo)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

/// El botón de lumbre. Uno por pantalla como máximo.
struct BotonPrincipal: View {
    let titulo: String
    let accion: () -> Void

    init(_ titulo: String, accion: @escaping () -> Void) {
        self.titulo = titulo
        self.accion = accion
    }

    var body: some View {
        Button(action: accion) {
            EtiquetaBoton(titulo: titulo)
        }
        .buttonStyle(EstiloPrincipal())
    }
}

struct BotonSecundario: View {
    let titulo: String
    var simbolo: String?
    let accion: () -> Void

    init(_ titulo: String, simbolo: String? = nil, accion: @escaping () -> Void) {
        self.titulo = titulo
        self.simbolo = simbolo
        self.accion = accion
    }

    var body: some View {
        Button(action: accion) {
            EtiquetaBoton(titulo: titulo, simbolo: simbolo)
        }
        .buttonStyle(EstiloSecundario())
    }
}

struct BotonTexto: View {
    let titulo: String
    var simbolo: String?
    let accion: () -> Void

    init(_ titulo: String, simbolo: String? = nil, accion: @escaping () -> Void) {
        self.titulo = titulo
        self.simbolo = simbolo
        self.accion = accion
    }

    var body: some View {
        Button(action: accion) {
            EtiquetaBoton(titulo: titulo, simbolo: simbolo)
        }
        .buttonStyle(EstiloTexto())
    }
}

/// Todo control destructivo lleva papelera y la palabra «Borrar» (DISENO 4, regla 3).
struct BotonBorrar: View {
    let titulo: String
    /// Forma de texto, sin contorno: la de la pantalla de bloqueo.
    var soloTexto = false
    let accion: () -> Void

    init(_ titulo: String, soloTexto: Bool = false, accion: @escaping () -> Void) {
        self.titulo = titulo
        self.soloTexto = soloTexto
        self.accion = accion
    }

    var body: some View {
        if soloTexto {
            Button(action: accion) {
                EtiquetaBoton(titulo: titulo, simbolo: "trash")
            }
            .buttonStyle(EstiloTexto(color: Tema.Tinte.borrar))
        } else {
            Button(action: accion) {
                EtiquetaBoton(titulo: titulo, simbolo: "trash")
            }
            .buttonStyle(EstiloBorrar())
        }
    }
}

/// Dos o más controles en fila; en vertical desde los tamaños de accesibilidad.
struct FilaAdaptable<Contenido: View>: View {
    @Environment(\.dynamicTypeSize) private var tipo
    private let contenido: Contenido

    init(@ViewBuilder contenido: () -> Contenido) {
        self.contenido = contenido()
    }

    var body: some View {
        if tipo.isAccessibilitySize {
            VStack(alignment: .leading, spacing: Tema.Hueco.xs) { contenido }
        } else {
            HStack(spacing: Tema.Hueco.xs) { contenido }
        }
    }
}

/// Pantalla con desplazamiento y un pie fijo (el botón principal). Desde `accessibility3` el
/// pie deja de ser fijo y pasa al final del desplazamiento, para no tapar el contenido.
struct PantallaConPie<Contenido: View, Pie: View>: View {
    @Environment(\.dynamicTypeSize) private var tipo
    private let contenido: Contenido
    private let pie: Pie

    init(@ViewBuilder contenido: () -> Contenido, @ViewBuilder pie: () -> Pie) {
        self.contenido = contenido()
        self.pie = pie()
    }

    var body: some View {
        if tipo >= .accessibility3 {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    contenido
                    VStack(spacing: Tema.Hueco.xs) { pie }
                        .padding(.top, Tema.Hueco.l)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, Tema.Hueco.margen)
                .padding(.bottom, Tema.Hueco.margen)
            }
            .background(Tema.Tinte.suelo)
        } else {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    contenido
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, Tema.Hueco.margen)
                .padding(.bottom, Tema.Hueco.margen)
            }
            .background(Tema.Tinte.suelo)
            .safeAreaInset(edge: .bottom, spacing: 0) {
                VStack(spacing: Tema.Hueco.xs) { pie }
                    .padding(.horizontal, Tema.Hueco.margen)
                    .padding(.top, Tema.Hueco.s)
                    .padding(.bottom, Tema.Hueco.xs)
                    .frame(maxWidth: .infinity)
                    .background(alignment: .top) {
                        Tema.Tinte.junta.frame(height: 1)
                    }
                    .background(Tema.Tinte.suelo)
            }
        }
    }
}

extension View {
    /// Texto que hace salto de línea y nunca se trunca (DISENO 3).
    func sinTruncar() -> some View {
        self.lineLimit(nil)
            .multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)
    }
}
